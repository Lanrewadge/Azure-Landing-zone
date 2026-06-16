variable "portfolio_name" {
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
  type = string
}

variable "firewall_private_ip" {
  type = string
}

variable "use_hub_gateway" {
  type    = bool
  default = true
}

variable "subnets" {
  type = list(object({
    name             = string
    address_prefixes = list(string)
  }))
}

variable "applications" {
  type = list(object({
    name              = string
    owner_object_ids  = list(string)
  }))
  description = "List of applications in this portfolio, each with their own resource group and RBAC."
}

variable "budget_amount" {
  type    = number
  default = 2000
}

variable "budget_contact_email" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
