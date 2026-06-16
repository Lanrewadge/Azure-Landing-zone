# Connectivity Module
# Standalone connectivity resources that sit alongside the hub managed by the
# CAF enterprise scale module. Covers: ExpressRoute circuits, VPN site-to-site
# connections, Azure Front Door (global load balancing), and hub Bastion wiring.

# ── ExpressRoute Circuit ───────────────────────────────────────────────────────

resource "azurerm_express_route_circuit" "this" {
  count               = var.deploy_expressroute ? 1 : 0
  name                = "erc-${var.circuit_name}-${var.environment}-001"
  resource_group_name = var.connectivity_resource_group_name
  location            = var.location

  service_provider_name = var.er_service_provider
  peering_location      = var.er_peering_location
  bandwidth_in_mbps     = var.er_bandwidth_in_mbps

  sku {
    tier   = var.er_sku_tier
    family = var.er_sku_family
  }

  tags = var.tags
}

resource "azurerm_express_route_circuit_authorization" "this" {
  count                      = var.deploy_expressroute ? 1 : 0
  name                       = "auth-${var.circuit_name}-${var.environment}-001"
  express_route_circuit_name = azurerm_express_route_circuit.this[0].name
  resource_group_name        = var.connectivity_resource_group_name
}

resource "azurerm_virtual_network_gateway_connection" "expressroute" {
  count               = var.deploy_expressroute ? 1 : 0
  name                = "con-er-${var.circuit_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = var.connectivity_resource_group_name

  type                       = "ExpressRoute"
  virtual_network_gateway_id = var.expressroute_gateway_id
  express_route_circuit_id   = azurerm_express_route_circuit.this[0].id
  authorization_key          = azurerm_express_route_circuit_authorization.this[0].authorization_key

  tags = var.tags
}

# ── VPN Site-to-Site Connections ──────────────────────────────────────────────

resource "azurerm_local_network_gateway" "sites" {
  for_each            = var.vpn_sites
  name                = "lgw-${each.key}-${var.environment}-001"
  resource_group_name = var.connectivity_resource_group_name
  location            = var.location
  gateway_address     = each.value.gateway_ip
  address_space       = each.value.address_spaces
  tags                = var.tags
}

resource "azurerm_virtual_network_gateway_connection" "vpn" {
  for_each            = var.vpn_sites
  name                = "con-vpn-${each.key}-${var.environment}-001"
  location            = var.location
  resource_group_name = var.connectivity_resource_group_name

  type                       = "IPsec"
  virtual_network_gateway_id = var.vpn_gateway_id
  local_network_gateway_id   = azurerm_local_network_gateway.sites[each.key].id
  shared_key                 = each.value.shared_key

  ipsec_policy {
    ike_encryption   = "AES256"
    ike_integrity    = "SHA256"
    dh_group         = "DHGroup14"
    ipsec_encryption = "AES256"
    ipsec_integrity  = "HMACSHA256"
    pfs_group        = "PFS14"
    sa_lifetime      = 27000
    sa_datasize      = 102400000
  }

  tags = var.tags
}

# ── Azure Front Door (global load balancing + WAF) ────────────────────────────

resource "azurerm_cdn_frontdoor_profile" "this" {
  count               = var.deploy_front_door ? 1 : 0
  name                = "afd-${var.front_door_name}-${var.environment}-001"
  resource_group_name = var.connectivity_resource_group_name
  sku_name            = var.front_door_sku
  tags                = var.tags
}

resource "azurerm_cdn_frontdoor_endpoint" "this" {
  for_each                 = var.deploy_front_door ? var.front_door_endpoints : {}
  name                     = each.key
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[0].id
  tags                     = var.tags
}

resource "azurerm_cdn_frontdoor_origin_group" "this" {
  for_each                 = var.deploy_front_door ? var.front_door_origin_groups : {}
  name                     = each.key
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[0].id

  load_balancing {
    sample_size                 = 4
    successful_samples_required = 3
    additional_latency_in_milliseconds = 50
  }

  health_probe {
    path                = each.value.health_probe_path
    request_type        = "HEAD"
    protocol            = "Https"
    interval_in_seconds = 30
  }
}

# ── WAF Policy for Front Door ─────────────────────────────────────────────────

resource "azurerm_cdn_frontdoor_firewall_policy" "this" {
  count               = var.deploy_front_door ? 1 : 0
  name                = "wafpolicy${replace(var.front_door_name, "-", "")}${var.environment}"
  resource_group_name = var.connectivity_resource_group_name
  sku_name            = azurerm_cdn_frontdoor_profile.this[0].sku_name
  mode                = var.waf_mode
  tags                = var.tags

  managed_rule {
    type    = "Microsoft_DefaultRuleSet"
    version = "2.1"
    action  = "Block"
  }

  managed_rule {
    type    = "Microsoft_BotManagerRuleSet"
    version = "1.1"
    action  = "Block"
  }
}
