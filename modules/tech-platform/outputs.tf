output "vnet_id" { value = azurerm_virtual_network.platform.id }
output "subnet_ids" { value = { for k, v in azurerm_subnet.platform : k => v.id } }
output "platform_rg_name" { value = azurerm_resource_group.platform.name }
output "aks_cluster_id" { value = length(azurerm_kubernetes_cluster.this) > 0 ? azurerm_kubernetes_cluster.this[0].id : null }
output "aks_kube_config" {
  value     = length(azurerm_kubernetes_cluster.this) > 0 ? azurerm_kubernetes_cluster.this[0].kube_config_raw : null
  sensitive = true
}
