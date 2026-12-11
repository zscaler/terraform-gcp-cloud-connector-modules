# -----------------------------------------------------------------------------
# nsi-security-profile-group
#
# A Security Profile Group (SPG) is the object firewall policy rules reference.
# It aggregates one or more Security Profiles and is what the "apply_security_
# profile_group" firewall action points at.
#
# Design:
#   - Project-scoped only in v0.1.x (see nsi-security-profile for rationale).
#   - Attaches exactly one custom-intercept profile in this version. If we
#     later need threat-prevention or DLP profiles alongside intercept, this
#     input becomes a set/list and the module needs to be re-shaped.
#   - The SPG's scope must match the referenced profile's scope. Since both
#     modules are project-only for now, this is trivially satisfied.
# -----------------------------------------------------------------------------

locals {
  parent = "projects/${var.project_id}"
}

resource "google_network_security_security_profile_group" "this" {
  provider = google-beta

  name                     = var.name
  parent                   = local.parent
  location                 = var.location
  description              = var.description
  custom_intercept_profile = var.custom_intercept_profile_id
  labels                   = var.labels
}
