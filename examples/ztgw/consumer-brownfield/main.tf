# -----------------------------------------------------------------------------
# consumer-brownfield
#
# Reference for what your own Terraform for the NSI consumer side would
# look like. The target VPC(s), subnets, workloads, and routing are
# assumed to already exist — this example never creates them. Only the
# NSI plumbing on top of the existing VPC(s) is created here.
#
# Single-VPC or multi-VPC: pass one entry in var.vpcs for the classic
# single-hub case, or N entries for hub-and-spoke / multi-VPC / multi-BU.
# One IEG is shared across every entry; one firewall policy is created
# per entry that produces rules.
#
# Swap the data lookups for however your Terraform already exposes the
# target VPCs; everything below stays the same.
# -----------------------------------------------------------------------------

data "google_compute_network" "consumer" {
  for_each = var.vpcs

  name    = each.value.network_name
  project = var.project_id
}

module "nsi_consumer" {
  source = "../../../modules/terraform-ztgw-nsi-consumer-gcp/nsi-consumer"

  deploy_key                 = var.deploy_key
  project_id                 = var.project_id
  intercept_deployment_group = var.intercept_deployment_group

  vpcs = {
    for k, v in var.vpcs : k => {
      network_id                    = data.google_compute_network.consumer[k].id
      existing_firewall_policy_name = v.existing_firewall_policy_name
      ingress_sources               = v.ingress_sources
      egress_destinations           = v.egress_destinations
      ingress_allow_sources         = v.ingress_allow_sources
      egress_bypass_destinations    = v.egress_bypass_destinations
      enable_firewall_logging       = v.enable_firewall_logging
    }
  }
}
