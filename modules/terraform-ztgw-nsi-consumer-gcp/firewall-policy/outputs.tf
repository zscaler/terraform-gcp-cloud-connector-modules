output "firewall_policy_id" {
  description = "Resource ID of the created firewall policy."
  value       = google_compute_network_firewall_policy.this.id
}

output "firewall_policy_name" {
  description = "Name of the created firewall policy."
  value       = google_compute_network_firewall_policy.this.name
}

output "firewall_policy_self_link" {
  description = "Self link of the created firewall policy."
  value       = google_compute_network_firewall_policy.this.self_link
}

output "vpc_association_ids" {
  description = "Map of vpc_associations key to the created association resource ID."
  value       = { for k, a in google_compute_network_firewall_policy_association.this : k => a.id }
}

output "rule_ids" {
  description = "Map of rules key to the created rule resource ID."
  value       = { for k, r in google_compute_network_firewall_policy_rule.this : k => r.id }
}
