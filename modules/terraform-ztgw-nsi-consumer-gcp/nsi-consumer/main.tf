# -----------------------------------------------------------------------------
# nsi-consumer — composition
#
# Wires the four consumer-side primitives together for the common case:
# one or many consumer VPCs pointing at a single Zscaler Intercept
# Deployment Group.
#
# Shape:
#   - 1 endpoint group (IEG), singleton at the project level.
#   - N IEG associations, one per key in var.vpcs (unconditional — you may
#     want the IEG attached even if you haven't decided on rules yet).
#   - 1 custom-intercept security profile, project-scoped.
#   - 1 security profile group, project-scoped, attached to the profile.
#   - N firewall policies + VPC associations + rules, one policy per VPC
#     entry that produces at least one rule. VPCs with all-empty CIDR
#     lists skip the firewall policy entirely.
#
# Rule generation:
#   For each VPC we emit up to four rules, in priority order (lower number
#   evaluated first):
#     * bypass-egress         — action = "allow" for destinations that should
#                               bypass the ZTGW dataplane entirely. Sits at a
#                               higher priority than intercept-egress so those
#                               flows are handled by native VPC routing and
#                               never leave for interception. Common uses:
#                               intra-VPC traffic (bastion → workload SSH),
#                               peered VPC ranges, Google APIs, and private
#                               endpoints the ZTGW is not expected to see.
#     * allow-ingress         — action = "allow" for trusted ingress sources.
#     * intercept-ingress     — action = "apply_security_profile_group".
#     * intercept-egress      — action = "apply_security_profile_group".
#   Each is created only when the corresponding CIDR list is non-empty.
#
# Provider blocks:
#   None. Both google and google-beta are expected to be configured at the
#   root. This keeps the module registry-compliant and lets the caller pick
#   its own auth strategy (user login, SA key, impersonation).
# -----------------------------------------------------------------------------

module "endpoint_group" {
  source = "../nsi-endpoint-group"

  endpoint_group_id          = "${var.deploy_key}-eg"
  project_id                 = var.project_id
  location                   = var.location
  intercept_deployment_group = var.intercept_deployment_group

  vpc_associations = {
    for k, v in var.vpcs : k => { network_id = v.network_id }
  }
}

module "security_profile" {
  source = "../nsi-security-profile"

  name                        = "${var.deploy_key}-sp"
  project_id                  = var.project_id
  location                    = var.location
  intercept_endpoint_group_id = module.endpoint_group.endpoint_group_id
}

module "security_profile_group" {
  source = "../nsi-security-profile-group"

  name                        = "${var.deploy_key}-spg"
  project_id                  = var.project_id
  location                    = var.location
  custom_intercept_profile_id = module.security_profile.security_profile_id
}

locals {
  # Default Google Cloud management ranges that must always bypass ingress interception
  # N10: 35.235.240.0/20 (IAP) and health checkers must be allowed before intercept-ingress
  default_management_ingress_ranges = [
    "35.235.240.0/20", # Google Cloud Identity-Aware Proxy (IAP) for SSH/RDP
    "35.191.0.0/16",   # Google Cloud Health Checkers
    "130.211.0.0/22",  # Google Cloud Legacy Health Checkers
  ]

  # For each VPC, combine user-provided ingress_allow_sources with default management ranges if ingress interception is enabled:
  effective_ingress_allow_sources = {
    for k, v in var.vpcs : k => (
      length(v.ingress_sources) > 0
      ? distinct(concat(local.default_management_ingress_ranges, v.ingress_allow_sources))
      : v.ingress_allow_sources
    )
  }

  # Per-VPC rule maps. Each map contains 0..4 entries; a VPC that produces
  # zero rules will not get a firewall policy created (see vpcs_with_rules).
  vpc_rules = {
    for k, v in var.vpcs : k => merge(
      # Bypass rule — must sit at a lower priority number (i.e. higher
      # precedence) than intercept-egress, otherwise the intercept rule
      # matches first and the bypass is dead code.
      length(v.egress_bypass_destinations) > 0 ? {
        "bypass-egress" = {
          priority       = v.egress_bypass_rule_priority
          direction      = "EGRESS"
          action         = "allow"
          dest_ip_ranges = v.egress_bypass_destinations
          enable_logging = v.enable_firewall_logging
          description    = "Bypass Zscaler NSI for trusted egress destinations (intra-VPC, peered VPCs, Google APIs, etc.)."
        }
      } : {},
      length(local.effective_ingress_allow_sources[k]) > 0 ? {
        "allow-ingress" = {
          priority       = v.allow_ingress_rule_priority
          direction      = "INGRESS"
          action         = "allow"
          src_ip_ranges  = local.effective_ingress_allow_sources[k]
          enable_logging = v.enable_firewall_logging
          description    = "Allow trusted ingress sources (Google IAP, Health Checkers) without Zscaler inspection."
        }
      } : {},
      length(v.ingress_sources) > 0 ? {
        "intercept-ingress" = {
          priority                  = v.ingress_rule_priority
          direction                 = "INGRESS"
          action                    = "apply_security_profile_group"
          src_ip_ranges             = v.ingress_sources
          security_profile_group_id = module.security_profile_group.security_profile_group_id
          enable_logging            = v.enable_firewall_logging
          description               = "Apply Zscaler NSI security profile group to ingress traffic."
        }
      } : {},
      length(v.egress_destinations) > 0 ? {
        "intercept-egress" = {
          priority                  = v.egress_rule_priority
          direction                 = "EGRESS"
          action                    = "apply_security_profile_group"
          dest_ip_ranges            = v.egress_destinations
          security_profile_group_id = module.security_profile_group.security_profile_group_id
          enable_logging            = v.enable_firewall_logging
          description               = "Apply Zscaler NSI security profile group to egress traffic."
        }
      } : {},
    )
  }

  # Only create a firewall policy for VPCs that will actually get rules.
  # Skipping is safe: the IEG association is created above regardless, so
  # a VPC can be attached today and rules added in a later apply.
  vpcs_with_rules = {
    for k, v in var.vpcs : k => v if length(local.vpc_rules[k]) > 0
  }
}

module "firewall_policy" {
  source = "../firewall-policy"

  for_each = local.vpcs_with_rules

  name                          = "${var.deploy_key}-fp-${each.key}"
  project_id                    = var.project_id
  existing_firewall_policy_name = each.value.existing_firewall_policy_name
  vpc_associations = {
    (each.key) = { network_id = each.value.network_id }
  }
  rules = local.vpc_rules[each.key]
}
