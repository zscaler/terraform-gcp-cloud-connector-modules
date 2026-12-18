variable "deploy_key" {
  description = "Naming prefix used for every resource created by this composition."
  type        = string

  validation {
    condition     = length(var.deploy_key) > 0 && length(var.deploy_key) <= 40
    error_message = "deploy_key must be between 1 and 40 characters (keeps derived names under GCP's 63-char limit)."
  }
}

variable "project_id" {
  description = <<-EOT
    Consumer project where every consumer-side resource lives: the endpoint
    group, the per-VPC associations, the security profile, the security
    profile group, and the per-VPC firewall policies + rules.
  EOT
  type        = string
}

variable "location" {
  description = "Location for NSI resources. Currently global."
  type        = string
  default     = "global"
}

variable "intercept_deployment_group" {
  description = "Zscaler-provided Intercept Deployment Group resource ID (from the Zscaler portal). Format: projects/<producer>/locations/global/interceptDeploymentGroups/<idg>."
  type        = string
}

variable "security_profile_scope" {
  description = <<-EOT
    Scope for the Security Profile and Security Profile Group resources.
    Must be "project" — every NSI resource is scoped to project_id.
    Exposed as an input so callers pin the scope explicitly in their
    configuration and mirror the underlying GCP Network Security API
    surface.
  EOT
  type        = string
  default     = "project"

  validation {
    condition     = var.security_profile_scope == "project"
    error_message = "security_profile_scope must be \"project\"."
  }
}

variable "vpcs" {
  description = <<-EOT
    Consumer VPCs to onboard. Keys are short, stable identifiers used in
    derived resource names — they must match ^[a-z0-9][a-z0-9-]{0,19}$.

    Single-VPC deployments pass one entry; multi-VPC (hub-and-spoke,
    multi-region, multi-BU) deployments pass N entries. One IEG is shared
    across all entries; one association + one firewall policy is created
    per entry that yields at least one rule.

    Field semantics (direction is baked into the field name, so it is
    unambiguous which side of a flow each list applies to):

      * network_id                — self_link / resource path of the VPC
                                    (must already exist; the module never
                                    creates VPCs).
      * ingress_sources           — SOURCE CIDRs of ingress flows to steer
                                    into ZTGW. [] to skip the ingress
                                    intercept rule.
      * egress_destinations       — DESTINATION CIDRs of egress flows to
                                    steer into ZTGW. Set to ["0.0.0.0/0"]
                                    to intercept every outbound flow (the
                                    canonical POV pattern). [] to skip the
                                    egress intercept rule.
      * ingress_allow_sources     — trusted ingress SOURCE CIDRs allowed
                                    without inspection. [] to skip.
      * egress_bypass_destinations — DESTINATION CIDRs to EXEMPT from egress
                                    interception. Emitted as an EGRESS allow
                                    rule at a higher priority (lower number)
                                    than the egress-intercept rule, so
                                    packets to those destinations follow
                                    normal VPC routing and never leave for
                                    the ZTGW dataplane.
                                    Typical use: the VPC's own CIDR,
                                    RFC1918 space, Google APIs
                                    (199.36.153.4/30, 199.36.153.8/30),
                                    IAP tunnel (35.235.240.0/20),
                                    health-checker ranges (35.191.0.0/16,
                                    130.211.0.0/22), or a bastion CIDR in
                                    a peered VPC. Without this, an
                                    "intercept everything" rule
                                    (egress_destinations = ["0.0.0.0/0"])
                                    also captures intra-VPC / peered /
                                    private-Google-access traffic and can
                                    black-hole management SSH, health
                                    checks, and metadata calls if the
                                    ZTGW dataplane doesn't return those
                                    flows. [] to skip creating the
                                    bypass rule.
      * *_priority                — firewall policy rule priorities.
                                    Defaults are fine for a single-policy
                                    deployment.
      * enable_firewall_logging   — logs on the created firewall rules.

    A VPC entry with all four CIDR lists empty still gets its IEG
    association created — this lets you attach the endpoint group in
    advance of adding rules, without inflicting an empty firewall policy
    on the VPC. Firewall policy + association are only created when at
    least one rule would be produced.
  EOT

  type = map(object({
    network_id                    = string
    existing_firewall_policy_name = optional(string, null)
    ingress_sources               = optional(list(string), [])
    egress_destinations           = optional(list(string), [])
    ingress_allow_sources         = optional(list(string), [])
    egress_bypass_destinations    = optional(list(string), [])
    ingress_rule_priority         = optional(number, 100)
    egress_rule_priority          = optional(number, 101)
    allow_ingress_rule_priority   = optional(number, 90)
    egress_bypass_rule_priority   = optional(number, 80)
    enable_firewall_logging       = optional(bool, true)
  }))

  validation {
    condition     = length(var.vpcs) > 0
    error_message = "At least one VPC must be provided."
  }

  validation {
    condition = alltrue([
      for k, _ in var.vpcs : can(regex("^[a-z0-9][a-z0-9-]{0,19}$", k))
    ])
    error_message = "Each vpcs key must be 1-20 chars, lowercase alphanumerics or hyphens, starting with alphanumeric."
  }
}
