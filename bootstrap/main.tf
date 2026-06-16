# Bootstrap Module
# Run this ONCE before anything else. Creates:
#   - Resource group + Storage Account for Terraform remote state
#   - Service Principal (or uses existing) with required permissions
#   - Outputs the backend config values to paste into terraform.tf
#
# Usage:
#   cd bootstrap
#   terraform init    (uses local state — this is intentional)
#   terraform apply

resource "azurerm_resource_group" "tfstate" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# ── Storage Account for Terraform state ──────────────────────────────────────

resource "azurerm_storage_account" "tfstate" {
  name                            = var.storage_account_name
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS"           # geo-redundant for state durability
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
  tags                            = var.tags

  blob_properties {
    versioning_enabled = true                        # keeps previous state versions

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.tfstate.name
  container_access_type = "private"
}

# ── Entra ID App Registration + Service Principal ─────────────────────────────

resource "azuread_application" "terraform" {
  display_name = var.service_principal_name
  owners       = [data.azuread_client_config.current.object_id]
}

resource "azuread_service_principal" "terraform" {
  client_id = azuread_application.terraform.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

resource "azuread_service_principal_password" "terraform" {
  service_principal_id = azuread_service_principal.terraform.id
  end_date_relative    = "87600h" # 10 years — rotate manually via key rotation policy
}

# ── Role assignments — SP needs these to deploy ALZ ──────────────────────────
# Owner at Management Group root is required for:
#   - Creating management groups
#   - Assigning policies at MG scope
#   - Creating role definitions

resource "azurerm_role_assignment" "terraform_owner_root" {
  scope                = "/providers/Microsoft.Management/managementGroups/${var.tenant_id}"
  role_definition_name = "Owner"
  principal_id         = azuread_service_principal.terraform.object_id
}

# Storage Blob Data Contributor on the state container
resource "azurerm_role_assignment" "terraform_state" {
  scope                = azurerm_storage_account.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.terraform.object_id
}

# ── Lock the state storage account ───────────────────────────────────────────

resource "azurerm_management_lock" "tfstate" {
  name       = "lock-tfstate-do-not-delete"
  scope      = azurerm_storage_account.tfstate.id
  lock_level = "CanNotDelete"
  notes      = "Terraform state storage — deleting this breaks all deployments"
}

data "azuread_client_config" "current" {}
