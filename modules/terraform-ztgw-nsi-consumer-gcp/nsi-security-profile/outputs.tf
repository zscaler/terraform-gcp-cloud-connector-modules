output "security_profile_id" {
  description = "Full resource ID of the created security profile."
  value       = google_network_security_security_profile.this.id
}

output "security_profile_name" {
  description = "Short name of the created security profile."
  value       = google_network_security_security_profile.this.name
}

output "parent" {
  description = "Resolved parent used to create the security profile (always projects/... in v0.1.x)."
  value       = local.parent
}
