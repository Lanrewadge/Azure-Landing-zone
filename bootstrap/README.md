# Bootstrap

Run this **once before anything else**. It creates the Azure infrastructure that Terraform itself needs to operate — the remote state storage account and the service principal that your pipelines authenticate as.

## What it creates

- **Resource group** for Terraform state (`rg-terraform-state-prod-001`)
- **Storage Account** (GRS, versioning enabled, soft-delete 30 days, no public access) with a `tfstate` container
- **CanNotDelete lock** on the storage account — prevents accidental wipeout
- **Entra ID App Registration + Service Principal** (`sp-terraform-alz`)
- **Role assignments** on the SP:
  - `Owner` at the Tenant Root Management Group (required for MG and policy operations)
  - `Storage Blob Data Contributor` on the state storage account

## How to run

```bash
cd bootstrap

# Authenticate with an account that has Owner at tenant root
az login
az account set --subscription "<management-subscription-id>"

# Copy and fill in the example vars
cp terraform.tfvars.example terraform.tfvars

terraform init      # uses local state — intentional
terraform apply
```

After apply, copy the outputs into:

1. The `backend "azurerm"` block in `../terraform.tf`
2. Your GitHub Actions secrets (see table below)

## GitHub Actions secrets to set

| Secret name | Terraform output |
|-------------|-----------------|
| `ARM_CLIENT_ID` | `service_principal_client_id` |
| `ARM_CLIENT_SECRET` | `service_principal_client_secret` |
| `ARM_TENANT_ID` | `service_principal_tenant_id` |
| `ARM_SUBSCRIPTION_ID` | management subscription ID |
| `BACKEND_STORAGE_ACCOUNT` | `backend_storage_account_name` |
| `BACKEND_RESOURCE_GROUP` | `backend_resource_group_name` |

## Important notes

- Bootstrap state is stored **locally** (`terraform.tfstate` in this folder). Back it up or import the resources if you ever need to re-run it.
- The service principal secret expires after 10 years. Set a calendar reminder to rotate it.
- Only run bootstrap once. Running it again will attempt to recreate the SP and may conflict.
