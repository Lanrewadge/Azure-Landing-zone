# Shared Application Portfolio Landing Zone Module
# For multiple small/related apps owned by the same team in a single subscription.
# Platform team vends resource groups; app team cannot create their own.
# Deploys: VNet, per-app Resource Groups with isolated RBAC, NSGs, Budget

resource "azurerm_resource_group" "network" {
  name     = "rg-${var.portfolio_name}-network-001"
  location = var.location
  tags     = var.tags
}

# Shared VNet (corp-connected to hub)
resource "azurerm_virtual_network" "portfolio" {
  name                = "vnet-${var.portfolio_name}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = var.vnet_address_space
  dns_servers         = var.dns_servers
  tags                = var.tags
}

# Shared NSG
resource "azurerm_network_security_group" "subnet" {
  for_each            = { for s in var.subnets : s.name => s }
  name                = "nsg-${each.value.name}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# Subnets — one per application or shared tier
resource "azurerm_subnet" "portfolio" {
  for_each             = { for s in var.subnets : s.name => s }
  name                 = each.value.name
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.portfolio.name
  address_prefixes     = each.value.address_prefixes
}

resource "azurerm_subnet_network_security_group_association" "portfolio" {
  for_each                  = { for s in var.subnets : s.name => s }
  subnet_id                 = azurerm_subnet.portfolio[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet[each.key].id
}

# Route Table → Firewall
resource "azurerm_route_table" "portfolio" {
  name                          = "rt-${var.portfolio_name}-001"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.network.name
  bgp_route_propagation_enabled = false
  tags                          = var.tags

  route {
    name                   = "DefaultToFirewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }
}

# VNet Peering to hub
resource "azurerm_virtual_network_peering" "to_hub" {
  name                      = "peer-${var.portfolio_name}-to-hub"
  resource_group_name       = azurerm_resource_group.network.name
  virtual_network_name      = azurerm_virtual_network.portfolio.name
  remote_virtual_network_id = var.hub_vnet_resource_id
  allow_forwarded_traffic   = true
  use_remote_gateways       = var.use_hub_gateway
}

# Per-application resource groups — platform team creates, app teams get scoped RBAC
resource "azurerm_resource_group" "app" {
  for_each = { for app in var.applications : app.name => app }
  name     = "rg-${var.portfolio_name}-${each.value.name}-001"
  location = var.location
  tags     = merge(var.tags, { Application = each.value.name })
}

# Per-app RBAC — each app team only sees their own RG
resource "azurerm_role_assignment" "app_owner" {
  for_each = {
    for pair in flatten([
      for app in var.applications : [
        for oid in app.owner_object_ids : {
          key        = "${app.name}-${oid}"
          app_name   = app.name
          object_id  = oid
        }
      ]
    ]) : pair.key => pair
  }
  scope                = azurerm_resource_group.app[each.value.app_name].id
  role_definition_name = "Owner"
  principal_id         = each.value.object_id
}

# Shared budget for the whole portfolio subscription
resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-${var.portfolio_name}"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    contact_emails = [var.budget_contact_email]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = [var.budget_contact_email]
  }
}
