variable "platform_name" {
  type = string
}

variable "platform_type" {
  type        = string
  description = "Type of tech platform: aks, avd, avs, ase"
  default     = "aks"
}

variable "connectivity_type" {
  type        = string
  description = "corp or online"
  default     = "corp"
}

variable "environment" {
  type = string
}

variable "location" {
  type = string
}

variable "subscription_id" {
  type = string
}

variable "vnet_address_space" {
  type = list(string)
}

variable "dns_servers" {
  type    = list(string)
  default = []
}

variable "hub_vnet_resource_id" {
  type    = string
  default = ""
}

variable "firewall_private_ip" {
  type    = string
  default = ""
}

variable "use_hub_gateway" {
  type    = bool
  default = false
}

variable "subnets" {
  type = list(object({
    name             = string
    address_prefixes = list(string)
    skip_nsg         = optional(bool, false)
    delegation = optional(object({
      name         = string
      service_name = string
      actions      = list(string)
    }))
  }))
}

variable "aks_system_node_count" {
  type    = number
  default = 3
}

variable "aks_system_vm_size" {
  type    = string
  default = "Standard_D4s_v5"
}

variable "platform_team_object_ids" {
  type    = list(string)
  default = []
}

variable "app_team_object_ids" {
  type    = list(string)
  default = []
}

variable "budget_amount" {
  type    = number
  default = 5000
}

variable "budget_contact_email" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
