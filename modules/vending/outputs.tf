output "subscription_id" {
  value       = var.subscription_id
  description = "The onboarded subscription ID"
}

output "management_group_id" {
  value       = azurerm_management_group_subscription_association.this.management_group_id
  description = "Management group the subscription was assigned to"
}

output "baseline_resource_group_name" {
  value       = azurerm_resource_group.baseline.name
  description = "Name of the baseline resource group created in the subscription"
}

output "network_watcher_id" {
  value = azurerm_network_watcher.this.id
}

output "budget_id" {
  value = azurerm_consumption_budget_subscription.this.id
}
