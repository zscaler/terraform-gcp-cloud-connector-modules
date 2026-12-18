variable "endpoint_group_id" {
  description = "Short name for the intercept endpoint group. Becomes the resource's intercept_endpoint_group_id."
  type        = string

  validation {
    condition     = length(var.endpoint_group_id) > 0 && length(var.endpoint_group_id) <= 63
    error_message = "endpoint_group_id must be between 1 and 63 characters."
  }
}

variable "project_id" {
  description = "Project in which the intercept endpoint group is created."
  type        = string
}

variable "location" {
  description = "Location of the intercept endpoint group. NSI endpoint groups are currently global."
  type        = string
  default     = "global"
}

variable "intercept_deployment_group" {
  description = "Zscaler-provided Intercept Deployment Group resource ID (from the Zscaler portal)."
  type        = string

  validation {
    condition     = length(var.intercept_deployment_group) > 0
    error_message = "intercept_deployment_group must be provided (obtained from the Zscaler portal)."
  }
}

variable "vpc_associations" {
  description = <<-EOT
    VPC networks to associate with this intercept endpoint group. Keys are
    stable identifiers used in the association name and surfaced in outputs.
    Values carry the VPC self_link or resource path and an optional override
    for the association name.
  EOT
  type = map(object({
    network_id       = string
    association_name = optional(string)
  }))
  default = {}
}
