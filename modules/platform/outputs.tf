output "management_group_ids" {
  value       = module.enterprise_scale.azurerm_management_group
  description = "Map of all management groups deployed by the enterprise scale module"
}

output "policy_assignment_ids" {
  value       = module.enterprise_scale.azurerm_policy_assignment
  description = "Map of all policy assignments deployed by the enterprise scale module"
}

output "dns_resolver_id" {
  value       = azurerm_private_dns_resolver.this.id
  description = "Resource ID of the Azure DNS Private Resolver in the hub"
}

output "dns_resolver_inbound_endpoint_ip" {
  value       = azurerm_private_dns_resolver_inbound_endpoint.this.ip_configurations[0].private_ip_address
  description = "Inbound endpoint IP — configure as custom DNS server on spoke VNets for Azure DNS resolution"
}

output "dns_forwarding_ruleset_id" {
  value       = azurerm_private_dns_resolver_dns_forwarding_ruleset.this.id
  description = "Resource ID of the DNS Forwarding Ruleset — link to spoke VNets to apply conditional forwarding"
}

output "dns_resolver_resource_group_name" {
  value = azurerm_resource_group.dns_resolver.name
}
