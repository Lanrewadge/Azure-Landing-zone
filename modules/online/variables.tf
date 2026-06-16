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
  description = "Address space for the isolated spoke VNet"
}

variable "subnets" {
  type = list(object({
    name             = string
    address_prefixes = list(string)
    delegation = optional(object({
      name         = string
      service_name = string
      actions      = list(string)
    }))
  }))
  description = "List of subnets to create in the spoke VNet"
}

variable "private_dns_zone_ids" {
  type        = list(string)
  default     = []
  description = "Resource IDs of platform Private DNS zones to link into this VNet"
}

variable "asg_names" {
  type        = list(string)
  default     = []
  description = "Names of Application Security Groups to create (e.g. [\"web\", \"app\", \"db\"])"
}

variable "key_vault_allowed_subnet_names" {
  type        = list(string)
  default     = []
  description = "Names of subnets (from var.subnets) allowed to reach the Key Vault"
}

variable "key_vault_allowed_ip_rules" {
  type        = list(string)
  default     = []
  description = "IP CIDR ranges allowed to reach the Key Vault in addition to VNet subnets"
}

variable "alert_emails" {
  type        = list(string)
  default     = []
  description = "Email addresses for Action Group alerts and budget notifications"
}

variable "owner_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the workload team — granted Owner on workload RG"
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
