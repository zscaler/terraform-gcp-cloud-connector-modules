# nsi-endpoint-group

Creates a single project-scoped Network Security Integration Intercept
Endpoint Group that binds to a Zscaler-provided Intercept Deployment Group,
plus one association per consumer VPC.

## Design Notes

- The endpoint group itself is a singleton per module instantiation. One
  endpoint group is reused across all associations — this fits both the
  common hub-and-spoke topology (multiple VPCs sharing one IEG) and the
  single-VPC case.
- Associations are `for_each`-driven off a `vpc_associations` map so callers
  can add or remove VPCs without churning state on the endpoint group.
- Uses the `google-beta` provider — NSI resources live under
  `network_security_intercept_*`.
- Endpoint group resources are always project-scoped; no `scope` toggle
  is exposed here.

## Example

```hcl
module "nsi_endpoint_group" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/nsi-endpoint-group?ref=v0.1.0"

  endpoint_group_id          = "acme-nsi-eg"
  project_id                 = "acme-prod"
  intercept_deployment_group = "projects/zscaler-producer/locations/global/interceptDeploymentGroups/acme-idg"

  vpc_associations = {
    vpc-1 = { network_id = data.google_compute_network.a.id }
    vpc-2 = { network_id = data.google_compute_network.b.id }
  }
}
```

## Reference

Inputs, outputs, providers, and resources are generated from the module
by [`terraform-docs`](https://terraform-docs.io/):

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
