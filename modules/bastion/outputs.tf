output "bastion_id" {
  value       = azurerm_bastion_host.this.id
  description = "Resource ID of the Azure Bastion host"
}

output "bastion_name" {
  value = azurerm_bastion_host.this.name
}

output "bastion_public_ip" {
  value       = azurerm_public_ip.bastion.ip_address
  description = "Public IP address of the Bastion host"
}

output "bastion_subnet_id" {
  value       = azurerm_subnet.bastion.id
  description = "Resource ID of the AzureBastionSubnet"
}

output "resource_group_name" {
  value = azurerm_resource_group.bastion.name
}
