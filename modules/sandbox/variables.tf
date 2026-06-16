variable "sandbox_name" {
  type        = string
  description = "Short name for the sandbox (team name, project name, etc.)"
}

variable "location" {
  type = string
}

variable "subscription_id" {
  type = string
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["192.168.0.0/24"]
}

variable "subnet_address_prefixes" {
  type    = list(string)
  default = ["192.168.0.0/26"]
}

variable "owner_object_ids" {
  type        = list(string)
  description = "AAD object IDs of the sandbox owner(s). Get Contributor, not Owner."
}

variable "owner_email" {
  type        = string
  description = "Email for budget alerts."
}

variable "budget_limit" {
  type        = number
  default     = 500
  description = "Monthly spend limit in USD before alerts fire."
}

variable "expiry_date" {
  type        = string
  description = "Date the sandbox expires in YYYY-MM-DD format. e.g. 2025-12-31"
}

variable "tags" {
  type    = map(string)
  default = {}
}
