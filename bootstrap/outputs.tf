# Paste these values into the backend "azurerm" block in terraform.tf
# and into your CI/CD pipeline secrets.

output "backend_resource_group_name" {
  value       = azurerm_resource_group.tfstate.name
  description = "Paste as resource_group_name in backend config"
}

output "backend_storage_account_name" {
  value       = azurerm_storage_account.tfstate.name
  description = "Paste as storage_account_name in backend config"
}

output "backend_container_name" {
  value       = azurerm_storage_container.tfstate.name
  description = "Paste as container_name in backend config"
}

output "backend_subscription_id" {
  value       = var.subscription_id_management
  description = "Paste as subscription_id in backend config"
}

output "service_principal_client_id" {
  value       = azuread_application.terraform.client_id
  description = "Set as ARM_CLIENT_ID in CI/CD pipeline secrets"
}

output "service_principal_client_secret" {
  value       = azuread_service_principal_password.terraform.value
  sensitive   = true
  description = "Set as ARM_CLIENT_SECRET in CI/CD pipeline secrets — treat as a password"
}

output "service_principal_tenant_id" {
  value       = var.tenant_id
  description = "Set as ARM_TENANT_ID in CI/CD pipeline secrets"
}
