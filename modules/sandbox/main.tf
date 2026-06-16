# Sandbox Landing Zone Module
# For PoC, MVP, dev/test. Lightly governed. Time or budget constrained.
# NOT peered to hub. No hybrid connectivity to on-premises.
# Deploys: Isolated VNet, NSG, Resource Group, Network Watcher, Managed Identity,
#          Action Group, Budget (time-boxed), RBAC (Contributor)

resource "azurerm_resource_group" "sandbox" {
  name     = "rg-sandbox-${var.sandbox_name}-001"
  location = var.location
  tags     = merge(var.tags, { ExpiryDate = var.expiry_date })
}

# ─── Isolated VNet — no hub peering, no on-premises connectivity ───

resource "azurerm_virtual_network" "sandbox" {
  name                = "vnet-sandbox-${var.sandbox_name}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.sandbox.name
  address_space       = var.vnet_address_space
  tags                = var.tags
}

resource "azurerm_network_security_group" "sandbox" {
  name                = "nsg-sandbox-${var.sandbox_name}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.sandbox.name
  tags                = var.tags

  security_rule {
    name                       = "Deny-Inbound-Internet"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Deny-Outbound-OnPrem"
    priority                   = 4095
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "10.0.0.0/8"
  }
}

resource "azurerm_subnet" "sandbox" {
  name                 = "snet-sandbox-${var.sandbox_name}-001"
  resource_group_name  = azurerm_resource_group.sandbox.name
  virtual_network_name = azurerm_virtual_network.sandbox.name
  address_prefixes     = var.subnet_address_prefixes
}

resource "azurerm_subnet_network_security_group_association" "sandbox" {
  subnet_id                 = azurerm_subnet.sandbox.id
  network_security_group_id = azurerm_network_security_group.sandbox.id
}

# ─── Network Watcher ───

resource "azurerm_network_watcher" "sandbox" {
  name                = "nw-sandbox-${var.sandbox_name}-${var.location}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.sandbox.name
  tags                = var.tags
}

# ─── Managed Identity — workload identity ───

resource "azurerm_user_assigned_identity" "sandbox" {
  name                = "id-sandbox-${var.sandbox_name}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.sandbox.name
  tags                = merge(var.tags, { ExpiryDate = var.expiry_date })
}

# ─── Action Group ───

resource "azurerm_monitor_action_group" "sandbox" {
  name                = "ag-sandbox-${var.sandbox_name}-001"
  resource_group_name = azurerm_resource_group.sandbox.name
  short_name          = "sandbox"
  tags                = var.tags

  email_receiver {
    name                    = "owner"
    email_address           = var.owner_email
    use_common_alert_schema = true
  }
}

# ─── Alert — approaching expiry ───

resource "azurerm_monitor_activity_log_alert" "resource_group_delete" {
  name                = "alert-rg-delete-sandbox-${var.sandbox_name}"
  resource_group_name = azurerm_resource_group.sandbox.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when a resource group in this sandbox subscription is deleted"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Resources/subscriptions/resourceGroups/delete"
  }

  action {
    action_group_id = azurerm_monitor_action_group.sandbox.id
  }
}

# ─── Time-boxed budget — end_date enforces the sandbox expiry ───

resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-sandbox-${var.sandbox_name}"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.budget_limit
  time_grain      = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
    end_date   = "${var.expiry_date}T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 50
    operator       = "GreaterThan"
    contact_emails = [var.owner_email]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = [var.owner_email]
  }
}

# ─── RBAC — sandbox owner gets Contributor (not Owner, to prevent RBAC changes) ───

resource "azurerm_role_assignment" "sandbox_contributor" {
  for_each             = toset(var.owner_object_ids)
  scope                = azurerm_resource_group.sandbox.id
  role_definition_name = "Contributor"
  principal_id         = each.value
}
