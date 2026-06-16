variable "workload_name" {
  type        = string
  description = "Short name for the workload (used in resource naming)"
}

variable "environment" {
  type        = string
  description = "Environment label (prod, nonprod, dev, etc.)"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "subscription_id" {
  type        = string
  description = "Target subscription ID"
}

variable "tenant_id" {
  type        = string
  description = "Azure AD tenant ID (required for Key Vault)"
}

variable "vnet_address_space" {
  type        = list(string)
  description = "Address space for the spoke VNet"
}

variable "dns_servers" {
  type        = list(string)
  default     = []
  description = "Custom DNS servers (e.g. DC IPs from identity module outputs). Leave empty for Azure DNS."
}

variable "subnets" {
  type = list(object({
    name             = string
    address_prefixes = list(string)
  }))
  description = "List of subnets to create in the spoke VNet"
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

variable "asg_names" {
  type        = list(string)
  default     = []
  description = "Names of Application Security Groups to create (e.g. [\"web\", \"app\", \"db\"])"
}

variable "key_vault_allowed_subnet_names" {
  type        = list(string)
  default     = []
  description = "Names of subnets (from var.subnets) allowed to reach the Key Vault via service endpoint"
}

variable "key_vault_allowed_ip_rules" {
  type        = list(string)
  default     = []
  description = "IP CIDR ranges allowed to reach the Key Vault in addition to VNet subnets"
}

variable "enable_container_registry" {
  type        = bool
  default     = false
  description = "Deploy an Azure Container Registry in the shared resource group"
}

variable "container_registry_sku" {
  type        = string
  default     = "Premium"
  description = "ACR SKU — Premium required for private endpoints and network rules"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.container_registry_sku)
    error_message = "container_registry_sku must be Basic, Standard, or Premium."
  }
}

variable "enable_container_insights" {
  type        = bool
  default     = false
  description = "Deploy Container Insights Log Analytics solution in this subscription"
}

variable "log_analytics_workspace_id" {
  type        = string
  default     = ""
  description = "Resource ID of the platform Log Analytics workspace (used for Container Insights)"
}

variable "log_analytics_workspace_name" {
  type        = string
  default     = ""
  description = "Name of the platform Log Analytics workspace (used for Container Insights)"
}

variable "alert_emails" {
  type        = list(string)
  default     = []
  description = "Email addresses for Action Group alerts and budget notifications"
}

variable "owner_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the workload team — granted Owner on workload RG, Network Contributor on network RG"
}

variable "budget_amount" {
  type        = number
  default     = 1000
  description = "Monthly budget threshold amount"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all resources"
}
