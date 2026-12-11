# ==============================================================================
# examples/gcp/gateway-only — outputs
# ==============================================================================

output "gateway_id" {
  description = "The Zscaler Cloud-assigned unique ID for this ZTGW."
  value       = module.ztgw_gateway.gateway_id
}

output "gateway_name" {
  description = "The user-assigned name of the ZTGW."
  value       = module.ztgw_gateway.gateway_name
}

output "gateway_health_status" {
  description = "Current reported health status of the ZTGW (HEALTHY once created)."
  value       = module.ztgw_gateway.health_status
}

output "intercept_deployment_group" {
  description = "The GCP Intercept Deployment Group URI (hand off to application / cloud teams)."
  value       = module.ztgw_gateway.intercept_deployment_group
}
