# ==============================================================================
# examples/gcp/gateway-only
#
# Dedicated reference for InfoSec and Platform teams provisioning ONLY the
# Zscaler Managed Zero Trust Gateway (ZTGW) on GCP via Zscaler OneAPI.
#
# This module provisions the managed Zero Trust Gateway cluster and GCP Intercept Deployment
# Group (IDG), registers with Zscaler Cloud, and outputs the IDG URI.
# It does NOT touch customer VPCs, subnets, or firewall policies.
# ==============================================================================

locals {
  # Normalize cloud domain for Zscaler OneAPI:
  # - "beta" and "zscalerbeta" authenticate at https://<vanity>.zsloginbeta.net
  # - All other commercial clouds (zscaler, zscalerone, zscalertwo, zscalerthree, zscloud)
  #   authenticate at https://<vanity>.zslogin.net, which the SDK selects when cloud is "production".
  clean_cloud = (
    lower(var.cloud) == "beta" || lower(var.cloud) == "zscalerbeta"
    ? "beta"
    : lower(var.cloud) == "gov" || lower(var.cloud) == "zscalergov"
    ? "gov"
    : lower(var.cloud) == "govus"
    ? "govus"
    : "production"
  )
}

provider "ztc" {
  client_id     = var.client_id
  client_secret = var.client_secret
  vanity_domain = var.vanity_domain
  zscaler_cloud = local.clean_cloud
}

module "ztgw_gateway" {
  source = "../../../modules/terraform-ztgw-gateway-gcp"

  gateway_name       = var.gateway_name
  region             = var.region
  availability_zones = var.availability_zones
  location_name      = var.location_name != null && var.location_name != "" ? var.location_name : "Unified-${var.gateway_name}"
  iam_principals     = var.iam_principals
}
