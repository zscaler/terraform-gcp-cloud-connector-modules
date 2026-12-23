# =============================================================================
# poc-sandbox
#
# Greenfield POC and lab sandbox reference. Builds every layer a real deployment
# would normally already have in place, then wires the NSI consumer
# modules on top:
#
#   1. VPC + regional subnet.
#   2. Cloud Router + Cloud NAT — so the workload VM can reach the internet
#      via egress NAT (the outbound path that NSI will intercept).
#   3. Bastion VM, private-only, reachable via IAP TCP forwarding only.
#      No public IP, no 0.0.0.0/0 SSH exposure.
#   4. Workload VM, private-only, reachable only from the bastion inside
#      the VPC. This is the box you run curl / test traffic from.
#   5. NSI plumbing: IEG + IEG association on the VPC + SP + SPG +
#      firewall policy with intercept rules for the workload subnet's
#      egress and ingress.
#
# The workload VM has no public IP; all egress goes through Cloud NAT. The
# NSI egress rule intercepts that traffic before NAT emits it, so the demo
# actually exercises the Zscaler intercept path.
#
# This creates real GCP resources — remember to `terraform destroy` when
# you're done.
# =============================================================================

locals {
  network_name   = "${var.deploy_key}-vpc"
  subnet_name    = "${var.deploy_key}-subnet"
  router_name    = "${var.deploy_key}-router"
  nat_name       = "${var.deploy_key}-nat"
  bastion_name   = "${var.deploy_key}-bastion"
  workload_name  = "${var.deploy_key}-workload"
  fw_iap_ssh     = "${var.deploy_key}-iap-ssh"
  fw_internal    = "${var.deploy_key}-internal"
  workload_label = { role = "workload", stack = var.deploy_key }
  bastion_label  = { role = "bastion", stack = var.deploy_key }
}

# ---------------------------------------------------------------------------
# 1. Network
# ---------------------------------------------------------------------------
resource "google_compute_network" "vpc" {
  name                                      = local.network_name
  project                                   = var.project_id
  auto_create_subnetworks                   = false
  network_firewall_policy_enforcement_order = "BEFORE_CLASSIC_FIREWALL"
  description                               = "VPC created by ztgw-terraform-modules consumer-fullstack."
}

resource "google_compute_subnetwork" "subnet" {
  name                     = local.subnet_name
  project                  = var.project_id
  region                   = var.region
  network                  = google_compute_network.vpc.id
  ip_cidr_range            = var.network_cidr
  private_ip_google_access = true
}

# ---------------------------------------------------------------------------
# 2. Cloud NAT — outbound path for the private-only workload VM
# ---------------------------------------------------------------------------
resource "google_compute_router" "router" {
  name    = local.router_name
  project = var.project_id
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = local.nat_name
  project                            = var.project_id
  region                             = var.region
  router                             = google_compute_router.router.name
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# ---------------------------------------------------------------------------
# 3. Baseline compute firewalls (VPC-level, not NSI firewall policy)
#    IAP → bastion, bastion → workload, health checks. NSI rules live on
#    the separate global network firewall policy created by nsi-consumer.
# ---------------------------------------------------------------------------
resource "google_compute_firewall" "iap_ssh" {
  name        = local.fw_iap_ssh
  project     = var.project_id
  network     = google_compute_network.vpc.id
  description = "Allow IAP TCP forwarding to reach bastion and workload VMs on port 22."
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = var.bastion_iap_source_ranges
  target_tags   = ["bastion", "workload"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "internal" {
  name        = local.fw_internal
  project     = var.project_id
  network     = google_compute_network.vpc.id
  description = "Allow bastion → workload SSH, plus intra-VPC ICMP for troubleshooting."
  direction   = "INGRESS"
  priority    = 1000

  source_tags = ["bastion"]
  target_tags = ["workload"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  allow {
    protocol = "icmp"
  }
}

# ---------------------------------------------------------------------------
# 4. Bastion + Workload
# ---------------------------------------------------------------------------
resource "google_compute_instance" "bastion" {
  name         = local.bastion_name
  project      = var.project_id
  zone         = var.zone
  machine_type = var.machine_type
  tags         = ["bastion"]
  labels       = local.bastion_label

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  # No access_config block => no external IP. Reach it via IAP.
  network_interface {
    subnetwork = google_compute_subnetwork.subnet.self_link
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  service_account {
    scopes = ["cloud-platform"]
  }
}

resource "google_compute_instance" "workload" {
  name         = local.workload_name
  project      = var.project_id
  zone         = var.zone
  machine_type = var.machine_type
  tags         = ["workload"]
  labels       = local.workload_label

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.self_link
  }

  metadata = {
    enable-oslogin = "TRUE"
    startup-script = <<-EOT
      #!/bin/bash
      apt-get update -y
      apt-get install -y curl dnsutils traceroute
    EOT
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  service_account {
    scopes = ["cloud-platform"]
  }
}

# ---------------------------------------------------------------------------
# 5. NSI plumbing (the module suite under test)
#    We intercept the workload subnet's egress; that's the traffic Cloud NAT
#    would otherwise translate straight to the internet. Ingress interception
#    is optional here since the workload has no public IP — left empty.
#
#    Effective bypass list = [network_cidr] ∪ management_bypass_destinations,
#    unless the caller sets egress_bypass_destinations to override completely.
#
#    The management_bypass_destinations default covers the well-known GCP ranges
#    (IAP, health checks, private-Google-APIs) that must bypass NSI so
#    management traffic — including the IAP TCP-forwarding tunnel we use to
#    ssh into the workload — keeps working even when the ZTGW dataplane
#    isn't returning those flows. See variables.tf for the full breakdown.
# ---------------------------------------------------------------------------
locals {
  effective_egress_bypass_destinations = (
    var.egress_bypass_destinations != null
    ? var.egress_bypass_destinations
    : concat([var.network_cidr], var.management_bypass_destinations)
  )
}

module "nsi_consumer" {
  source = "../../../modules/terraform-ztgw-nsi-consumer-gcp/nsi-consumer"

  deploy_key                 = var.deploy_key
  project_id                 = var.project_id
  intercept_deployment_group = var.intercept_deployment_group

  vpcs = {
    vpc-1 = {
      network_id                 = google_compute_network.vpc.id
      egress_destinations        = var.workload_egress_destinations
      egress_bypass_destinations = local.effective_egress_bypass_destinations
    }
  }
}
