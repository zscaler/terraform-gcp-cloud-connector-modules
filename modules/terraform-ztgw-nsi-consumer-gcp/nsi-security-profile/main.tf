# -----------------------------------------------------------------------------
# nsi-security-profile
#
# One Custom Intercept Security Profile, scoped to the consumer project.
#
# Design:
#   - Project-scoped only. The `scope` variable is retained for forward
#     compatibility so callers do not have to change their schema when we add
#     'organization' support back in a future minor version.
#   - The security profile references an existing Intercept Endpoint Group.
#     The link is one-way: SP -> IEG. The IEG has no idea which profiles
#     reference it, which is why we accept the IEG resource ID as an input
#     instead of trying to derive it.
#   - No provider block is declared here. All google-beta configuration
#     (credentials, impersonation, quota project) is expected to live at the
#     root of the caller.
# -----------------------------------------------------------------------------

locals {
  parent = "projects/${var.project_id}"
}

resource "google_network_security_security_profile" "this" {
  provider = google-beta

  name        = var.name
  parent      = local.parent
  location    = var.location
  description = var.description
  type        = "CUSTOM_INTERCEPT"
  labels      = var.labels

  # A custom-intercept profile binds inspection behaviour to a single
  # Intercept Endpoint Group. Multiple profiles can share an IEG.
  custom_intercept_profile {
    intercept_endpoint_group = var.intercept_endpoint_group_id
  }
}
