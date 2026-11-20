# -----------------------------------------------------------------------------
# nsi-endpoint-group
#
# Creates a project-scoped Intercept Endpoint Group (IEG) that binds to a
# Zscaler-owned Intercept Deployment Group (IDG), plus N associations that
# attach the IEG to consumer VPCs.
#
# Shape:
#   - Exactly one IEG per module instantiation. Callers who want a
#     per-region or per-tenant IEG should instantiate this module more than
#     once with different endpoint_group_id values.
#   - Associations are for_each'd over vpc_associations so callers can add
#     or remove VPCs without churning the IEG itself.
#
# Ownership boundary:
#   The intercept_deployment_group input is a resource in the Zscaler
#   producer project. This module never creates or manages it — it only
#   references it by full resource ID.
# -----------------------------------------------------------------------------

resource "google_network_security_intercept_endpoint_group" "this" {
  provider = google-beta

  intercept_endpoint_group_id = var.endpoint_group_id
  project                     = var.project_id
  location                    = var.location
  intercept_deployment_group  = var.intercept_deployment_group
}

resource "google_network_security_intercept_endpoint_group_association" "this" {
  provider = google-beta

  for_each = var.vpc_associations

  intercept_endpoint_group_association_id = coalesce(each.value.association_name, "${var.endpoint_group_id}-${each.key}")
  project                                 = var.project_id
  location                                = var.location
  network                                 = each.value.network_id
  intercept_endpoint_group                = google_network_security_intercept_endpoint_group.this.id
}
