# GCP ZTGW Gateway-Only Example

This example is designed for **InfoSec and Central Platform teams** who need to provision a managed Zscaler Zero Trust Gateway in Google Cloud via Zscaler OneAPI without managing individual customer application VPCs.

## What this module does:
1. Provisions the Zscaler Cloud Connector cluster and Intercept Deployment Group (IDG) inside Zscaler's Dataplane project in the specified region.
2. Whitelists customer GCP Project IDs on the IDG.
3. Outputs the `intercept_deployment_group` URI (e.g. `projects/.../locations/global/interceptDeploymentGroups/...`).

## Usage
```bash
cp terraform.tfvars.example terraform.tfvars
# Fill in credentials and project IDs
terraform init
terraform apply
```

Hand off the output `intercept_deployment_group` to your application/cloud teams to connect their VPCs via `examples/gcp/consumer-brownfield`.
