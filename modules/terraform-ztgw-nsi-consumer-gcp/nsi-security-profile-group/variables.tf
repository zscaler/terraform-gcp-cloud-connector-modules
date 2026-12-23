variable "name" {
  description = "Name of the security profile group."
  type        = string

  validation {
    condition     = length(var.name) > 0 && length(var.name) <= 63
    error_message = "name must be between 1 and 63 characters."
  }
}

variable "scope" {
  description = <<-EOT
    Parent scope for the Security Profile Group. Must be "project" and
    must match the scope of the referenced Security Profile. Exposed as
    an input so callers pin the scope explicitly and mirror the underlying
    GCP Network Security API surface.
  EOT
  type        = string
  default     = "project"

  validation {
    condition     = var.scope == "project"
    error_message = "scope must be \"project\"."
  }
}

variable "project_id" {
  description = "Project in which the security profile group is created."
  type        = string

  validation {
    condition     = length(var.project_id) > 0
    error_message = "project_id must be non-empty."
  }
}

variable "location" {
  description = "Location of the security profile group. Currently global."
  type        = string
  default     = "global"
}

variable "description" {
  description = "Human-readable description written on the Security Profile Group."
  type        = string
  default     = "Security Profile Group for Zscaler ZTGW."
}

variable "custom_intercept_profile_id" {
  description = "Custom Intercept Security Profile resource ID to attach to this group."
  type        = string
}

variable "labels" {
  description = "Optional labels to attach to the security profile group."
  type        = map(string)
  default     = {}
}
