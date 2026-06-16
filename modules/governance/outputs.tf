output "governance_initiative_id" {
  value       = azurerm_policy_set_definition.governance_baseline.id
  description = "Resource ID of the Governance Baseline policy initiative"
}

output "require_tags_policy_id" {
  value = azurerm_policy_definition.require_tags.id
}

output "allowed_regions_policy_id" {
  value = azurerm_policy_definition.allowed_regions.id
}

output "allowed_vm_skus_policy_id" {
  value = azurerm_policy_definition.allowed_vm_skus.id
}

output "landing_zone_reader_role_id" {
  value       = azurerm_role_definition.landing_zone_reader.role_definition_resource_id
  description = "Resource ID of the Landing Zone Reader custom role — use in role assignments"
}

output "vending_operator_role_id" {
  value       = azurerm_role_definition.vending_operator.role_definition_resource_id
  description = "Resource ID of the Subscription Vending Operator custom role"
}
