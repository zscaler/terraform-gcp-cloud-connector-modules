# nsi-security-profile-group

Creates a Security Profile Group in the consumer project and attaches a
Custom Intercept Security Profile to it. Firewall policy rules whose
`action = apply_security_profile_group` reference the group created by
this module.

## Scope

The resource is created under `project_id`. The `scope` input accepts
`"project"` and defaults to `"project"`; it must match the scope of the
referenced Security Profile. It is exposed so callers pin the scope
explicitly in their configuration and mirror the underlying GCP Network
Security API surface.

## Design Notes

- Attaches a single custom-intercept profile.
- The `custom_intercept_profile_id` input is the full resource ID of
  the Security Profile — typically an output from
  [`nsi-security-profile`](../nsi-security-profile).
- No `provider` block is declared here; provider configuration lives at
  the root of the caller.

## Example

```hcl
module "nsi_spg" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/nsi-security-profile-group?ref=v0.1.0"

  name                        = "acme-nsi-spg"
  project_id                  = "acme-prod"
  custom_intercept_profile_id = module.nsi_sp.security_profile_id
}
```

## Reference

Inputs, outputs, providers, and resources are generated from the module
by [`terraform-docs`](https://terraform-docs.io/):

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
