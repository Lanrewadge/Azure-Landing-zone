variable "subscription_id" {
  type        = string
  description = "Identity subscription ID"
}

variable "tenant_id" {
  type        = string
  description = "Azure AD tenant ID (required for Key Vault)"
}

variable "location" {
  type        = string
  description = "Primary Azure region for identity resources"
}

variable "environment" {
  type        = string
  default     = "prod"
  description = "Environment label"
}

variable "vnet_address_space" {
  type        = list(string)
  default     = ["10.1.0.0/24"]
  description = "Address space for the identity VNet"
}

variable "dns_servers" {
  type        = list(string)
  default     = []
  description = "Custom DNS servers — leave empty to use Azure-provided DNS"
}

variable "dc_subnet_prefix" {
  type        = string
  default     = "10.1.0.0/27"
  description = "CIDR prefix for the Domain Controllers subnet"
}

variable "hub_vnet_resource_id" {
  type        = string
  description = "Resource ID of the hub VNet for peering"
}

variable "firewall_private_ip" {
  type        = string
  description = "Private IP of the Azure Firewall in the hub — used as UDR next hop"
}

variable "use_hub_gateway" {
  type        = bool
  default     = true
  description = "Use hub ExpressRoute/VPN gateway for on-premises connectivity"
}

variable "on_premises_address_space" {
  type        = string
  default     = "10.0.0.0/8"
  description = "On-premises CIDR range — allowed for AD replication traffic"
}

variable "key_vault_allowed_ip_rules" {
  type        = list(string)
  default     = []
  description = "IP ranges allowed to reach Key Vault (in addition to VNet)"
}

# ─── Domain Controllers (IaaS VMs) ───

variable "dc_count" {
  type        = number
  default     = 2
  description = "Number of Domain Controller VMs to deploy. Set to 0 to skip IaaS DCs."
}

variable "dc_vm_size" {
  type        = string
  default     = "Standard_D2s_v5"
  description = "VM size for Domain Controllers"
}

variable "dc_admin_password" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Local admin password for DC VMs. Required when dc_count > 0."
}

# ─── Entra Domain Services (PaaS alternative to IaaS DCs) ───

variable "deploy_adds" {
  type        = bool
  default     = false
  description = "Deploy Microsoft Entra Domain Services instead of IaaS DCs"
}

variable "adds_domain_name" {
  type        = string
  default     = "aadds.example.com"
  description = "Domain name for Entra Domain Services. Must be a verified domain in the tenant."
}

variable "adds_sku" {
  type        = string
  default     = "Standard"
  description = "Entra Domain Services SKU: Standard, Enterprise, or Premium"

  validation {
    condition     = contains(["Standard", "Enterprise", "Premium"], var.adds_sku)
    error_message = "adds_sku must be Standard, Enterprise, or Premium."
  }
}

# ─── Common ───

variable "alert_emails" {
  type        = list(string)
  description = "Email addresses for budget and backup alerts"
}

variable "identity_team_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the identity platform team — granted Contributor on identity RG"
}

variable "budget_amount" {
  type        = number
  default     = 1000
  description = "Monthly budget threshold"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all resources"
}
