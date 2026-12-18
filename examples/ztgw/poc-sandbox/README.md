# poc-sandbox

Self-contained POC and sandbox lab reference. Provisions every layer a real deployment
would normally already have in place — VPC, Cloud NAT, IAP-only bastion,
private-only workload — and wires the NSI consumer modules on top so
outbound workload traffic is intercepted by Zscaler.

The stack is intended for lab validation, demos, and walkthroughs. It is
not a template for production; production deployments should model
brownfield usage —
[`../consumer-brownfield`](../consumer-brownfield/) is the reference for
that case.

## What gets built

```
        ┌─────────────────── project_id ────────────────────────────┐
        │                                                            │
        │   VPC (<deploy_key>-vpc)                                   │
        │   └─ Subnet (<deploy_key>-subnet, network_cidr)            │
        │                                                            │
        │   Cloud Router + Cloud NAT                                 │
        │     (egress path for the private-only workload VM)         │
        │                                                            │
        │   ┌─ Bastion VM (private-only, tag=bastion)                │
        │   │    reachable via `gcloud ssh --tunnel-through-iap`     │
        │   │                                                        │
        │   └─ Workload VM (private-only, tag=workload)              │
        │        reachable only from bastion inside the VPC          │
        │        curl / test traffic runs here                       │
        │                                                            │
        │   NSI plumbing (via modules/consumer/nsi-consumer)         │
        │     IEG  →  Security Profile  →  Security Profile Group    │
        │        └────────── associates to VPC                       │
        │     Firewall Policy (global) + VPC association             │
        │        + intercept-egress rule on workload_egress_destinations│
        │                                                            │
        └────────────────────────────────────────────────────────────┘

        Workload VM egress path:
          workload ─► firewall policy ─► SPG ─► SP ─► IEG
                   ─► Intercept Deployment Group (Zscaler-side)
                   ─► Zscaler Zero Trust Gateway fleet
```

## Prerequisites

- Terraform `>= 1.9`.
- Providers `hashicorp/google` and `hashicorp/google-beta` at
  `>= 7.27, < 8.0`.
- A GCP project where you have permission to create networks, VMs, and
  NAT.
- A Zscaler-provided Intercept Deployment Group (IDG) resource ID.
- Required APIs enabled on `project_id`:

  ```bash
  gcloud services enable \
    compute.googleapis.com \
    networksecurity.googleapis.com \
    iap.googleapis.com \
    --project=${PROJECT_ID}
  ```

- An authenticated GCP identity holding on `project_id`:
  - `roles/compute.admin` (VPC, subnet, VM, firewall, router, NAT).
  - `roles/networksecurity.admin` (NSI plumbing).
  - `roles/iam.serviceAccountUser` on the default Compute SA (needed
    to attach the service account to the VMs).
  - `roles/iap.tunnelResourceAccessor` on the project or bastion (to
    SSH via IAP).
  - `roles/serviceusage.serviceUsageConsumer`.

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars    # set project_id and intercept_deployment_group at minimum
terraform init
terraform plan
terraform apply
```

Terraform prints copy-pasteable SSH commands as outputs:

```bash
terraform output bastion_ssh_command
# gcloud compute ssh $USER@<deploy_key>-bastion \
#                --project=$PROJECT_ID --zone=... --tunnel-through-iap

# From inside the bastion:
terraform output workload_ssh_via_bastion_command
# ssh $USER@<workload-internal-ip>

# From inside the workload VM — sanity-check egress:
terraform output verify_egress_via_curl
# curl -s https://ifconfig.me && echo
```

The workload VM has no public IP; every outbound packet goes through
Cloud NAT, and the NSI firewall policy intercepts it before Cloud NAT
emits it. When the IDG points at a live ZTGW deployment, the intercept
path is exercised on every request the workload initiates.

## Bypass list

`workload_egress_destinations` defaults to `0.0.0.0/0` so the workload's
outbound is fully intercepted — but that same rule matches the return
paths for management traffic. Without a bypass, IAP SSH and other
management traffic will break the moment the intercept rule attaches.

The example installs a higher-priority EGRESS allow rule for the
following ranges by default (see `variables.tf` for the full rationale):

| Range | Purpose |
| --- | --- |
| `<network_cidr>` (e.g. `10.42.0.0/24`) | Intra-VPC — bastion → workload SSH and back |
| `35.235.240.0/20` | IAP TCP forwarding return path |
| `35.191.0.0/16` | GCP health checkers |
| `130.211.0.0/22` | Legacy GCP health-check range |
| `199.36.153.8/30` | `private.googleapis.com` |
| `199.36.153.4/30` | `restricted.googleapis.com` |

Overrides:

- **Add extras** (e.g. peered admin network):

  ```hcl
  management_bypass_destinations = [
    "35.235.240.0/20", "35.191.0.0/16", "130.211.0.0/22",
    "199.36.153.8/30", "199.36.153.4/30",
    "10.99.0.0/16",   # peered admin
  ]
  ```

- **Full override** — replace the computed default entirely:

  ```hcl
  egress_bypass_destinations = ["10.42.0.0/24"]
  ```

- **Intercept everything**, including IAP and intra-VPC:

  ```hcl
  egress_bypass_destinations = []
  ```

  Sensible only when the ZTGW dataplane is fully healthy and expected
  to see and return every flow. IAP SSH is expected to break in that
  mode.

## Verification

```bash
gcloud beta network-security intercept-endpoint-groups describe \
  ${DEPLOY_KEY}-eg --location=global --project=${PROJECT_ID}

gcloud compute network-firewall-policies rules list \
  --firewall-policy=${DEPLOY_KEY}-fp-vpc-1 --global-firewall-policy \
  --project=${PROJECT_ID}
```

## Cleanup

```bash
terraform destroy
```

Every resource name is derived from `deploy_key`, so multiple stacks
can run side-by-side and be destroyed independently.
