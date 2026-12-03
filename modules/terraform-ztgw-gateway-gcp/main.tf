# -----------------------------------------------------------------------------
# modules/terraform-ztgw-gateway-gcp — Zscaler Managed ZTGW (Native ZTC Provider)
#
# Interacts with the Zscaler OneAPI / Connector Gateway via the official
# ztc_zero_trust_gateway Terraform provider resource across GCP.
# -----------------------------------------------------------------------------

resource "ztc_zero_trust_gateway" "this" {
  name                  = var.gateway_name
  platform              = "GCP"
  region                = var.region
  availability_zone_ids = var.availability_zones
}
