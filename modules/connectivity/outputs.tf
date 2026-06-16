output "expressroute_circuit_id" {
  value       = var.deploy_expressroute ? azurerm_express_route_circuit.this[0].id : null
  description = "Resource ID of the ExpressRoute circuit (null if not deployed)"
}

output "expressroute_service_key" {
  value       = var.deploy_expressroute ? azurerm_express_route_circuit.this[0].service_key : null
  sensitive   = true
  description = "Service key to provide to the ExpressRoute connectivity provider"
}

output "vpn_connection_ids" {
  value       = { for k, v in azurerm_virtual_network_gateway_connection.vpn : k => v.id }
  description = "Map of VPN site name → connection resource ID"
}

output "front_door_id" {
  value       = var.deploy_front_door ? azurerm_cdn_frontdoor_profile.this[0].id : null
  description = "Resource ID of the Front Door profile (null if not deployed)"
}

output "front_door_endpoint_hostnames" {
  value       = { for k, v in azurerm_cdn_frontdoor_endpoint.this : k => v.host_name }
  description = "Map of endpoint name → hostname. Use these as CNAME targets in your DNS."
}

output "waf_policy_id" {
  value       = var.deploy_front_door ? azurerm_cdn_frontdoor_firewall_policy.this[0].id : null
  description = "Resource ID of the Front Door WAF policy"
}
