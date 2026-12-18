output "endpoint_group_id" {
  description = "Full resource ID of the created intercept endpoint group."
  value       = google_network_security_intercept_endpoint_group.this.id
}

output "endpoint_group_name" {
  description = "Short name (intercept_endpoint_group_id) of the created endpoint group."
  value       = google_network_security_intercept_endpoint_group.this.intercept_endpoint_group_id
}

output "vpc_association_ids" {
  description = "Map of vpc_associations key to the created association resource ID."
  value       = { for k, a in google_network_security_intercept_endpoint_group_association.this : k => a.id }
}
