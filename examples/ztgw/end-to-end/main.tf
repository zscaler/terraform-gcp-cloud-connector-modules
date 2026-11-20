# -----------------------------------------------------------------------------
# examples/end-to-end
#
# Golden standard end-to-end Terraform reference for Zscaler Zero Trust Gateway
# on Google Cloud.
#
# Steps performed in a single `terraform apply`:
#   1. Authenticates to Zscaler OneAPI (Zidentity) via OAuth2.
#   2. Provisions the managed GCP ZTGW via the Zscaler Public Connector API.
#   3. Polls until the ZTGW is HEALTHY and captures the generated Intercept
#      Deployment Group (IDG) resource URI.
#   4. Looks up the customer's existing workload VPCs.
#   5. Deploys Google Cloud Network Security Integration (NSI) plumbing on the
#      customer's VPCs (IEG, Security Profile, Firewall Policies) and wires them
#      directly to the new ZTGW IDG.
# -----------------------------------------------------------------------------

provider "ztc" {
  client_id     = var.client_id
  client_secret = var.client_secret
  vanity_domain = var.vanity_domain
  zscaler_cloud = var.cloud
}

provider "google" {
  project = var.customer_project_id
  region  = var.region
}

provider "google-beta" {
  project = var.customer_project_id
  region  = var.region
}

locals {
  intercept_deployment_group = var.deploy_ztgw ? module.ztgw_gateway[0].endpoint_service_name : var.intercept_deployment_group
}

# --- 1. Provision Zscaler Managed ZTGW in GCP (OneAPI) -----------------------
module "ztgw_gateway" {
  count  = var.deploy_ztgw ? 1 : 0
  source = "../../../modules/terraform-ztgw-gateway-gcp"

  client_id          = var.client_id
  client_secret      = var.client_secret
  vanity_domain      = var.vanity_domain
  cloud              = var.cloud
  login_domain       = var.login_domain
  gateway_name       = var.gateway_name
  platform           = "GCP"
  region             = var.region
  availability_zones = var.availability_zones
  location_name      = var.location_name

  # Whitelist the customer's project on the IDG:
  allowlist_projects    = [var.customer_project_id]
  insecure_skip_verify  = var.insecure_skip_verify
  auto_activate_pending = var.auto_activate_pending
}

# --- 2. Look up customer's existing workload VPCs ----------------------------
data "google_compute_network" "vpcs" {
  for_each = var.deploy_consumer ? var.vpcs : {}

  name    = each.value.network_name != null ? each.value.network_name : each.key
  project = var.customer_project_id
}

# --- 3. Wire customer VPCs to the ZTGW IDG ----------------------------------
module "nsi_consumer" {
  count  = var.deploy_consumer ? 1 : 0
  source = "../../../modules/terraform-ztgw-nsi-consumer-gcp/nsi-consumer"

  project_id = var.customer_project_id
  deploy_key = var.deploy_key

  # Seamless handoff: output of module.ztgw_gateway or input IDG directly consumed
  intercept_deployment_group = local.intercept_deployment_group

  vpcs = {
    for k, v in var.vpcs : k => {
      network_id                 = data.google_compute_network.vpcs[k].id
      ingress_sources            = v.ingress_sources
      egress_destinations        = v.egress_destinations
      ingress_allow_sources      = v.ingress_allow_sources
      egress_bypass_destinations = v.egress_bypass_destinations
      enable_firewall_logging    = v.enable_firewall_logging
    }
  }
}
