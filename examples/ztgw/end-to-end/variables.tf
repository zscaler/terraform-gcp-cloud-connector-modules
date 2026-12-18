# -----------------------------------------------------------------------------
# examples/end-to-end — inputs
# -----------------------------------------------------------------------------

# --- Customer GCP Environment ------------------------------------------------
variable "customer_project_id" {
  description = "The GCP project ID where the customer's workloads and VPCs live."
  type        = string
}

variable "region" {
  description = "GCP region where both the ZTGW and the consumer VPC are located."
  type        = string
  default     = "us-central1"
}

variable "deploy_key" {
  description = "Prefix for all customer-side NSI resources (e.g. ztgw-nsi)."
  type        = string
  default     = "ztgw-nsi"
}

# --- Zscaler OneAPI / Zidentity Credentials ----------------------------------
variable "client_id" {
  description = "Zscaler OneAPI / Zidentity Client ID."
  type        = string
  default     = ""
}

variable "client_secret" {
  description = "Zscaler OneAPI / Zidentity Client Secret."
  type        = string
  sensitive   = true
  default     = ""
}

variable "vanity_domain" {
  description = "Zscaler tenant vanity domain (e.g. acme for acme.zslogin.net)."
  type        = string
  default     = ""
}

variable "cloud" {
  description = "Zscaler cloud environment (zscaler, zscalerbeta, zscalerone, zscalertwo, zscalerthree)."
  type        = string
  default     = "zscaler"
}

variable "login_domain" {
  description = "Optional custom login domain override (defaults to cloud-derived domain, e.g. zslogin.net)."
  type        = string
  default     = ""
}

# --- Gateway Configuration --------------------------------------------------
variable "gateway_name" {
  description = "Descriptive name for the ZTGW in the Zscaler portal (e.g. gcp-ztgw-us-central1)."
  type        = string
  default     = "gcp-ztgw"
}

variable "location_name" {
  description = "Descriptive location name registered in the Zscaler cloud. Defaults to <gateway_name>."
  type        = string
  default     = null
}

variable "availability_zones" {
  description = "List of availability zones in the target region (minimum 2 zones for HA)."
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b"]
}

# --- Workload VPCs to Onboard ------------------------------------------------
variable "vpcs" {
  description = <<EOT
Map of VPC entries to onboard onto the ZTGW.
Key is a label for naming; network_name is the actual existing VPC network in GCP.
EOT
  type = map(object({
    network_name                  = string
    existing_firewall_policy_name = optional(string, null)
    ingress_sources               = optional(list(string), [])
    egress_destinations           = optional(list(string), ["0.0.0.0/0"])
    ingress_allow_sources         = optional(list(string), [])
    egress_bypass_destinations    = optional(list(string), [])
    enable_firewall_logging       = optional(bool, false)
  }))
  default = {}
}

variable "insecure_skip_verify" {
  description = "Skip SSL certificate verification for Zscaler OneAPI calls (useful in environments with corporate SSL inspection/proxies)."
  type        = bool
  default     = false
}

# --- Deployment Mode Toggles ------------------------------------------------
variable "deploy_ztgw" {
  description = "Whether to provision the ZTGW on the Zscaler side (set to false for consumer-only mode)."
  type        = bool
  default     = true
}

variable "deploy_consumer" {
  description = "Whether to deploy the consumer-side VPC plumbing (set to false for gateway-only mode)."
  type        = bool
  default     = true
}

variable "intercept_deployment_group" {
  description = "Existing Intercept Deployment Group URI (required if deploy_ztgw = false in consumer-only mode)."
  type        = string
  default     = null
}

variable "auto_activate_pending" {
  description = "Whether to automatically activate pending tenant changes from other admin sessions if required to create the ZTGW."
  type        = bool
  default     = false
}

variable "iam_principals" {
  description = "List of GCP IAM principals (Service Accounts, Users, Groups) authorized to bind Intercept Endpoint Groups (IEG) to this gateway's Intercept Deployment Group (IDG). type must be USER, GROUP, or SERVICE_ACCOUNT."
  type = list(object({
    type  = string
    value = string
  }))
  default = []
}


