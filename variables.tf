variable "tenant_id" {
  type        = string
  description = "Azure AD Tenant ID."
}

variable "root_id" {
  type        = string
  description = "Root Management Group ID (must match existing ALZ root MG)."
  default     = "alz"
}

variable "root_name" {
  type        = string
  description = "Display name for the root Management Group."
  default     = "Enterprise-Scale"
}

variable "primary_location" {
  type        = string
  description = "Primary Azure region."
  default     = "uksouth"
}

variable "secondary_location" {
  type        = string
  description = "Secondary Azure region."
  default     = "ukwest"
}

variable "subscription_id_management" {
  type        = string
  description = "Subscription ID for the Management platform landing zone."
}

variable "subscription_id_connectivity" {
  type        = string
  description = "Subscription ID for the Connectivity platform landing zone."
}

variable "subscription_id_identity" {
  type        = string
  description = "Subscription ID for the Identity platform landing zone."
}

variable "subscription_id_security" {
  type        = string
  default     = ""
  description = "Subscription ID for the Security platform landing zone. Leave empty to deploy security resources into the Management subscription."
}

variable "email_security_contact" {
  type        = string
  description = "Email address for Microsoft Defender for Cloud security alerts."
}

variable "log_retention_in_days" {
  type        = number
  description = "Log Analytics workspace retention in days."
  default     = 90
}

variable "enable_ddos_protection" {
  type        = bool
  description = "Deploy Azure DDoS Network Protection plan."
  default     = true
}

variable "hub_network_address_space" {
  type        = list(string)
  description = "Address space for the primary hub VNet in the Connectivity subscription."
  default     = ["10.0.0.0/16"]
}

variable "hub_network_address_space_secondary" {
  type        = list(string)
  description = "Address space for the secondary hub VNet (UK West)."
  default     = ["10.1.0.0/16"]
}

variable "firewall_subnet_address_prefix" {
  type        = string
  description = "Address prefix for the AzureFirewallSubnet in the primary hub."
  default     = "10.0.0.0/26"
}

variable "firewall_subnet_address_prefix_secondary" {
  type        = string
  description = "Address prefix for the AzureFirewallSubnet in the secondary hub."
  default     = "10.1.0.0/26"
}

variable "gateway_subnet_address_prefix" {
  type        = string
  description = "Address prefix for GatewaySubnet in the primary hub."
  default     = "10.0.1.0/27"
}

variable "gateway_subnet_address_prefix_secondary" {
  type        = string
  description = "Address prefix for GatewaySubnet in the secondary hub."
  default     = "10.1.1.0/27"
}

variable "bastion_subnet_address_prefix" {
  type        = string
  description = "Address prefix for AzureBastionSubnet."
  default     = "10.0.2.0/27"
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to all resources."
  default = {
    Environment = "Platform"
    ManagedBy   = "Terraform"
  }
}
