# ==============================================================================
# examples/gcp/gateway-only
#
# Dedicated reference for InfoSec and Platform teams provisioning ONLY the
# Zscaler Managed Zero Trust Gateway (ZTGW) on GCP via Zscaler OneAPI.
#
# This module creates the Cloud Connector cluster and GCP Intercept Deployment
# Group (IDG), registers with Zscaler Cloud, and outputs the IDG URI.
# It does NOT touch customer VPCs, subnets, or firewall policies.
# ==============================================================================

provider "ztc" {
  client_id     = var.client_id
  client_secret = var.client_secret
  vanity_domain = var.vanity_domain
  zscaler_cloud = var.cloud
}

module "ztgw_gateway" {
  source = "../../../modules/terraform-ztgw-gateway-gcp"

  client_id             = var.client_id
  client_secret         = var.client_secret
  vanity_domain         = var.vanity_domain
  cloud                 = var.cloud
  login_domain          = var.login_domain
  gateway_name          = var.gateway_name
  platform              = "GCP"
  region                = var.region
  availability_zones    = var.availability_zones
  location_name         = var.location_name
  allowlist_projects    = var.customer_project_ids
  insecure_skip_verify   = var.insecure_skip_verify
  auto_activate_pending = var.auto_activate_pending
}
