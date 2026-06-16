terraform {
  required_version = ">= 1.3.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.107"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.46"
    }
  }

  backend "azurerm" {
    resource_group_name  = "<tfstate-resource-group>"
    storage_account_name = "<tfstate-storage-account>"
    container_name       = "tfstate"
    key                  = "alz.tfstate"
    subscription_id      = "<management-subscription-id>"
  }
}

# Default provider — runs against the Management subscription
provider "azurerm" {
  subscription_id = var.subscription_id_management
  tenant_id       = var.tenant_id
  features {}
}

# Connectivity subscription provider
provider "azurerm" {
  alias           = "connectivity"
  subscription_id = var.subscription_id_connectivity
  tenant_id       = var.tenant_id
  features {}
}

# Identity subscription provider
provider "azurerm" {
  alias           = "identity"
  subscription_id = var.subscription_id_identity
  tenant_id       = var.tenant_id
  features {}
}

# Management subscription provider
provider "azurerm" {
  alias           = "management"
  subscription_id = var.subscription_id_management
  tenant_id       = var.tenant_id
  features {}
}

data "azurerm_client_config" "current" {}
