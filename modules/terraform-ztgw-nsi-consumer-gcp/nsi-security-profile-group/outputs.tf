output "security_profile_group_id" {
  description = "Full resource ID of the created security profile group. Feed this to firewall-policy rules whose action is apply_security_profile_group."
  value       = google_network_security_security_profile_group.this.id
}

output "security_profile_group_name" {
  description = "Short name of the created security profile group."
  value       = google_network_security_security_profile_group.this.name
}

output "parent" {
  description = "Resolved parent used to create the SPG (always projects/... in v0.1.x)."
  value       = local.parent
}
