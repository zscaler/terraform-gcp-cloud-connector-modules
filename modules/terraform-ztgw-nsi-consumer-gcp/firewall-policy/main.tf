# -----------------------------------------------------------------------------
# firewall-policy
#
# One global network firewall policy plus N VPC associations plus M rules.
# Rules are supplied as a map, keyed by a stable identifier — this keeps
# terraform state stable across rule additions and lets a caller add or
# remove rules without churning the whole policy.
#
# Traffic-steering role:
#   Rules with action = "apply_security_profile_group" reference an SPG.
#   The SPG resource ID is wrapped in the //networksecurity.googleapis.com/
#   form the underlying API requires; callers pass the plain ID.
#
# Direction handling:
#   Only src_ip_ranges is applied to INGRESS rules, only dest_ip_ranges to
#   EGRESS. Passing the wrong-direction range is silently ignored (the
#   provider would reject it anyway).
# -----------------------------------------------------------------------------

resource "google_compute_network_firewall_policy" "this" {
  count       = var.existing_firewall_policy_name != null ? 0 : 1
  name        = var.name
  project     = var.project_id
  description = var.description
}

resource "google_compute_network_firewall_policy_association" "this" {
  for_each = var.existing_firewall_policy_name != null ? {} : var.vpc_associations

  name              = coalesce(each.value.association_name, "${var.name}-${each.key}")
  project           = var.project_id
  attachment_target = each.value.network_id
  firewall_policy   = google_compute_network_firewall_policy.this[0].id
}

locals {
  effective_firewall_policy_name = var.existing_firewall_policy_name != null ? var.existing_firewall_policy_name : google_compute_network_firewall_policy.this[0].name
  effective_firewall_policy_id   = var.existing_firewall_policy_name != null ? var.existing_firewall_policy_name : google_compute_network_firewall_policy.this[0].id
}

resource "google_compute_network_firewall_policy_rule" "this" {
  for_each = var.rules

  project         = var.project_id
  firewall_policy = local.effective_firewall_policy_name
  priority        = each.value.priority
  direction       = each.value.direction
  action          = each.value.action
  description     = coalesce(each.value.description, each.key)
  enable_logging  = each.value.enable_logging
  disabled        = each.value.disabled

  security_profile_group = each.value.action == "apply_security_profile_group" ? (
    "//networksecurity.googleapis.com/${each.value.security_profile_group_id}"
  ) : null

  match {
    src_ip_ranges  = each.value.direction == "INGRESS" ? each.value.src_ip_ranges : null
    dest_ip_ranges = each.value.direction == "EGRESS" ? each.value.dest_ip_ranges : null

    layer4_configs {
      ip_protocol = each.value.ip_protocol
      ports       = each.value.ports
    }
  }
}
