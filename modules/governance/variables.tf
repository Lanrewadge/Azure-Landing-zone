variable "root_management_group_id" {
  type        = string
  description = "Full resource ID of the root management group (e.g. /providers/Microsoft.Management/managementGroups/alz)"
}

variable "root_management_group_name" {
  type        = string
  description = "Name (short ID) of the root management group (e.g. alz) — used in role definition scopes"
}

variable "mandatory_tags" {
  type        = list(string)
  default     = ["Environment", "ManagedBy", "CostCentre", "Owner"]
  description = "Tag keys that must be present on all resource groups. Missing any will be denied."
}

variable "allowed_locations" {
  type        = list(string)
  default     = ["uksouth", "ukwest"]
  description = "List of Azure regions where resources are permitted to be deployed"
}

variable "allowed_vm_skus" {
  type = list(string)
  default = [
    "Standard_D2s_v5",
    "Standard_D4s_v5",
    "Standard_D8s_v5",
    "Standard_D16s_v5",
    "Standard_E2s_v5",
    "Standard_E4s_v5",
    "Standard_E8s_v5",
    "Standard_F4s_v2",
    "Standard_F8s_v2",
  ]
  description = "List of approved VM SKUs. Deployments using other SKUs will be denied."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to governance resources"
}
