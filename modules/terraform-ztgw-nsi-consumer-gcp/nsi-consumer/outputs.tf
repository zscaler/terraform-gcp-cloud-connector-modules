output "endpoint_group_id" {
  description = "Full resource ID of the singleton Intercept Endpoint Group."
  value       = module.endpoint_group.endpoint_group_id
}

output "endpoint_group_vpc_association_ids" {
  description = "Map of vpc key -> IEG association resource ID (one per entry in var.vpcs)."
  value       = module.endpoint_group.vpc_association_ids
}

output "security_profile_id" {
  description = "Full resource ID of the custom intercept security profile."
  value       = module.security_profile.security_profile_id
}

output "security_profile_group_id" {
  description = "Full resource ID of the security profile group referenced by firewall rules."
  value       = module.security_profile_group.security_profile_group_id
}

output "firewall_policy_ids" {
  description = "Map of vpc key -> firewall policy resource ID. Only VPCs that produced at least one rule are present."
  value       = { for k, m in module.firewall_policy : k => m.firewall_policy_id }
}

output "firewall_policy_rule_ids" {
  description = "Nested map: vpc key -> rule key -> firewall policy rule resource ID."
  value       = { for k, m in module.firewall_policy : k => m.rule_ids }
}
