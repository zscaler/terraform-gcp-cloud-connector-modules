# consumer-brownfield

Reference example that layers Zscaler NSI on top of one or more existing
GCP VPCs. This is the recommended starting point for real deployments —
single VPC or multi-VPC — because it exercises the same code path a
customer's own Terraform would.

- **VPC(s), subnets, routing, workloads: not created.** They must
  already exist in `project_id`.
- **Everything on the NSI path is created**: Intercept Endpoint Group,
  one IEG-to-VPC association per entry in `vpcs`, Security Profile,
  Security Profile Group, and one global network Firewall Policy per
  VPC that produces rules.

If you need a full end-to-end lab stack (VPC + Cloud NAT + bastion +
workload + NSI in one apply), see
[`../consumer-fullstack`](../consumer-fullstack/).

## Prerequisites

- Terraform `>= 1.9`.
- Providers `hashicorp/google` and `hashicorp/google-beta` at
  `>= 7.27, < 8.0`.
- One or more existing VPCs in `project_id`. The consumer VPC(s) should have
  `networkFirewallPolicyEnforcementOrder = "BEFORE_CLASSIC_FIREWALL"` (set via
  `network_firewall_policy_enforcement_order = "BEFORE_CLASSIC_FIREWALL"` on
  the VPC's `google_compute_network` resource) so Network Firewall Policies
  evaluate before classic VPC firewall rules.
- A Zscaler-provided Intercept Deployment Group (IDG) resource ID.
- An authenticated GCP identity — `gcloud auth application-default
  login`, a service account key file, or provider-side impersonation —
  holding on `project_id`:
  - `roles/compute.networkAdmin` (firewall policy + VPC association).
  - `roles/networksecurity.admin` (endpoint group, security profile,
    security profile group).
  - `roles/serviceusage.serviceUsageConsumer`.

## The `vpcs` map — one shape for one or many

The example takes a `vpcs = map(object(...))`. One entry per VPC that
should get an IEG association (and, if it supplies rules, a firewall
policy).

Map keys are **labels only** — they become resource-name suffixes
(`${deploy_key}-fp-<key>`, `${deploy_key}-eg-<key>`). Use whatever's
meaningful to your setup (`prod-us-west1`, `data-plane`,
`acme-corp-hub`, …). **They do not imply any topology or relationship
between the VPCs**; every entry is onboarded independently. See
[Topology considerations](#topology-considerations--what-this-module-manages-and-doesnt)
below for how to express the two common shapes.

Per-VPC fields — direction is baked into every CIDR-list field name so
there's no source/destination ambiguity:

| Field | Direction | Role |
| --- | --- | --- |
| `ingress_sources` | INGRESS | Source CIDRs to steer into ZTGW |
| `egress_destinations` | EGRESS | Destination CIDRs to steer into ZTGW |
| `ingress_allow_sources` | INGRESS | Trusted sources allowed without inspection (Google IAP and health checks are automatically allowed) |
| `egress_bypass_destinations` | EGRESS | Destinations that bypass ZTGW entirely (private subnets, Google APIs, etc.) |
| `existing_firewall_policy_name` | N/A | (Optional) Name or ID of an existing Network Firewall Policy associated with this VPC. Rules attach directly to it, avoiding single-policy-per-VPC collisions. |

`egress_destinations = ["0.0.0.0/0"]` is the canonical POV setting —
after apply, `curl -v ipinfo.io` from a workload in that VPC will show
a Zscaler egress IP instead of your Cloud NAT IP.

### Attaching to an Existing Network Firewall Policy (Collision Prevention)
Google Cloud strictly enforces that each VPC network can be associated with at most **one** global network firewall policy. If your VPC network already has a firewall policy attached, pass its name or resource ID via `existing_firewall_policy_name`:

```hcl
vpcs = {
  vpc-1 = {
    network_name                  = "acme-prod-hub"
    existing_firewall_policy_name = "my-existing-global-policy"
    egress_destinations           = ["0.0.0.0/0"]
    egress_bypass_destinations    = [
      "10.0.0.0/16",
      "35.235.240.0/20",
      "35.191.0.0/16",
      "130.211.0.0/22",
      "199.36.153.8/30",
      "199.36.153.4/30"
    ]
  }
}
```
Terraform will attach the ZTGW interception rules directly into your existing policy and skip creating a duplicate association.

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars
terraform init
terraform plan
terraform apply
```

## Minimal `terraform.tfvars` — one VPC, POV pattern

```hcl
project_id                 = "acme-prod"
region                     = "us-central1"
deploy_key                 = "acme-nsi"
intercept_deployment_group = "projects/zscaler-producer/locations/global/interceptDeploymentGroups/acme-idg"

vpcs = {
  vpc-1 = {
    network_name        = "acme-prod-hub"
    egress_destinations = ["0.0.0.0/0"]
    egress_bypass_destinations = [
      "10.0.0.0/24",     # your VPC's subnet
      "35.235.240.0/20", # IAP TCP forwarding
      "35.191.0.0/16",   # GCP health checkers
      "130.211.0.0/22",  # legacy health-check range
      "199.36.153.8/30", # private.googleapis.com
      "199.36.153.4/30", # restricted.googleapis.com
    ]
  }
}
```

## Multi-VPC `terraform.tfvars` (independent-egress pattern)

Each VPC has its own outbound egress (own Cloud NAT / own routes). Onboard
each independently — one entry per VPC:

```hcl
project_id                 = "acme-prod"
region                     = "us-central1"
deploy_key                 = "acme-nsi"
intercept_deployment_group = "projects/zscaler-producer/locations/global/interceptDeploymentGroups/acme-idg"

vpcs = {
  vpc-1 = {
    network_name               = "acme-prod-us-west1"
    egress_destinations        = ["0.0.0.0/0"]
    egress_bypass_destinations = ["10.0.0.0/24", "35.235.240.0/20", "35.191.0.0/16", "130.211.0.0/22", "199.36.153.8/30", "199.36.153.4/30"]
  }
  vpc-2 = {
    network_name               = "acme-prod-us-east1"
    egress_destinations        = ["0.0.0.0/0"]
    egress_bypass_destinations = ["10.1.0.0/24", "35.235.240.0/20", "35.191.0.0/16", "130.211.0.0/22", "199.36.153.8/30", "199.36.153.4/30"]
  }
  vpc-3 = {
    network_name               = "acme-prod-europe-west1"
    egress_destinations        = ["0.0.0.0/0"]
    egress_bypass_destinations = ["10.2.0.0/24", "35.235.240.0/20", "35.191.0.0/16", "130.211.0.0/22", "199.36.153.8/30", "199.36.153.4/30"]
  }
  # IEG-attached, no firewall policy yet — add CIDRs later to activate rules:
  vpc-4 = { network_name = "acme-dev-vpc" }
}
```

Every entry shares the same IEG (`acme-nsi-eg`), Security Profile
(`acme-nsi-sp`), and Security Profile Group (`acme-nsi-spg`); each gets
its own firewall policy (`acme-nsi-fp-vpc-1`, `acme-nsi-fp-vpc-2`, …)
attached to its own VPC.

## Topology considerations — what this module manages (and doesn't)

Every entry in `vpcs` results in **one IEG-to-VPC association** and,
if it produces rules, **one firewall policy attached to that VPC**.
Nothing about how VPCs connect to each other is managed here.

Two common shapes to express with the same schema:

### 1. Independent VPCs (each handles its own egress)

Each VPC has its own outbound path (own Cloud NAT / own routes) and no
egress traffic transits any other VPC. Onboard each independently — one
entry per VPC in `vpcs`. This is the shape shown in the Multi-VPC
example above.

```
    ┌───────────────────────┐   ┌───────────────────────┐   ┌───────────────────────┐
    │  vpc-1                │   │  vpc-2                │   │  vpc-3                │
    │   ├─ own egress path  │   │   ├─ own egress path  │   │   ├─ own egress path  │
    │   ├─ IEG association  │   │   ├─ IEG association  │   │   ├─ IEG association  │
    │   └─ firewall policy  │   │   └─ firewall policy  │   │   └─ firewall policy  │
    └───────────┬───────────┘   └───────────┬───────────┘   └───────────┬───────────┘
                │ intercept                 │ intercept                 │ intercept
                │                           │                           │
                └───────────────┬───────────┴───────────────────────────┘
                                │
                                ▼
                      ┌───────────────────┐
                      │  Shared IEG       │
                      │  Shared SP + SPG  │  ← one per module instantiation
                      └─────────┬─────────┘
                                ▼
                      ┌────────────────────┐
                      │ Zero Trust Gateway │  ← Zscaler-managed
                      │  fleet             │    (not this repo)
                      └─────────┬──────────┘
                                ▼
                      ┌───────────────────┐
                      │  Zscaler ZIA/ZPA  │
                      └───────────────────┘
```

Each VPC's egress is intercepted at *its own* firewall policy, then
delivered to the shared IEG. The `vpcs` map gets **N entries — one per
VPC that participates**.

### 2. Transit-VPC pattern (spokes route through a hub for egress)

If your topology has one "transit" VPC that carries outbound traffic
from one or more other VPCs — spokes routing default (`0.0.0.0/0`) to a
hub via peering, NCC, or Cloud VPN — you only need **one entry in
`vpcs`, for the transit VPC itself**. The intercept happens at the
transit VPC's egress firewall rule when spoke traffic arrives there;
the spokes need no IEG association and no firewall policy.

```
    ┌────────────────────────────────────────────────────────────┐
    │  vpc-1   (the transit VPC — the ONLY entry in `vpcs`)      │
    │   ├─ IEG association                                       │
    │   ├─ firewall policy                                       │
    │   │    egress_destinations        = ["0.0.0.0/0"]          │
    │   │    egress_bypass_destinations = includes spoke CIDRs   │
    │   └─ intercept happens here on the egress rule             │
    └──────────▲───────────▲────────────────────▲────────────────┘
               │           │                    │
               │ peering   │ peering            │ peering
               │  / NCC    │  / NCC             │  / NCC
               │  / VPN    │  / VPN             │  / VPN
               │           │                    │
    ┌ ─ ─ ─ ─ ─┴─ ─ ─┐ ┌ ─ ┴ ─ ─ ─ ─ ─┐ ┌ ─ ─ ─ ┴ ─ ─ ─ ─ ┐
        Spoke VPC 1       Spoke VPC 2       Spoke VPC 3
    │   (no NSI)     │ │  (no NSI)    │ │  (no NSI)       │
        default 0/0       default 0/0       default 0/0
    │   → transit    │ │  → transit   │ │  → transit      │
    └ ─ ─ ─ ─ ─ ─ ─ ─┘ └ ─ ─ ─ ─ ─ ─ ─┘ └ ─ ─ ─ ─ ─ ─ ─ ─ ┘
     (dashed = not managed by this module — no IEG assoc, no FP)

                     transit VPC's intercepted egress
                                 │
                                 ▼
                       ┌───────────────────┐
                       │  Shared IEG       │
                       │  Shared SP + SPG  │
                       └─────────┬─────────┘
                                 ▼
                       ┌────────────────────┐
                       │ Zero Trust Gateway │  ← Zscaler-managed
                       │  fleet             │    (not this repo)
                       └─────────┬──────────┘
                                 ▼
                       ┌───────────────────┐
                       │  Zscaler ZIA/ZPA  │
                       └───────────────────┘
```

Dashed spoke boxes = not managed by this module (no IEG association, no
firewall policy). Solid transit box = the single entry in `vpcs`. The
`vpcs` map gets **one entry — for the transit VPC only**.

```hcl
vpcs = {
  vpc-1 = {  # the transit VPC that carries spoke egress
    network_name        = "prod-hub"
    egress_destinations = ["0.0.0.0/0"]
    egress_bypass_destinations = [
      "10.0.0.0/16",     # hub's own subnet
      "10.1.0.0/16",     # peered spoke #1 subnet (keeps spoke↔hub intra-network flows local)
      "10.2.0.0/16",     # peered spoke #2 subnet
      "35.235.240.0/20", # IAP + standard GCP infra bypasses
      "35.191.0.0/16", "130.211.0.0/22",
      "199.36.153.8/30", "199.36.153.4/30",
    ]
  }
  # No entries for spokes — their outbound egress is intercepted at the
  # transit VPC's egress rule when packets arrive there via peering.
}
```

### Not managed by this module (caller's responsibility)

- VPC peering and route exchange (`google_compute_network_peering` /
  `google_compute_network_peering_routes_config`).
- Custom routes on spokes pointing default → transit VPC
  (`google_compute_route` with `next_hop_ilb` / `next_hop_instance` /
  peering next-hop).
- Network Connectivity Center hubs and spokes.
- Network Virtual Appliances (NVAs) if you insert one in the transit
  VPC.
- Cloud NAT (each VPC's own egress translation, if you don't rely on
  the CC for egress).

If you need the routing that carries spoke traffic to the transit VPC,
that's a separate layer of Terraform (or a network-team-owned config)
outside this module. The NSI plumbing here is agnostic about how the
packet arrives at any given VPC — it only defines what happens at the
firewall-policy level once it does.

## Before you widen egress to `0.0.0.0/0` — the bypass list

An intercept rule matching `0.0.0.0/0` also matches:

- IAP SSH **return** traffic from `35.235.240.0/20` — if this hits ZS,
  your `gcloud ssh --tunnel-through-iap` session drops the moment the
  rule attaches.
- GCP health checkers (`35.191.0.0/16`, `130.211.0.0/22`) — if this
  hits ZS, load-balancer health checks flip to unhealthy.
- `private.googleapis.com` / `restricted.googleapis.com` — if this
  hits ZS, workload calls to Google metadata / logging / monitoring
  break.

`egress_bypass_destinations` installs a higher-priority allow rule
(priority 80, i.e. evaluated before the intercept rule at 101) that
keeps those flows on native VPC routing. The six standard CIDRs shown
in the examples above cover the common trap cases; add your own peered
networks, private-endpoint ranges, and health-check sources as needed.

## Verification

After apply, sanity-check with `gcloud`:

```bash
gcloud beta network-security intercept-endpoint-groups describe \
  ${DEPLOY_KEY}-eg --location=global --project=${PROJECT_ID}

gcloud beta network-security intercept-endpoint-group-associations list \
  --location=global --project=${PROJECT_ID}

# One policy per VPC entry that produced rules:
for k in vpc-1 vpc-2 vpc-3; do
  gcloud compute network-firewall-policies rules list \
    --firewall-policy=${DEPLOY_KEY}-fp-${k} --global-firewall-policy \
    --project=${PROJECT_ID}
done
```

## POV traffic proof

From a workload VM in any onboarded VPC:

```bash
curl -v ipinfo.io
```

- **Before apply** (or with the intercept rule not attached): the
  response's IP is your Cloud NAT IP.
- **After apply** with `egress_destinations = ["0.0.0.0/0"]`: the
  response IP is a Zscaler egress IP. Every outbound flow from that
  workload is now transiting the ZTGW dataplane.

## Cleanup

```bash
terraform destroy
```
