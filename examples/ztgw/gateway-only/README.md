# GCP ZTGW Gateway-Only Example

This example is designed for **InfoSec and Central Platform teams** who need to provision a managed Zscaler Zero Trust Gateway in Google Cloud via Zscaler OneAPI without managing individual customer application VPCs.

## What this module does:
1. Provisions the Zscaler Zero Trust Gateway cluster and Intercept Deployment Group (IDG) inside Zscaler's Dataplane project in the specified region.
2. Whitelists customer GCP Project IDs on the IDG.
3. Grants Google Cloud IAM permissions to specified Service Accounts or Groups (`iam_principals`) so customer projects can bind Intercept Endpoint Groups (IEG) to the gateway's IDG.
4. Outputs the `intercept_deployment_group` URI (e.g. `projects/.../locations/global/interceptDeploymentGroups/...`).

### Authorizing Deployment Identities (`iam_principals`)
When customer VPCs in another GCP organization or project attach an Intercept Endpoint Group (IEG) to this gateway's Intercept Deployment Group (IDG), Google Cloud requires explicit IAM authorization. Configure `iam_principals` with your deployment identities:

```hcl
iam_principals = [
  {
    type  = "SERVICE_ACCOUNT"
    value = "ztgw-deployer@my-customer-project.iam.gserviceaccount.com"
  },
  {
    type  = "GROUP"
    value = "network-admins@example.com"
  }
]
```

## Usage
```bash
cp terraform.tfvars.example terraform.tfvars
# Fill in credentials and project IDs
terraform init
terraform apply
```

Hand off the output `intercept_deployment_group` to your application/cloud teams to connect their VPCs via `examples/gcp/consumer-brownfield`.
