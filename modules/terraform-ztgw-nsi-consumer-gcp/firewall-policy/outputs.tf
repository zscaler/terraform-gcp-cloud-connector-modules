output "firewall_policy_id" {
  description = "The ID of the firewall policy."
  value       = try(google_compute_network_firewall_policy.this[0].id, var.existing_firewall_policy_name)
}

output "firewall_policy_name" {
  description = "The name of the firewall policy."
  value       = local.effective_firewall_policy_name
}

output "firewall_policy_self_link" {
  description = "Self link of the created firewall policy."
  value       = try(google_compute_network_firewall_policy.this[0].self_link, null)
}

output "vpc_association_ids" {
  description = "Map of vpc_associations key to the created association resource ID."
  value       = { for k, a in google_compute_network_firewall_policy_association.this : k => a.id }
}

output "rule_ids" {
  description = "Map of rules key to the created rule resource ID."
  value       = { for k, r in google_compute_network_firewall_policy_rule.this : k => r.id }
}
