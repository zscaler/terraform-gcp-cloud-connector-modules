variable "project_id" {
  description = "GCP project to deploy the full-stack example into."
  type        = string
}

variable "region" {
  description = "Region for the subnet, Cloud NAT, and VMs."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zone for the bastion and workload VMs. Must be in var.region."
  type        = string
  default     = "us-central1-a"
}

variable "deploy_key" {
  description = "Naming prefix for every resource this example creates. Change to run more than one stack side by side."
  type        = string
  default     = "ztgw-fullstack"

  validation {
    condition     = length(var.deploy_key) > 0 && length(var.deploy_key) <= 30
    error_message = "deploy_key must be 1-30 chars to keep derived names under GCP limits."
  }
}

variable "network_cidr" {
  description = "CIDR block for the example subnet. A /24 is more than enough for the two demo VMs."
  type        = string
  default     = "10.42.0.0/24"
}

variable "intercept_deployment_group" {
  description = "Zscaler-provided Intercept Deployment Group resource ID (from the Zscaler portal)."
  type        = string
}

variable "bastion_iap_source_ranges" {
  description = "Source ranges allowed to reach the bastion via IAP TCP forwarding. GCP publishes 35.235.240.0/20 as the IAP tunnel range."
  type        = list(string)
  default     = ["35.235.240.0/20"]
}

variable "workload_egress_destinations" {
  description = "DESTINATION CIDRs of egress traffic from the workload VM to steer into ZTGW. Default 0.0.0.0/0 intercepts every outbound flow (the canonical POV pattern — `curl -v ipinfo.io` from the workload will return a Zscaler egress IP)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "management_bypass_destinations" {
  description = <<-EOT
    Well-known Google Cloud infrastructure DESTINATION ranges that must
    bypass NSI so management, health-check, and private-Google-API traffic
    keeps working even when the ZTGW dataplane isn't returning those flows.
    Each entry below is chosen for a specific reason:

      * 35.235.240.0/20  IAP TCP forwarding (gcloud ssh --tunnel-through-iap).
                         Return SYN-ACK from the workload goes to an IAP
                         source in this range; if it's intercepted the tunnel
                         hangs — that is exactly the failure mode this list
                         is here to prevent.
      * 35.191.0.0/16    GCP health checkers used by internal/external LBs
                         and MIGs. Return path is EGRESS from the workload,
                         so it needs the same treatment as IAP.
      * 130.211.0.0/22   Legacy GCP health-check range.
      * 199.36.153.8/30  private.googleapis.com — allows gcloud / metadata
                         / logging / monitoring calls to Google APIs to work
                         even without external egress.
      * 199.36.153.4/30  restricted.googleapis.com — same, VPC-SC-restricted
                         variant.

    These are combined with var.network_cidr (this VPC's own subnet) to form
    the effective bypass list. Override var.egress_bypass_destinations to
    replace the whole list rather than augment it.
  EOT
  type        = list(string)
  default = [
    "35.235.240.0/20",
    "35.191.0.0/16",
    "130.211.0.0/22",
    "199.36.153.8/30",
    "199.36.153.4/30",
  ]
}

variable "egress_bypass_destinations" {
  description = <<-EOT
    Full override of the egress bypass DESTINATION list. If null (default),
    the example computes an effective list of:

        [network_cidr]  ∪  management_bypass_destinations

    which covers intra-VPC traffic plus the well-known GCP infrastructure
    ranges (see var.management_bypass_destinations). Set this to any
    explicit list to replace both — e.g. [] to intercept everything
    (including intra-VPC and IAP return traffic), which is only sensible
    when the ZTGW dataplane is fully healthy and expected to see + return
    every flow.
  EOT
  type        = list(string)
  default     = null
}

variable "machine_type" {
  description = "Machine type for the bastion and workload VMs."
  type        = string
  default     = "e2-micro"
}

variable "ssh_user" {
  description = "Linux username printed in the output SSH commands. Actual SSH auth is via OS Login or IAP — this is only used for display."
  type        = string
  default     = "ztgw-user"
}
