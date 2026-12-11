# -----------------------------------------------------------------------------
# examples/end-to-end — outputs
# -----------------------------------------------------------------------------

output "gateway_id" {
  description = "The cloud-assigned ZTGW Gateway ID."
  value       = var.deploy_ztgw ? module.ztgw_gateway[0].gateway_id : null
}

output "gateway_name" {
  description = "The name of the provisioned ZTGW."
  value       = var.deploy_ztgw ? module.ztgw_gateway[0].gateway_name : var.gateway_name
}

output "gateway_health_status" {
  description = "Health status of the GCP ZTGW (HEALTHY once created)."
  value       = var.deploy_ztgw ? module.ztgw_gateway[0].health_status : null
}

output "intercept_deployment_group" {
  description = "The Zscaler Intercept Deployment Group (IDG) resource URI."
  value       = local.intercept_deployment_group
}

output "endpoint_group_id" {
  description = "Full resource ID of the customer-side Intercept Endpoint Group."
  value       = var.deploy_consumer ? module.nsi_consumer[0].endpoint_group_id : null
}

output "security_profile_group_id" {
  description = "Full resource ID of the Security Profile Group applied to firewall rules."
  value       = var.deploy_consumer ? module.nsi_consumer[0].security_profile_group_id : null
}

output "firewall_policy_ids" {
  description = "Map of VPC key -> firewall policy resource ID created for traffic interception."
  value       = var.deploy_consumer ? module.nsi_consumer[0].firewall_policy_ids : null
}
