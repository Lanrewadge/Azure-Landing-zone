output "vnet_id" { value = azurerm_virtual_network.portfolio.id }
output "subnet_ids" { value = { for k, v in azurerm_subnet.portfolio : k => v.id } }
output "app_resource_group_ids" { value = { for k, v in azurerm_resource_group.app : k => v.id } }
