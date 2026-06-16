terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.114"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.53"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "azurerm" {
    resource_group_name  = "<tfstate-resource-group>"
    storage_account_name = "<tfstate-storage-account>"
    container_name       = "tfstate"
    key                  = "platform/alz.tfstate"
    subscription_id      = "<management-subscription-id>"
  }
}

# ── Default provider — Management subscription ──────────────────────────────
provider "azurerm" {
  subscription_id = var.subscription_id_management
  tenant_id       = var.tenant_id

  features {
    key_vault {
      purge_soft_delete_on_destroy               = false
      purge_soft_deleted_secrets_on_destroy      = false
      purge_soft_deleted_certificates_on_destroy = false
      recover_soft_deleted_key_vaults            = true
      recover_soft_deleted_secrets               = true
      recover_soft_deleted_certificates          = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
    log_analytics_workspace {
      permanently_delete_on_destroy = false
    }
    virtual_machine {
      delete_os_disk_on_deletion     = true
      skip_shutdown_and_force_delete = false
    }
  }
}

# ── Connectivity subscription ───────────────────────────────────────────────
provider "azurerm" {
  alias           = "connectivity"
  subscription_id = var.subscription_id_connectivity
  tenant_id       = var.tenant_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}

# ── Identity subscription ───────────────────────────────────────────────────
provider "azurerm" {
  alias           = "identity"
  subscription_id = var.subscription_id_identity
  tenant_id       = var.tenant_id

  features {
    key_vault {
      purge_soft_delete_on_destroy = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
    virtual_machine {
      delete_os_disk_on_deletion     = true
      skip_shutdown_and_force_delete = false
    }
  }
}

# ── Security subscription ───────────────────────────────────────────────────
provider "azurerm" {
  alias           = "security"
  subscription_id = var.subscription_id_security != "" ? var.subscription_id_security : var.subscription_id_management
  tenant_id       = var.tenant_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
    log_analytics_workspace {
      permanently_delete_on_destroy = false
    }
  }
}

# ── Management subscription alias (used by CAF module) ─────────────────────
provider "azurerm" {
  alias           = "management"
  subscription_id = var.subscription_id_management
  tenant_id       = var.tenant_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
    log_analytics_workspace {
      permanently_delete_on_destroy = false
    }
  }
}

# ── Entra ID (Azure Active Directory) ──────────────────────────────────────
provider "azuread" {
  tenant_id = var.tenant_id
}

# ── Current caller context ──────────────────────────────────────────────────
data "azurerm_client_config" "current" {}

data "azuread_client_config" "current" {}
