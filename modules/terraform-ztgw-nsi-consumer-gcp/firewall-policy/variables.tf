variable "name" {
  description = "Name of the global network firewall policy."
  type        = string

  validation {
    condition     = length(var.name) > 0 && length(var.name) <= 63
    error_message = "name must be between 1 and 63 characters."
  }
}

variable "project_id" {
  description = "Project in which the firewall policy is created."
  type        = string
}

variable "description" {
  description = "Human-readable description written on the firewall policy."
  type        = string
  default     = "Consumer firewall policy managed by ztgw-terraform-modules."
}

variable "existing_firewall_policy_name" {
  description = "Optional name of an existing Network Firewall Policy to attach rules to, instead of creating a new policy and association (prevents GCP single-policy-per-VPC collisions)."
  type        = string
  default     = null
}

variable "vpc_associations" {
  description = <<-EOT
    VPC networks to associate this firewall policy with. Keys are stable
    identifiers used in the association name and are surfaced verbatim in
    outputs. Values are the VPC self_link or full resource path (typically
    `data.google_compute_network.<name>.id`).
  EOT
  type = map(object({
    network_id       = string
    association_name = optional(string)
  }))
  default = {}
}

variable "rules" {
  description = <<-EOT
    Firewall policy rules to create on this policy. Keys are stable
    identifiers (become part of the rule description when no description is
    provided). Rules are typically one of:

      * A plain allow/deny rule matching src_ip_ranges or dest_ip_ranges.
      * An intercept rule with action = "apply_security_profile_group" and
        security_profile_group_id set to a Security Profile Group ID (the
        full `//networksecurity.googleapis.com/...` form is added
        automatically).

    Only one of src_ip_ranges / dest_ip_ranges is expected to be set on a
    given rule, depending on direction.
  EOT

  type = map(object({
    priority                  = number
    direction                 = string
    action                    = string
    description               = optional(string)
    enable_logging            = optional(bool, true)
    disabled                  = optional(bool, false)
    security_profile_group_id = optional(string)
    src_ip_ranges             = optional(list(string))
    dest_ip_ranges            = optional(list(string))
    ip_protocol               = optional(string, "all")
    ports                     = optional(list(string))
  }))
  default = {}

  validation {
    condition = alltrue([
      for _, r in var.rules : contains(["INGRESS", "EGRESS"], r.direction)
    ])
    error_message = "Each rule's direction must be either INGRESS or EGRESS."
  }

  validation {
    condition = alltrue([
      for _, r in var.rules : contains(["allow", "deny", "apply_security_profile_group", "goto_next"], r.action)
    ])
    error_message = "Each rule's action must be one of: allow, deny, apply_security_profile_group, goto_next."
  }

  validation {
    condition = alltrue([
      for _, r in var.rules : r.action != "apply_security_profile_group" || (r.security_profile_group_id != null && r.security_profile_group_id != "")
    ])
    error_message = "Rules with action=apply_security_profile_group must set security_profile_group_id."
  }
}
