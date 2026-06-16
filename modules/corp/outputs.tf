output "vnet_id" {
  value       = azurerm_virtual_network.spoke.id
  description = "Resource ID of the corp spoke VNet"
}

output "vnet_name" {
  value = azurerm_virtual_network.spoke.name
}

output "subnet_ids" {
  value       = { for k, v in azurerm_subnet.spoke : k => v.id }
  description = "Map of subnet name → resource ID"
}

output "network_rg_name" {
  value = azurerm_resource_group.network.name
}

output "workload_rg_name" {
  value = azurerm_resource_group.workload.name
}

output "shared_rg_name" {
  value = azurerm_resource_group.shared.name
}

output "managed_identity_id" {
  value       = azurerm_user_assigned_identity.workload.id
  description = "Resource ID of the workload User Assigned Managed Identity"
}

output "managed_identity_principal_id" {
  value       = azurerm_user_assigned_identity.workload.principal_id
  description = "Principal ID — use for role assignments in other modules"
}

output "managed_identity_client_id" {
  value       = azurerm_user_assigned_identity.workload.client_id
  description = "Client ID — use in application configs (e.g. AKS, App Service)"
}

output "key_vault_id" {
  value       = azurerm_key_vault.workload.id
  description = "Resource ID of the workload Key Vault"
}

output "key_vault_uri" {
  value = azurerm_key_vault.workload.vault_uri
}

output "recovery_services_vault_id" {
  value       = azurerm_recovery_services_vault.workload.id
  description = "Resource ID of the Recovery Services Vault"
}

output "container_registry_id" {
  value       = var.enable_container_registry ? azurerm_container_registry.workload[0].id : null
  description = "Resource ID of the Container Registry (null if not enabled)"
}

output "container_registry_login_server" {
  value       = var.enable_container_registry ? azurerm_container_registry.workload[0].login_server : null
  description = "Login server URL of the Container Registry"
}

output "action_group_id" {
  value       = azurerm_monitor_action_group.workload.id
  description = "Resource ID of the workload Action Group"
}

output "asg_ids" {
  value       = { for k, v in azurerm_application_security_group.workload : k => v.id }
  description = "Map of ASG name → resource ID"
}

output "network_watcher_id" {
  value = azurerm_network_watcher.this.id
}
