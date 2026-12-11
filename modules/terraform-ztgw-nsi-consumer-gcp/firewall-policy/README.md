# firewall-policy

Creates a global network firewall policy, associates it with one or more
consumer VPCs, and materialises a caller-provided map of firewall policy
rules.

## Design Notes

- Rules are supplied as a `map(object(...))` so callers can add or remove
  rules without touching module code and without churning terraform state.
- Rule action `apply_security_profile_group` expects the caller to pass the
  Security Profile Group resource ID (e.g. an output from
  `nsi-security-profile-group`). The module transparently wraps it in the
  `//networksecurity.googleapis.com/...` form required by the underlying API.
- Direction-appropriate match fields are enforced: only `src_ip_ranges` is
  applied to INGRESS rules and only `dest_ip_ranges` to EGRESS rules.
- No default rules. The module ships zero opinion about which CIDRs get
  intercepted — callers must state their intent explicitly.

## Example

```hcl
module "firewall_policy" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/firewall-policy?ref=v0.1.0"

  name       = "acme-nsi-policy"
  project_id = "acme-prod"

  vpc_associations = {
    vpc-1 = { network_id = data.google_compute_network.consumer.id }
  }

  rules = {
    "allow-health-check" = {
      priority       = 90
      direction      = "INGRESS"
      action         = "allow"
      src_ip_ranges  = ["35.191.0.0/16"]
      enable_logging = false
    }
    "intercept-ingress" = {
      priority                  = 100
      direction                 = "INGRESS"
      action                    = "apply_security_profile_group"
      security_profile_group_id = module.nsi_spg.security_profile_group_id
      src_ip_ranges             = ["10.1.0.0/16"]
    }
  }
}
```

## Reference

Inputs, outputs, providers, and resources are generated from the module
by [`terraform-docs`](https://terraform-docs.io/):

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
