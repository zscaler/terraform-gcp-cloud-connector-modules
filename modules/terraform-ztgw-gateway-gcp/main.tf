# -----------------------------------------------------------------------------
# modules/terraform-ztgw-gateway-gcp — Zscaler Managed ZTGW (Native ZTC Provider)
#
# Interacts with the Zscaler OneAPI / Connector Gateway via the official
# ztc_zero_trust_gateway Terraform provider resource across GCP.
# -----------------------------------------------------------------------------

locals {
  # Support legacy single email string if provided
  legacy_principal = var.iam_principal_email != "" ? [{
    type  = "USER"
    value = var.iam_principal_email
  }] : []

  effective_iam_principals = concat(var.iam_principals, local.legacy_principal)
}

data "ztc_location_template" "this" {
  count = var.location_template_id == null ? 1 : 0
  name  = var.location_template_name
}

resource "ztc_zero_trust_gateway" "this" {
  name                  = var.gateway_name
  platform              = "GCP"
  region                = var.region
  availability_zone_ids = var.availability_zones

  prov_data {
    location_name = var.location_name != null && var.location_name != "" ? var.location_name : "Unified-${var.gateway_name}"
    location_template {
      id = var.location_template_id != null ? var.location_template_id : data.ztc_location_template.this[0].id
    }

    dynamic "iam_principals" {
      for_each = local.effective_iam_principals
      content {
        type  = iam_principals.value.type
        value = iam_principals.value.value
      }
    }
  }
}
