output "management_group_ids" {
  description = "Map of management group display names to resource IDs."
  value       = module.enterprise_scale.azurerm_management_group
}

output "policy_assignment_ids" {
  description = "Map of policy assignment names to resource IDs."
  value       = module.enterprise_scale.azurerm_policy_assignment
}

output "connectivity_resources" {
  description = "Connectivity resources deployed by the module."
  value       = module.enterprise_scale.azurerm_virtual_network
}

output "management_resources" {
  description = "Management resources deployed by the module."
  value = {
    log_analytics_workspace = module.enterprise_scale.azurerm_log_analytics_workspace
    automation_account      = module.enterprise_scale.azurerm_automation_account
  }
}
