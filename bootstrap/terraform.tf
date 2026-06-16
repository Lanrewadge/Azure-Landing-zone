terraform {
  required_version = ">= 1.9.0"

  # Bootstrap uses LOCAL state intentionally — it creates the remote state backend.
  # Do NOT add a remote backend here.

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.114"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.53"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id_management
  tenant_id       = var.tenant_id
  features {}
}

provider "azuread" {
  tenant_id = var.tenant_id
}
