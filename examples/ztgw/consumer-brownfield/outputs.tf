output "endpoint_group_id" {
  description = "Created Intercept Endpoint Group resource ID."
  value       = module.nsi_consumer.endpoint_group_id
}

output "endpoint_group_vpc_association_ids" {
  description = "IEG-to-VPC association IDs, keyed by vpcs map key."
  value       = module.nsi_consumer.endpoint_group_vpc_association_ids
}

output "security_profile_id" {
  description = "Created security profile resource ID."
  value       = module.nsi_consumer.security_profile_id
}

output "security_profile_group_id" {
  description = "Created security profile group resource ID."
  value       = module.nsi_consumer.security_profile_group_id
}

output "firewall_policy_ids" {
  description = "Firewall policy IDs, keyed by vpcs map key."
  value       = module.nsi_consumer.firewall_policy_ids
}

output "firewall_policy_rule_ids" {
  description = "Firewall policy rule IDs, nested by vpc key -> rule key."
  value       = module.nsi_consumer.firewall_policy_rule_ids
}
