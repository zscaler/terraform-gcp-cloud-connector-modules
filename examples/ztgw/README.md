# Zscaler Zero Trust Gateway (ZTGW) Deployments (GCP)

This directory contains automated deployers, examples, and architectures for deploying **Zscaler Managed Zero Trust Gateway (ZTGW)** in Google Cloud Platform (GCP) using Google Cloud Network Security Integration (NSI) and the official `zscaler/ztc` Terraform provider.

---

## 🚀 Three Ways to Deploy

You can deploy ZTGW using any of the following three workflows, depending on your team's tooling and preferences:

| Method | Best For | Required Tools | Command |
| :--- | :--- | :--- | :--- |
| **1. Direct Terraform CLI** | **Standard Infrastructure-as-Code, CI/CD & GitOps** | Pure Terraform (`>= 1.8.0`) | `terraform init`<br>`terraform apply` |
| **2. Interactive CLI (`./ztgw`)** | **Guided Local Experience (Automatic Resource Discovery)** | Python 3 + Terraform | `./ztgw configure`<br>`./ztgw apply` |
| **3. Pure-Bash CLI (`./zsec`)** | **Zero-Dependency Environments** | Bash 3.2+ + Terraform | `./zsec configure`<br>`./zsec up` |

---

### Method 1: Direct Native Terraform CLI (Standard / Production)
Best for CI/CD pipelines (GitLab CI, GitHub Actions, Jenkins), Terraform Cloud, or engineers who prefer running standard Terraform commands directly:

```bash
# 1. Navigate to your desired scenario folder:
cd end-to-end/             # Full deployment (Gateway + Customer VPC)
# or cd gateway-only/       # Gateway only (Outputs Intercept Deployment Group URI)
# or cd consumer-brownfield/ # Customer VPC only (Zero Zscaler API keys)
# or cd poc-sandbox/        # Self-contained testing lab with VPC and VM

# 2. Create your variable definitions:
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your Project ID, VPC network, and Zscaler credentials

# 3. Initialize and Apply:
terraform init
terraform plan
terraform apply
```

> **Tip (Zero Secret Prompts):** You can export your Zscaler OneAPI credentials in your shell or CI/CD environment variables to authenticate automatically without writing secrets to disk:
> ```bash
> export ZSCALER_CLIENT_ID="your-client-id"
> export ZSCALER_CLIENT_SECRET="your-client-secret"
> export ZSCALER_VANITY_DOMAIN="your-tenant-vanity"
> export ZSCALER_CLOUD="beta"  # or zscaler, zscalerone, zscalertwo, zscalerthree
> ```

---

## 🤖 CI/CD & Ephemeral Infrastructure Authentication

In automated CI/CD pipelines (GitHub Actions, GitLab CI, Jenkins) or ephemeral cloud runners (GCE self-hosted runners, GKE pods), customers do **not** configure static service account keys or user profiles.

Our Terraform modules natively support **100% keyless, profile-free authentication**:

### 1. How Cloud Authentication Works in CI/CD (GCP)
Terraform's official `hashicorp/google` provider automatically uses Google Cloud Application Default Credentials (ADC):
* **GitHub Actions / GitLab CI (Workload Identity Federation):** Uses Google's keyless OIDC federation (`google-github-actions/auth`). It exchanges the runner's GitHub/GitLab token for an ephemeral GCP access token.
* **GCE Self-Hosted Runners:** Attach a **Google Service Account** with Network Admin permissions to the runner VM. The Google provider automatically reads tokens from the GCE instance metadata service.
* **GKE Pods:** Use **GKE Workload Identity** bound to a Kubernetes ServiceAccount.

### 2. How Zscaler OneAPI Authentication Works in CI/CD
The `zscaler/ztc` Terraform provider natively reads environment variables directly from process memory. You do not need to write credentials into `terraform.tfvars`:
* Set `ZSCALER_CLIENT_ID` (as a masked CI/CD secret variable).
* Set `ZSCALER_CLIENT_SECRET` (as a masked CI/CD secret variable).
* Set `ZSCALER_VANITY_DOMAIN` and `ZSCALER_CLOUD`.

### 3. Example CI/CD Pipeline (GitHub Actions with Workload Identity)

```yaml
name: Deploy ZTGW to GCP
on: [workflow_dispatch]

permissions:
  id-token: write   # Required for GCP Workload Identity Federation
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: "1.9.5"

      # 1. Keyless GCP Authentication via Workload Identity Federation (No JSON keys)
      - name: Authenticate to Google Cloud
        uses: google-github-actions/auth@v2
        with:
          workload_identity_provider: 'projects/123456789/locations/global/workloadIdentityPools/my-pool/providers/github-provider'
          service_account: 'ztgw-runner@my-customer-project.iam.gserviceaccount.com'

      # 2. Deploy with Zscaler credentials passed in memory
      - name: Terraform Apply
        working-directory: examples/ztgw/end-to-end
        env:
          ZSCALER_CLIENT_ID: ${{ secrets.ZSCALER_CLIENT_ID }}
          ZSCALER_CLIENT_SECRET: ${{ secrets.ZSCALER_CLIENT_SECRET }}
          ZSCALER_VANITY_DOMAIN: "acme"
          ZSCALER_CLOUD: "zscaler"
        run: |
          terraform init
          terraform apply -auto-approve -var="customer_project_id=my-customer-project"
```

---

### Method 2: Guided Interactive CLI (`./ztgw`)
Best for local testing and interactive resource discovery (automatically discovers GCP projects, VPCs, and regions):
```bash
./ztgw configure   # Interactive wizard creates terraform.tfvars
./ztgw plan        # Dry-run plan & validation
./ztgw apply       # Provisions ZTGW, waits for HEALTHY, and connects GCP NSI
./ztgw output      # Displays connection handles (IDG URI, Gateway ID)
./ztgw destroy     # Clean teardown (original default routes remain untouched)
```

---

### Method 3: Pure-Bash CLI (`./zsec`)
Best for bastion hosts, environments without Python, or where a zero-dependency shell script is required:
```bash
./zsec configure   # Interactive bash wizard
./zsec plan        # Runs terraform plan
./zsec up          # Applies configuration
./zsec destroy     # Teardown
```

---

## 🔐 Required IAM Permissions & Roles

To automate the deployment of ZTGW and GCP Network Security Integration (NSI) resources, the executing Google Cloud Service Account and Zscaler OneAPI credentials require the following permissions:

### 1. Google Cloud Service Account IAM Roles
The Google Service Account (or user principal) executing Terraform requires the following IAM roles on the customer project:

| Role | Role ID | Purpose |
| :--- | :--- | :--- |
| **Network Security Admin** | `roles/networksecurity.admin` | Creates Intercept Endpoint Groups (IEG), Security Profiles, and Security Profile Groups |
| **Compute Network Admin** | `roles/compute.networkAdmin` | Associates IEGs with VPC networks and manages Network Firewall Policies & Intercept Rules |

#### Granting Roles via `gcloud` CLI:
```bash
# Set your customer project ID and Service Account email:
export PROJECT_ID="your-customer-gcp-project"
export SA_EMAIL="ztgw-deployer@${PROJECT_ID}.iam.gserviceaccount.com"

# Grant Network Security Admin:
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/networksecurity.admin"

# Grant Compute Network Admin:
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/compute.networkAdmin"
```

### 2. Zscaler OneAPI Administrator Credentials & Vanity Domain
To provision Zero Trust Gateways via Terraform, you need your organization's **Vanity Domain**, a **Client ID**, and a **Client Secret**.

#### Step 1: Finding Your `vanity_domain` and `cloud`
1. Log into your Zscaler / Zidentity Admin Portal.
2. In the top-right navigation bar, click on your **User Profile Avatar** (Account menu).
3. The dropdown profile panel displays your account and cloud details:
   * **Login ID:** Displays `user@<vanity_domain>.zslogin.net` (e.g., `admin@ztgw-prod.zslogin.net` → your `vanity_domain` is `ztgw-prod`).
   * **Internet & SaaS Cloud:** Displays `<cloud>.net` (e.g., `zscalerthree.net` → your `cloud` is `zscalerthree`; `zsloginbeta.net` → your `cloud` is `beta`).
   * Alternatively, look at your browser address bar: if your portal URL is `https://acme.zslogin.net`, your vanity domain is `acme`.

#### Step 2: Generating `client_id` and `client_secret`
1. In the left navigation menu, go to **Admin** → **API** → **API Clients**.
2. Click **Add API Client** in the top right.
3. In the **Client** tab:
   * **Name:** Enter a descriptive name (e.g., `ztgw-terraform-deployer`).
   * **Description:** (Optional) e.g., `API credentials for ZTGW Terraform automation`.
   * **Client ID:** Leave empty to let the system generate one automatically.
   * **Status:** Toggle the switch to **Enabled** (checked).
   * **Grant Types:** Select **Client Credentials**.
   * **Client Authentication:** Select **Secret**.
   * Under **Secret**, click **+ Add** (or the secret generation field), select an expiration period (e.g. 30 Days, 1 Year), and **click the copy icon** to copy and securely store your **Client Secret** immediately.
4. In the **Resources** tab:
   * Under **Scopes**, expand the **`CLOUD_CONNECTOR`** section (e.g., `CLOUD_CONNECTOR - <Account> - <Cloud>`).
   * Select **Role:Super Admin** (or an existing Administrator role with ZTGW write permissions).
5. Click **Save**.
6. On the API Clients list, locate your new client and copy the generated **Client ID**.

#### Step 3: Recommended Credential Handling
For security, export these values in your shell environment rather than storing plaintext secrets on disk in `terraform.tfvars`:
```bash
export ZSCALER_CLIENT_ID="your-client-id"
export ZSCALER_CLIENT_SECRET="your-client-secret"
export ZSCALER_VANITY_DOMAIN="your-tenant-vanity"
export ZSCALER_CLOUD="zscalerthree"  # or zscaler, beta, zscalerone, zscalertwo
```
The Terraform provider automatically reads these environment variables from process memory.

---

## 📂 Deployment Scenarios & Examples

| Directory | Scenario | Best For | Documentation |
| :--- | :--- | :--- | :--- |
| **[`end-to-end/`](./end-to-end/)** | **Full Deployment (Recommended)** | Provisions managed ZTGW in Zscaler and wires GCP NSI plumbing on your VPC in a single step. | [Read Guide](./end-to-end/README.md) |
| **[`gateway-only/`](./gateway-only/)** | **ZTGW Only (Central)** | InfoSec teams provisioning central gateways across GCP regional zones without managing customer VPCs. Outputs `intercept_deployment_group` URI. | [Read Guide](./gateway-only/README.md) |
| **[`consumer-brownfield/`](./consumer-brownfield/)** | **Consumer Only** | Application/Cloud teams connecting existing VPCs using an existing IDG URI. **Requires ZERO Zscaler API credentials**. | [Read Guide](./consumer-brownfield/README.md) |
| **[`poc-sandbox/`](./poc-sandbox/)** | **POC Sandbox Lab** | Self-contained sandbox lab with test VPC, Cloud NAT, Bastion, and Test VM for functional validation. | [Read Guide](./poc-sandbox/README.md) |

---

## 🧪 When and Why to Use the POC Sandbox Lab

The **[`poc-sandbox/`](./poc-sandbox/)** is specifically designed for proof-of-concept (POV) evaluations, architectural validation, and automated testing in Google Cloud. Here is why you should use it instead of brownfield deployments:

* **Zero Pre-Existing Infrastructure Needed:** Builds its own dedicated VPC network, regional subnet, Cloud Router, and Cloud NAT from scratch in 2 minutes.
* **100% Collision-Proof (Prevents Firewall Policy Association Errors):** Google Cloud enforces that each VPC network can have only **one** global Network Firewall Policy. By creating a dedicated sandbox VPC, `poc-sandbox` will **never collide with existing firewall policy associations** on your customer networks.
* **Zero SSH Keys or Public IP Exposure:** Connects securely to the private test VM via **Google Cloud Identity-Aware Proxy (IAP)**:
  ```bash
  gcloud compute ssh ztgw-sandbox-bastion --tunnel-through-iap --zone=us-central1-a
  ```
* **Instant End-to-End Traffic Verification:** Running `curl -v https://ipinfo.io` from the workload VM immediately returns Zscaler's public egress IP, conclusively proving that Google Cloud NSI intercepted and steered the traffic to Zscaler.
* **Clean 2-Minute Teardown:** Running `terraform destroy` wipes the entire test VPC, Cloud NAT, VMs, and NSI associations with zero lingering resources.

---

## 📦 Underlying Terraform Modules

These examples are powered by native Terraform modules:

1. **[`modules/terraform-ztgw-gateway-gcp`](../../modules/terraform-ztgw-gateway-gcp)**:
   * Interacts with Zscaler OneAPI via the official `ztc_zero_trust_gateway` provider resource.
   * Manages GCP regional zones, health polling, and project whitelisting on the Intercept Deployment Group (IDG).
   * [Module README & Schema](../../modules/terraform-ztgw-gateway-gcp/README.md)

2. **[`modules/terraform-ztgw-nsi-consumer-gcp`](../../modules/terraform-ztgw-nsi-consumer-gcp)**:
   * Wires Google Cloud Network Security Integration (NSI) on the customer VPC.
   * Creates Intercept Endpoint Groups (IEG), Security Profiles, and Network Firewall Policy intercept rules.
   * Built with 100% native Terraform (zero route modification; original default routes remain untouched on destroy).
   * [Module Suite README & Schemas](../../modules/terraform-ztgw-nsi-consumer-gcp/README.md)
