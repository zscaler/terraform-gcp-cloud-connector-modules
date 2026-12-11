# End-to-End Zscaler GCP ZTGW Reference Example

This example demonstrates the complete **golden standard** workflow to provision a Zscaler-managed Zero Trust Gateway (ZTGW) on Google Cloud and steer customer workload traffic through it in a single `terraform apply`.

---

## What This Does

```text
 1. Submit ZTGW Creation (WDS API)
    PUT /v1/discovery/ztgw/resources/{id}
             │
             ▼
 2. Zscaler UCP / Temporal Workflow
    Orchestrates Crossplane, VPC, IDG, & MIGs
             │
             ▼
 3. Poll Until HEALTHY
    Captures Intercept Deployment Group (IDG) URI
             │
             ▼
 4. Deploy GCP NSI Consumer Plumbing
    • Creates Intercept Endpoint Group (IEG)
    • Associates Customer VPC(s) to IEG
    • Configures Security Profile & Profile Group
    • Applies Network Firewall Policies with Intercept Rules
```

---

## Quickstart

### 1. Copy the Variables Template
```bash
cp terraform.tfvars.example terraform.tfvars
```

### 2. Edit `terraform.tfvars`
Fill in:
* `customer_project_id`: Your GCP project where your workload VPC is hosted.
* `zscaler_discovery_api_host`: Regional discovery URL (e.g. `https://us-west-2.zscaler.discovery.zscalerscm.net`).
* `zscaler_api_token`: Your Zscaler API Bearer Token.
* `ztgw_resource_id`: The ID for your ZTGW (e.g. `24110972`).
* `vpcs`: The name of your existing VPC and your routing destinations.

### 3. Deploy
```bash
terraform init
terraform apply
```

### 4. Verify Traffic Interception
From a VM or container running inside your onboarded VPC:
```bash
# Outbound traffic will now resolve through Zscaler's public egress IP:
curl -v https://ipinfo.io
```

---

## Clean Teardown
```bash
terraform destroy
```
`terraform destroy` cleanly detaches the consumer firewall policies and endpoint groups first, then triggers the Zscaler API deletion workflow to deprovision the cloud gateway.
