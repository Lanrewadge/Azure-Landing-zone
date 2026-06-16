variable "tenant_id" {
  type        = string
  description = "Azure AD tenant ID — used for management group root scope role assignment"
}

variable "subscription_id_management" {
  type        = string
  description = "Management subscription ID — where the state storage account is created"
}

variable "location" {
  type        = string
  default     = "uksouth"
  description = "Azure region for the state storage account"
}

variable "resource_group_name" {
  type        = string
  default     = "rg-terraform-state-prod-001"
  description = "Resource group name for the Terraform state storage account"
}

variable "storage_account_name" {
  type        = string
  description = "Storage account name for Terraform state. Must be globally unique, 3-24 chars, lowercase alphanumeric only."

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "service_principal_name" {
  type        = string
  default     = "sp-terraform-alz"
  description = "Display name for the Terraform service principal in Entra ID"
}

variable "tags" {
  type        = map(string)
  default = {
    ManagedBy = "Terraform-Bootstrap"
    Purpose   = "Terraform state storage"
  }
  description = "Tags applied to bootstrap resources"
}
