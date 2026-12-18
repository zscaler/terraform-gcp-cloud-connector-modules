variable "name" {
  description = "Name of the custom intercept security profile."
  type        = string

  validation {
    condition     = length(var.name) > 0 && length(var.name) <= 63
    error_message = "name must be between 1 and 63 characters."
  }
}

variable "scope" {
  description = <<-EOT
    Parent scope for the Security Profile. Must be "project"; the resource
    is created under project_id. Exposed as an input so callers pin the
    scope explicitly in their configuration and mirror the underlying GCP
    Network Security API surface.
  EOT
  type        = string
  default     = "project"

  validation {
    condition     = var.scope == "project"
    error_message = "scope must be \"project\"."
  }
}

variable "project_id" {
  description = "Project in which the security profile is created."
  type        = string

  validation {
    condition     = length(var.project_id) > 0
    error_message = "project_id must be non-empty."
  }
}

variable "location" {
  description = "Location of the security profile. Currently global."
  type        = string
  default     = "global"
}

variable "description" {
  description = "Human-readable description written on the Security Profile."
  type        = string
  default     = "Custom intercept Security Profile for Zscaler ZTGW."
}

variable "intercept_endpoint_group_id" {
  description = "Intercept Endpoint Group resource ID the profile binds to."
  type        = string
}

variable "labels" {
  description = "Optional labels to attach to the security profile."
  type        = map(string)
  default     = {}
}
