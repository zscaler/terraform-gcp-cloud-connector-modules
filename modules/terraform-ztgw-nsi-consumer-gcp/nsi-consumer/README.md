# nsi-consumer

Composition that wires the four consumer-side primitives — Intercept
Endpoint Group, Security Profile, Security Profile Group, and global
network Firewall Policy — into a single call. Intended as the primary
entry point for callers wiring one or more VPCs to a Zscaler-provided
Intercept Deployment Group (IDG).

## What it creates

- **1** Intercept Endpoint Group (singleton per module instantiation).
- **N** IEG-to-VPC associations, one per entry in `var.vpcs`. Always
  created, so a VPC can be attached to the IEG before its firewall
  rules are decided.
- **1** custom-intercept Security Profile.
- **1** Security Profile Group.
- **N** global network Firewall Policies + VPC associations, one per
  VPC entry **that yields at least one rule**. VPC entries with all
  CIDR lists empty do not get a firewall policy (no empty policies
  land in the project).

## The `vpcs` map — labels only, no topology

Every entry in `var.vpcs` corresponds to one IEG association (and one
firewall policy, if rules are produced). Map keys are stable string
labels used as resource-name suffixes (`${deploy_key}-fp-<key>`,
`${deploy_key}-eg-<key>`). Use whatever's meaningful to your
setup — `vpc-1`, `prod-us-west1`, `data-plane`, `acme-corp-hub`, etc.

**Keys do not imply any topology or relationship between the VPCs**;
each entry is onboarded independently. If you have a hub-and-spoke
topology where spokes route through a hub for egress, express that
with a single entry (for the hub) rather than one entry per VPC — see
[Topology considerations](#topology-considerations) below.

## Field naming — direction is explicit

Every CIDR-list field on a VPC entry names its direction and role:

| Field | Direction | Role |
| --- | --- | --- |
| `ingress_sources` | INGRESS | Source CIDRs to steer into ZTGW |
| `egress_destinations` | EGRESS | Destination CIDRs to steer into ZTGW |
| `ingress_allow_sources` | INGRESS | Trusted sources allowed without inspection |
| `egress_bypass_destinations` | EGRESS | Destinations that bypass ZTGW entirely (allow rule at higher priority than intercept) |

The word `sources` (ingress) or `destinations` (egress) is baked into
every name so it's unambiguous which side of a flow a list applies to.

## Brownfield-first

The module does not create VPCs, subnets, routes, or workloads. It
expects the consumer network to already exist and takes each VPC as a
`network_id` (self link or resource path). A greenfield reference that
also provisions VPC + subnet + Cloud NAT + bastion + workload lives at
[`examples/consumer-fullstack/`](../../../examples/consumer-fullstack).

## Scope

Every NSI resource is created under `project_id`. The
`security_profile_scope` input accepts `"project"` and defaults to
`"project"`. It is exposed so callers pin the scope explicitly in their
configuration and mirror the underlying GCP Network Security API
surface.

## Authentication

The module is auth-agnostic. Configure the root's `google` and
`google-beta` providers with one of:

- `gcloud auth application-default login` — user auth for interactive
  use.
- `GOOGLE_APPLICATION_CREDENTIALS=/path/to/sa-key.json` — service
  account key file.
- `impersonate_service_account = "..."` on the provider blocks —
  recommended for production; the ADC principal needs
  `roles/iam.serviceAccountTokenCreator` on the target service
  account.

## Example — single VPC (brownfield, most common)

```hcl
data "google_compute_network" "consumer" {
  name    = "prod-hub-vpc"
  project = "acme-prod"
}

module "nsi_consumer" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/nsi-consumer?ref=v0.1.0"

  deploy_key                 = "acme-nsi"
  project_id                 = "acme-prod"
  intercept_deployment_group = "projects/zscaler-producer/locations/global/interceptDeploymentGroups/acme-idg"

  vpcs = {
    vpc-1 = {
      network_id          = data.google_compute_network.consumer.id
      ingress_sources     = ["10.1.0.0/16"]
      egress_destinations = ["10.1.0.0/16"]
    }
  }
}
```

## Example — multi-VPC (independent-egress pattern)

Each VPC has its own outbound egress path. Onboard each independently —
one entry per VPC:

```hcl
module "nsi_consumer" {
  source = "git::https://github.com/zscaler/terraform-google-ztgw.git//modules/consumer/nsi-consumer?ref=v0.1.0"

  deploy_key                 = "acme-nsi"
  project_id                 = "acme-prod"
  intercept_deployment_group = "projects/zscaler-producer/locations/global/interceptDeploymentGroups/acme-idg"

  vpcs = {
    vpc-1 = { network_id = data.google_compute_network.a.id, ingress_sources = ["10.1.0.0/16"], egress_destinations = ["10.1.0.0/16"] }
    vpc-2 = { network_id = data.google_compute_network.b.id, ingress_sources = ["10.2.0.0/16"], egress_destinations = ["10.2.0.0/16"] }
    vpc-3 = { network_id = data.google_compute_network.c.id, ingress_sources = ["10.3.0.0/16"] }
    vpc-4 = { network_id = data.google_compute_network.d.id } # IEG-attached, no firewall policy yet
  }
}
```

The `vpc-4` entry above only creates the IEG association — no firewall
policy, no rules — because all its CIDR lists are empty. Add CIDRs
later to activate rules for that VPC.

## Topology considerations

Every entry in `vpcs` results in one IEG-to-VPC association and (if it
produces rules) one firewall policy attached to that VPC. Nothing about
how VPCs connect to each other is managed here. Two common shapes:

- **Independent VPCs.** Each VPC has its own outbound egress path (own
  Cloud NAT / own routes); no traffic transits any other VPC. One entry
  per VPC in `vpcs`. This is the shape shown in the multi-VPC example
  above.
- **Transit-VPC pattern (hub-and-spoke).** Spokes route their default
  egress through a hub via peering, NCC, or VPN. Include **only the
  hub** in `vpcs` — its egress firewall rule intercepts spoke traffic
  as it transits through. Spokes need no IEG association or firewall
  policy. The caller is responsible for the spoke-side routing (peering
  + custom routes, NCC, or an NVA); this module does not create it.

## Bypassing interception for trusted destinations

An intercept-egress rule matching `0.0.0.0/0` also captures traffic that
should stay inside the VPC or reach other trusted networks directly:
bastion → workload SSH, health checks, private endpoints, peered-VPC
ranges, Google APIs, and so on. The ZTGW dataplane doesn't return every
one of those flows, so leaving them in the intercept path is a common
way to break management access.

`egress_bypass_destinations` installs a higher-priority EGRESS `allow`
rule before the intercept rule; matching packets follow normal VPC
routing and never leave for the ZTGW.

```hcl
vpcs = {
  vpc-1 = {
    network_id                 = data.google_compute_network.consumer.id
    egress_destinations        = ["0.0.0.0/0"]
    egress_bypass_destinations = [
      "10.1.0.0/16",       # this VPC's own subnet — intra-VPC stays local
      "10.2.0.0/16",       # peered spoke
      "199.36.153.8/30",   # private.googleapis.com
    ]
  }
}
```

Rule priorities used by this module (lower = evaluated first):

| Rule | Priority | Notes |
| --- | --- | --- |
| `bypass-egress` | 80 | Bypass — must be lower than intercept-egress. |
| `allow-ingress` | 90 | Trusted ingress sources. |
| `intercept-ingress` | 100 | Ingress → SPG. |
| `intercept-egress` | 101 | Egress → SPG. |

All four are overridable via `*_rule_priority` inputs per VPC.

## Reference

Inputs, outputs, providers, and resources are generated from the module
by [`terraform-docs`](https://terraform-docs.io/):

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
