# nsi-security-profile

Creates a Custom Intercept Security Profile in the consumer project.
The profile carries the intercept behaviour that firewall policy rules
apply to selected traffic; it is then wrapped by a Security Profile
Group and referenced from a firewall policy rule's
`apply_security_profile_group` action.

## Scope

The resource is created under `project_id`. The `scope` input accepts
`"project"` and defaults to `"project"`. It is exposed so callers pin
the scope explicitly in their configuration and mirror the underlying
GCP Network Security API surface.

## Design Notes

- The module does not declare a `provider` block. Root configuration
  owns credentials, impersonation, region, and quota project.
- The profile references the Intercept Endpoint Group by full resource
  ID. Multiple Security Profiles may share a single IEG.
- Only the `CUSTOM_INTERCEPT` type is created by this module.

## Example

```hcl
module "nsi_sp" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/nsi-security-profile?ref=v0.1.0"

  name                        = "acme-nsi-sp"
  project_id                  = "acme-prod"
  intercept_endpoint_group_id = module.nsi_eg.endpoint_group_id
}
```

## Reference

Inputs, outputs, providers, and resources are generated from the module
by [`terraform-docs`](https://terraform-docs.io/):

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
