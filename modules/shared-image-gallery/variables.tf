variable "gallery_name" {
  type        = string
  description = "Short name used in the gallery resource name and image publisher label (no hyphens, max 16 chars)"

  validation {
    condition     = can(regex("^[a-zA-Z0-9]+$", var.gallery_name))
    error_message = "gallery_name must be alphanumeric only (no hyphens/spaces) — it is embedded in the gallery resource name."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the gallery"
}

variable "environment" {
  type        = string
  default     = "prod"
  description = "Environment label"
}

variable "platform_team_object_ids" {
  type        = list(string)
  default     = []
  description = "AAD object IDs of the platform team that publish images — granted Contributor on gallery"
}

variable "reader_subscription_ids" {
  type        = list(string)
  default     = []
  description = "Subscription IDs that should be able to pull (read) images from this gallery"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all resources"
}
