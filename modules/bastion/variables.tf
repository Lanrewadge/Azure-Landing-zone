variable "location" {
  type        = string
  description = "Azure region — must match the hub VNet region"
}

variable "environment" {
  type        = string
  default     = "prod"
  description = "Environment label"
}

variable "hub_vnet_name" {
  type        = string
  description = "Name of the hub VNet where AzureBastionSubnet will be created"
}

variable "hub_vnet_resource_group_name" {
  type        = string
  description = "Resource group of the hub VNet"
}

variable "bastion_subnet_prefix" {
  type        = string
  default     = "10.0.3.0/26"
  description = "CIDR prefix for AzureBastionSubnet — minimum /26 required by Azure"
}

variable "bastion_sku" {
  type        = string
  default     = "Standard"
  description = "Bastion SKU: Basic, Standard, or Premium. Standard adds file copy, tunneling, and IP connect."

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.bastion_sku)
    error_message = "bastion_sku must be Basic, Standard, or Premium."
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Resource ID of the platform Log Analytics workspace for Bastion audit logs"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all resources"
}
