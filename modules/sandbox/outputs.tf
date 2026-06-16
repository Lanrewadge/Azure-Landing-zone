output "resource_group_id" {
  value = azurerm_resource_group.sandbox.id
}

output "vnet_id" {
  value = azurerm_virtual_network.sandbox.id
}

output "subnet_id" {
  value = azurerm_subnet.sandbox.id
}

output "managed_identity_id" {
  value       = azurerm_user_assigned_identity.sandbox.id
  description = "Resource ID of the sandbox User Assigned Managed Identity"
}

output "managed_identity_principal_id" {
  value = azurerm_user_assigned_identity.sandbox.principal_id
}

output "managed_identity_client_id" {
  value = azurerm_user_assigned_identity.sandbox.client_id
}

output "action_group_id" {
  value = azurerm_monitor_action_group.sandbox.id
}

output "network_watcher_id" {
  value = azurerm_network_watcher.sandbox.id
}
