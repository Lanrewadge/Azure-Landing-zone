variable "subscription_id" {
  type        = string
  description = "ID of the subscription to onboard"
}

variable "subscription_alias" {
  type        = string
  description = "Alias for the subscription resource (unique within the tenant)"
}

variable "subscription_display_name" {
  type        = string
  description = "Display name shown in the Azure portal"
}

variable "management_group_id" {
  type        = string
  description = "Full resource ID of the target management group (e.g. /providers/Microsoft.Management/managementGroups/alz-corp)"
}

variable "landing_zone_type" {
  type        = string
  description = "Type of landing zone: corp, online, sandbox, tech-platform, shared-portfolio"

  validation {
    condition     = contains(["corp", "online", "sandbox", "tech-platform", "shared-portfolio"], var.landing_zone_type)
    error_message = "landing_zone_type must be one of: corp, online, sandbox, tech-platform, shared-portfolio."
  }
}

variable "workload_name" {
  type        = string
  description = "Short workload name used in resource names and tags"
}

variable "location" {
  type        = string
  description = "Primary Azure region for baseline resources"
}

variable "business_unit" {
  type        = string
  description = "Business unit that owns this subscription"
}

variable "cost_centre" {
  type        = string
  description = "Cost centre code for billing and chargeback"
}

variable "owner_email" {
  type        = string
  description = "Email of the subscription owner — receives budget alerts"
}

variable "owner_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the workload team. Gets Owner (or Contributor for sandbox)."
}

variable "monthly_budget" {
  type        = number
  default     = 1000
  description = "Monthly budget threshold for the subscription"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags merged with the baseline subscription tags"
}
