variable "location" {
  type        = string
  description = "Azure region for connectivity resources"
}

variable "environment" {
  type        = string
  default     = "prod"
  description = "Environment label"
}

variable "connectivity_resource_group_name" {
  type        = string
  description = "Resource group in the connectivity subscription where resources are created"
}

# ── ExpressRoute ──────────────────────────────────────────────────────────────

variable "deploy_expressroute" {
  type        = bool
  default     = false
  description = "Deploy an ExpressRoute circuit and connect it to the ER Gateway"
}

variable "circuit_name" {
  type        = string
  default     = "primary"
  description = "Short name for the ExpressRoute circuit"
}

variable "er_service_provider" {
  type        = string
  default     = ""
  description = "ExpressRoute service provider name (e.g. Equinix, BT)"
}

variable "er_peering_location" {
  type        = string
  default     = ""
  description = "ExpressRoute peering location (e.g. London)"
}

variable "er_bandwidth_in_mbps" {
  type        = number
  default     = 1000
  description = "ExpressRoute circuit bandwidth in Mbps"
}

variable "er_sku_tier" {
  type        = string
  default     = "Standard"
  description = "ExpressRoute SKU tier: Local, Standard, or Premium"
}

variable "er_sku_family" {
  type        = string
  default     = "MeteredData"
  description = "ExpressRoute billing family: MeteredData or UnlimitedData"
}

variable "expressroute_gateway_id" {
  type        = string
  default     = ""
  description = "Resource ID of the ExpressRoute Gateway in the hub (from platform module outputs)"
}

# ── VPN Site-to-Site ──────────────────────────────────────────────────────────

variable "vpn_gateway_id" {
  type        = string
  default     = ""
  description = "Resource ID of the VPN Gateway in the hub (from platform module outputs)"
}

variable "vpn_sites" {
  type = map(object({
    gateway_ip     = string
    address_spaces = list(string)
    shared_key     = string
  }))
  default     = {}
  description = "Map of VPN site name → { gateway_ip, address_spaces, shared_key }. Each entry creates one S2S connection."
  sensitive   = true
}

# ── Azure Front Door ──────────────────────────────────────────────────────────

variable "deploy_front_door" {
  type        = bool
  default     = false
  description = "Deploy Azure Front Door with WAF"
}

variable "front_door_name" {
  type        = string
  default     = "global"
  description = "Short name for the Front Door profile"
}

variable "front_door_sku" {
  type        = string
  default     = "Standard_AzureFrontDoor"
  description = "Front Door SKU: Standard_AzureFrontDoor or Premium_AzureFrontDoor (Premium required for WAF managed rules)"
}

variable "front_door_endpoints" {
  type    = map(any)
  default = {}
  description = "Map of Front Door endpoint names to create"
}

variable "front_door_origin_groups" {
  type = map(object({
    health_probe_path = string
  }))
  default     = {}
  description = "Map of origin group name → health probe config"
}

variable "waf_mode" {
  type        = string
  default     = "Prevention"
  description = "WAF mode: Detection (log only) or Prevention (block)"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "waf_mode must be Detection or Prevention."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to all connectivity resources"
}
