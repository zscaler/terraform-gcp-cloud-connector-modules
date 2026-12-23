variable "project_id" {
  description = "Consumer project where consumer-side NSI resources are created."
  type        = string
}

variable "region" {
  description = "Default provider region. NSI resources themselves are global."
  type        = string
  default     = "us-central1"
}

variable "deploy_key" {
  description = "Naming prefix for every resource created by this example."
  type        = string
  default     = "ztgw-nsi"
}

variable "intercept_deployment_group" {
  description = "Zscaler-provided Intercept Deployment Group resource ID."
  type        = string
}

variable "vpcs" {
  description = <<-EOT
    Consumer VPCs to onboard. Pass one entry for a single-VPC deployment
    or N entries for hub-and-spoke / multi-VPC / multi-BU. One IEG is
    shared across all entries; one association + one firewall policy is
    created per entry that yields at least one rule.

    Map keys are short, stable identifiers (^[a-z0-9][a-z0-9-]{0,19}$) —
    they become resource-name suffixes (e.g. deploy_key-fp-<key>).

    Per-VPC fields:
      * network_name                — name of an existing VPC in project_id
                                      to onboard. This example looks it up
                                      via `data "google_compute_network"`;
                                      the VPC itself is NOT created here.
      * ingress_sources             — INGRESS SOURCE CIDRs to steer into
                                      ZTGW. [] to skip the ingress rule.
      * egress_destinations         — EGRESS DESTINATION CIDRs to steer
                                      into ZTGW. Set to ["0.0.0.0/0"] for
                                      the canonical POV pattern (every
                                      outbound flow goes through ZS). [] to
                                      skip the egress rule.
      * ingress_allow_sources       — trusted INGRESS SOURCE CIDRs allowed
                                      without inspection. [] to skip.
      * egress_bypass_destinations  — DESTINATION CIDRs to EXEMPT from
                                      egress interception (higher-priority
                                      allow rule; those packets never leave
                                      for the ZTGW dataplane). Required
                                      companion to
                                      egress_destinations = ["0.0.0.0/0"]:
                                      without it, IAP SSH, GCP
                                      health-checkers, and private Google
                                      APIs get steered to ZS and their
                                      return path breaks. Standard list is
                                      shown in terraform.tfvars.example.
      * enable_firewall_logging     — logs on the created firewall rules
                                      (default true).
  EOT

  type = map(object({
    network_name                  = string
    existing_firewall_policy_name = optional(string, null)
    ingress_sources               = optional(list(string), [])
    egress_destinations           = optional(list(string), [])
    ingress_allow_sources         = optional(list(string), [])
    egress_bypass_destinations    = optional(list(string), [])
    enable_firewall_logging       = optional(bool, true)
  }))

  validation {
    condition     = length(var.vpcs) > 0
    error_message = "At least one VPC entry must be provided."
  }

  validation {
    condition = alltrue([
      for k, _ in var.vpcs : can(regex("^[a-z0-9][a-z0-9-]{0,19}$", k))
    ])
    error_message = "Each vpcs key must be 1-20 chars, lowercase alphanumerics or hyphens, starting with alphanumeric."
  }
}
