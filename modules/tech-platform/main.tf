# Tech Platform Landing Zone Module
# For technology platforms (AKS, AVD, AVS, App Service Environment)
# that host multiple applications on behalf of other teams.
# Deploys: VNet (corp or online style), AKS/AVD resources, NSGs, Resource Groups, RBAC

resource "azurerm_resource_group" "network" {
  name     = "rg-${var.platform_name}-network-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

resource "azurerm_resource_group" "platform" {
  name     = "rg-${var.platform_name}-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

resource "azurerm_resource_group" "nodepools" {
  count    = var.platform_type == "aks" ? 1 : 0
  name     = "rg-${var.platform_name}-nodes-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# Virtual Network
resource "azurerm_virtual_network" "platform" {
  name                = "vnet-${var.platform_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = var.vnet_address_space
  dns_servers         = var.dns_servers
  tags                = var.tags
}

# NSG
resource "azurerm_network_security_group" "subnet" {
  for_each            = { for s in var.subnets : s.name => s }
  name                = "nsg-${each.value.name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# Subnets
resource "azurerm_subnet" "platform" {
  for_each             = { for s in var.subnets : s.name => s }
  name                 = each.value.name
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.platform.name
  address_prefixes     = each.value.address_prefixes

  dynamic "delegation" {
    for_each = lookup(each.value, "delegation", null) != null ? [each.value.delegation] : []
    content {
      name = delegation.value.name
      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "platform" {
  for_each                  = { for s in var.subnets : s.name => s if !lookup(s, "skip_nsg", false) }
  subnet_id                 = azurerm_subnet.platform[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet[each.key].id
}

# Route Table → Firewall (if corp-connected)
resource "azurerm_route_table" "platform" {
  count                         = var.connectivity_type == "corp" ? 1 : 0
  name                          = "rt-${var.platform_name}-${var.environment}-001"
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

# VNet Peering to hub (corp only)
resource "azurerm_virtual_network_peering" "to_hub" {
  count                     = var.connectivity_type == "corp" ? 1 : 0
  name                      = "peer-${var.platform_name}-to-hub"
  resource_group_name       = azurerm_resource_group.network.name
  virtual_network_name      = azurerm_virtual_network.platform.name
  remote_virtual_network_id = var.hub_vnet_resource_id
  allow_forwarded_traffic   = true
  use_remote_gateways       = var.use_hub_gateway
}

# AKS Cluster
resource "azurerm_kubernetes_cluster" "this" {
  count               = var.platform_type == "aks" ? 1 : 0
  name                = "aks-${var.platform_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.platform.name
  dns_prefix          = "${var.platform_name}-${var.environment}"
  node_resource_group = azurerm_resource_group.nodepools[0].name
  tags                = var.tags

  default_node_pool {
    name           = "system"
    node_count     = var.aks_system_node_count
    vm_size        = var.aks_system_vm_size
    vnet_subnet_id = azurerm_subnet.platform["system"].id
  }

  network_profile {
    network_plugin    = "azure"
    network_policy    = "calico"
    load_balancer_sku = "standard"
    outbound_type     = "userDefinedRouting"
  }

  identity {
    type = "SystemAssigned"
  }

  private_cluster_enabled = true

  lifecycle {
    ignore_changes = [default_node_pool[0].node_count]
  }
}

# Budget
resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-${var.platform_name}-${var.environment}"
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
}

# RBAC — platform team gets Contributor on platform RG
resource "azurerm_role_assignment" "platform_contributor" {
  for_each             = toset(var.platform_team_object_ids)
  scope                = azurerm_resource_group.platform.id
  role_definition_name = "Contributor"
  principal_id         = each.value
}

# App teams get Reader on platform RG
resource "azurerm_role_assignment" "app_team_reader" {
  for_each             = toset(var.app_team_object_ids)
  scope                = azurerm_resource_group.platform.id
  role_definition_name = "Reader"
  principal_id         = each.value
}
