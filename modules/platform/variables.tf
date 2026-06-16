variable "tenant_id" {
  type        = string
  description = "Azure AD tenant ID — used as root_parent_id for the management group hierarchy"
}

variable "root_id" {
  type        = string
  default     = "alz"
  description = "Root management group ID prefix (e.g. 'alz')"
}

variable "root_name" {
  type        = string
  default     = "Enterprise-Scale"
  description = "Display name for the root management group"
}

variable "primary_location" {
  type        = string
  description = "Primary Azure region"
}

variable "subscription_id_management" {
  type        = string
  description = "Management subscription ID"
}

variable "subscription_id_connectivity" {
  type        = string
  description = "Connectivity subscription ID"
}

variable "subscription_id_identity" {
  type        = string
  description = "Identity subscription ID"
}

variable "subscription_id_security" {
  type        = string
  default     = ""
  description = "Security subscription ID — assigned to the Security management group under Platform. Leave empty to create the MG without a subscription."
}

variable "email_security_contact" {
  type        = string
  description = "Security contact email address for Defender for Cloud alerts"
}

variable "log_retention_in_days" {
  type        = number
  default     = 90
  description = "Log Analytics workspace retention period in days"
}

variable "enable_ddos_protection" {
  type        = bool
  default     = true
  description = "Deploy Azure DDoS Protection Standard plan on the hub"
}

variable "hub_address_space" {
  type        = list(string)
  default     = ["10.0.0.0/16"]
  description = "Address space for the hub VNet"
}

variable "firewall_subnet_prefix" {
  type        = string
  default     = "10.0.0.0/26"
  description = "CIDR prefix for the AzureFirewallSubnet"
}

variable "gateway_subnet_prefix" {
  type        = string
  default     = "10.0.1.0/27"
  description = "CIDR prefix for the GatewaySubnet"
}

variable "spoke_vnet_resource_ids" {
  type        = list(string)
  default     = []
  description = "Resource IDs of spoke VNets to peer to the hub"
}

# ─── DNS Private Resolver ───

variable "hub_vnet_resource_id" {
  type        = string
  default     = ""
  description = "Resource ID of the hub VNet — required when deploying DNS Private Resolver"
}

variable "hub_vnet_name" {
  type        = string
  default     = ""
  description = "Name of the hub VNet — required to create DNS resolver subnets within it"
}

variable "hub_vnet_resource_group_name" {
  type        = string
  default     = ""
  description = "Resource group name of the hub VNet — required to create DNS resolver subnets"
}

variable "dns_resolver_inbound_subnet_prefix" {
  type        = string
  default     = "10.0.2.0/28"
  description = "CIDR prefix for the DNS Private Resolver inbound endpoint subnet (min /28)"
}

variable "dns_resolver_outbound_subnet_prefix" {
  type        = string
  default     = "10.0.2.16/28"
  description = "CIDR prefix for the DNS Private Resolver outbound endpoint subnet (min /28)"
}

variable "dns_forwarding_rules" {
  type = map(object({
    domain_name = string
    target_dns_servers = list(object({
      ip_address = string
      port       = number
    }))
  }))
  default     = {}
  description = "DNS forwarding rules for on-premises or custom domains. Key = rule name, value = domain + target DNS servers."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all resources"
}
