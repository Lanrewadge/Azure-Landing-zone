output "vnet_id" {
  value       = azurerm_virtual_network.identity.id
  description = "Resource ID of the identity VNet — used for hub-side peering"
}

output "vnet_name" {
  value = azurerm_virtual_network.identity.name
}

output "dc_subnet_id" {
  value = azurerm_subnet.dc.id
}

output "key_vault_id" {
  value       = azurerm_key_vault.identity.id
  description = "Resource ID of the identity Key Vault"
}

output "key_vault_uri" {
  value = azurerm_key_vault.identity.vault_uri
}

output "recovery_services_vault_id" {
  value       = azurerm_recovery_services_vault.identity.id
  description = "Resource ID of the Recovery Services Vault for DC backups"
}

output "dc_private_ips" {
  value       = [for nic in azurerm_network_interface.dc : nic.private_ip_address]
  description = "Private IP addresses of Domain Controller VMs — use as dns_servers in spoke VNets"
}

output "network_watcher_id" {
  value = azurerm_network_watcher.identity.id
}

output "identity_resource_group_name" {
  value = azurerm_resource_group.identity.name
}

output "network_resource_group_name" {
  value = azurerm_resource_group.network.name
}
