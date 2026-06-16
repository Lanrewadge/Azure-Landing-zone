output "security_log_analytics_workspace_id" {
  value       = azurerm_log_analytics_workspace.security.id
  description = "Resource ID of the dedicated security Log Analytics workspace (used for Sentinel)"
}

output "security_log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.security.name
}

output "security_action_group_id" {
  value       = azurerm_monitor_action_group.security.id
  description = "Resource ID of the security Action Group — pass to landing zone modules for alert wiring"
}

output "maintenance_configuration_critical_id" {
  value       = azurerm_maintenance_configuration.critical_security.id
  description = "Azure Update Manager config for Critical/Security patches (weekly)"
}

output "maintenance_configuration_all_id" {
  value       = azurerm_maintenance_configuration.all_patches.id
  description = "Azure Update Manager config for all patch classifications (monthly)"
}

output "resource_group_name" {
  value = azurerm_resource_group.security.name
}
