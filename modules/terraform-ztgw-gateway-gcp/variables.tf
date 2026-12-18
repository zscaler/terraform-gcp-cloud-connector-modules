# -----------------------------------------------------------------------------
# modules/terraform-ztgw-gateway-gcp — inputs
# -----------------------------------------------------------------------------

variable "gateway_name" {
  description = "Descriptive name for the ZTGW in the Zscaler portal (e.g. gcp-ztgw-us-central1)."
  type        = string
  default     = "gcp-ztgw"
}

variable "region" {
  description = "GCP region where ZTGW is deployed (e.g. us-central1, us-east1)."
  type        = string
}

variable "availability_zones" {
  description = "List of GCP regional zone names (e.g. [\"us-central1-a\", \"us-central1-b\"]). Minimum 2 zones for high availability."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least two availability zones must be specified for high availability."
  }
}

variable "location_name" {
  description = "Descriptive location name registered in the Zscaler cloud. Must begin with 'Unified-' (e.g. 'Unified-gcp-ztgw-us-central1'). Defaults to Unified-<gateway_name>."
  type        = string
  default     = null
}

variable "location_template_id" {
  description = "Optional ID of an existing location template in the Zscaler tenant. If null, location_template_name is looked up."
  type        = number
  default     = null
}

variable "location_template_name" {
  description = "Name of the location template to apply to the gateway (defaults to 'Default Location Template')."
  type        = string
  default     = "Default Location Template"
}

variable "iam_principals" {
  description = "List of GCP IAM principals (Service Accounts, Users, Groups) authorized to bind Intercept Endpoint Groups (IEG) to this gateway's Intercept Deployment Group (IDG). type must be USER, GROUP, or SERVICE_ACCOUNT."
  type = list(object({
    type  = string
    value = string
  }))
  default = []
}

variable "iam_principal_email" {
  description = "Optional IAM user/service-account principal email for the gateway provisioning data (legacy single-string argument)."
  type        = string
  default     = ""
}
