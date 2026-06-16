variable "subscription_id" {
  type        = string
  description = "Security subscription ID"
}

variable "location" {
  type        = string
  description = "Azure region for security resources"
}

variable "environment" {
  type        = string
  default     = "prod"
  description = "Environment label"
}

variable "log_retention_in_days" {
  type        = number
  default     = 90
  description = "Log Analytics workspace retention period in days"
}

variable "security_contact_email" {
  type        = string
  description = "Primary security contact email for Defender for Cloud"
}

variable "security_contact_phone" {
  type        = string
  default     = ""
  description = "Security contact phone number (optional)"
}

variable "security_alert_emails" {
  type        = list(string)
  description = "Email addresses for Action Group security alerts"
}

variable "security_team_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the security team — granted Security Reader + Sentinel Contributor"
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
