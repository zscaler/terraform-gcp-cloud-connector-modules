# ==============================================================================
# examples/gcp/gateway-only — variables
# ==============================================================================

variable "client_id" {
  description = "Zscaler OneAPI Client ID (optional if set via ZSCALER_CLIENT_ID environment variable)."
  type        = string
  default     = null
}

variable "client_secret" {
  description = "Zscaler OneAPI Client Secret (optional if set via ZSCALER_CLIENT_SECRET environment variable)."
  type        = string
  sensitive   = true
  default     = null
}

variable "vanity_domain" {
  description = "Zscaler vanity domain prefix (e.g. acme for acme.zslogin.net, optional if set via ZSCALER_VANITY_DOMAIN environment variable)."
  type        = string
  default     = null
}

variable "cloud" {
  description = "Zscaler cloud environment (zscaler, zscalerbeta, zscalerone, zscalertwo, zscalerthree)."
  type        = string
  default     = "zscaler"
}

variable "login_domain" {
  description = "Optional custom login domain override."
  type        = string
  default     = ""
}

variable "gateway_name" {
  description = "Descriptive name for the ZTGW instance."
  type        = string
  default     = "gcp-ztgw-gateway"
}

variable "region" {
  description = "Target Google Cloud region (e.g. us-central1)."
  type        = string
  default     = "us-central1"
}

variable "availability_zones" {
  description = "GCP availability zones for HA (minimum 2 zones, e.g. ['us-central1-a', 'us-central1-b'])."
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b"]
}

variable "location_name" {
  description = "Location name in Zscaler portal. Defaults to gateway_name if omitted."
  type        = string
  default     = null
}

variable "customer_project_ids" {
  description = "Optional list of GCP project IDs authorized to attach to this ZTGW Intercept Deployment Group."
  type        = list(string)
  default     = []
}

variable "insecure_skip_verify" {
  description = "Skip TLS verification for corporate inspection / ZCC environments."
  type        = bool
  default     = false
}

variable "auto_activate_pending" {
  description = "Automatically activate pending changes in Zscaler cloud."
  type        = bool
  default     = true
}

variable "iam_principals" {
  description = "List of GCP IAM principals (Service Accounts, Users, Groups) authorized to bind Intercept Endpoint Groups (IEG) to this gateway's Intercept Deployment Group (IDG). type must be USER, GROUP, or SERVICE_ACCOUNT."
  type = list(object({
    type  = string
    value = string
  }))
  default = []
}
