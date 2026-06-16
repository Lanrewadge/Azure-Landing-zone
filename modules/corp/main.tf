# Corp Connected Landing Zone Module
# For workloads requiring Layer-3 IP connectivity to the hub and on-premises.
# Deploys: VNet (peered to hub), NSG per subnet, ASGs, Route Table → Firewall,
#          Resource Groups, Key Vault, Recovery Services Vault, Container Registry,
#          Network Watcher, Managed Identity, Action Group, Alerts, Budget, RBAC

resource "azurerm_resource_group" "network" {
  name     = "rg-${var.workload_name}-network-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

resource "azurerm_resource_group" "workload" {
  name     = "rg-${var.workload_name}-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

resource "azurerm_resource_group" "shared" {
  name     = "rg-${var.workload_name}-shared-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# ─── Virtual Network ───

resource "azurerm_virtual_network" "spoke" {
  name                = "vnet-${var.workload_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = var.vnet_address_space
  dns_servers         = var.dns_servers
  tags                = var.tags
}

# ─── Application Security Groups ───

resource "azurerm_application_security_group" "workload" {
  for_each            = toset(var.asg_names)
  name                = "asg-${each.value}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# ─── NSG per subnet ───

resource "azurerm_network_security_group" "subnet" {
  for_each            = { for s in var.subnets : s.name => s }
  name                = "nsg-${each.value.name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# ─── Route Table — forces traffic through hub firewall ───

resource "azurerm_route_table" "spoke" {
  name                          = "rt-${var.workload_name}-${var.environment}-001"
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

# ─── Subnets with NSG and Route Table ───

resource "azurerm_subnet" "spoke" {
  for_each             = { for s in var.subnets : s.name => s }
  name                 = each.value.name
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = each.value.address_prefixes
}

resource "azurerm_subnet_network_security_group_association" "spoke" {
  for_each                  = { for s in var.subnets : s.name => s }
  subnet_id                 = azurerm_subnet.spoke[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet[each.key].id
}

resource "azurerm_subnet_route_table_association" "spoke" {
  for_each       = { for s in var.subnets : s.name => s }
  subnet_id      = azurerm_subnet.spoke[each.key].id
  route_table_id = azurerm_route_table.spoke.id
}

# ─── VNet Peering — spoke to hub ───

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                      = "peer-${var.workload_name}-to-hub"
  resource_group_name       = azurerm_resource_group.network.name
  virtual_network_name      = azurerm_virtual_network.spoke.name
  remote_virtual_network_id = var.hub_vnet_resource_id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = var.use_hub_gateway
}

# ─── Network Watcher ───

resource "azurerm_network_watcher" "this" {
  name                = "nw-${var.workload_name}-${var.location}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# ─── Managed Identity — workload identity (avoids secrets in code) ───

resource "azurerm_user_assigned_identity" "workload" {
  name                = "id-${var.workload_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.shared.name
  tags                = var.tags
}

# ─── Key Vault ───

resource "azurerm_key_vault" "workload" {
  name                       = "kv-${var.workload_name}-${var.environment}-001"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.shared.name
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  soft_delete_retention_days = 90
  tags                       = var.tags

  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
    virtual_network_subnet_ids = [
      for s in var.key_vault_allowed_subnet_names : azurerm_subnet.spoke[s].id
      if contains(keys(azurerm_subnet.spoke), s)
    ]
    ip_rules = var.key_vault_allowed_ip_rules
  }
}

resource "azurerm_role_assignment" "workload_kv_user" {
  scope                = azurerm_key_vault.workload.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.workload.principal_id
}

# ─── Recovery Services Vault ───

resource "azurerm_recovery_services_vault" "workload" {
  name                = "rsv-${var.workload_name}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.shared.name
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_backup_policy_vm" "workload" {
  name                = "bp-${var.workload_name}-daily-${var.environment}"
  resource_group_name = azurerm_resource_group.shared.name
  recovery_vault_name = azurerm_recovery_services_vault.workload.name

  backup {
    frequency = "Daily"
    time      = "02:00"
  }

  retention_daily { count = 30 }

  retention_weekly {
    count    = 12
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = 6
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }
}

# ─── Container Registry ───

resource "azurerm_container_registry" "workload" {
  count                         = var.enable_container_registry ? 1 : 0
  name                          = "cr${replace(var.workload_name, "-", "")}${var.environment}001"
  resource_group_name           = azurerm_resource_group.shared.name
  location                      = var.location
  sku                           = var.container_registry_sku
  admin_enabled                 = false
  public_network_access_enabled = false
  tags                          = var.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.workload.id]
  }
}

# Grant workload identity ACRPull
resource "azurerm_role_assignment" "acr_pull" {
  count                = var.enable_container_registry ? 1 : 0
  scope                = azurerm_container_registry.workload[0].id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.workload.principal_id
}

# ─── Azure Monitor Container Insights (Log Analytics solution) ───

resource "azurerm_log_analytics_solution" "container_insights" {
  count                 = var.enable_container_insights ? 1 : 0
  solution_name         = "ContainerInsights"
  location              = var.location
  resource_group_name   = azurerm_resource_group.shared.name
  workspace_resource_id = var.log_analytics_workspace_id
  workspace_name        = var.log_analytics_workspace_name
  tags                  = var.tags

  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/ContainerInsights"
  }
}

# ─── Action Group — workload alerts ───

resource "azurerm_monitor_action_group" "workload" {
  name                = "ag-${var.workload_name}-${var.environment}-001"
  resource_group_name = azurerm_resource_group.shared.name
  short_name          = substr(replace(var.workload_name, "-", ""), 0, 12)
  tags                = var.tags

  dynamic "email_receiver" {
    for_each = { for idx, email in var.alert_emails : tostring(idx) => email }
    content {
      name                    = "email-${email_receiver.key}"
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }
}

# ─── Alerts ───

resource "azurerm_monitor_activity_log_alert" "resource_group_delete" {
  name                = "alert-rg-delete-${var.workload_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.shared.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when a resource group in this subscription is deleted"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Resources/subscriptions/resourceGroups/delete"
  }

  action {
    action_group_id = azurerm_monitor_action_group.workload.id
  }
}

resource "azurerm_monitor_activity_log_alert" "nsg_write" {
  name                = "alert-nsg-write-${var.workload_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.shared.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when an NSG is created or modified"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Network/networkSecurityGroups/write"
  }

  action {
    action_group_id = azurerm_monitor_action_group.workload.id
  }
}

# ─── Budget alert ───

resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-${var.workload_name}-${var.environment}"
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
    contact_emails = var.alert_emails
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = var.alert_emails
  }
}

# ─── RBAC ───

resource "azurerm_role_assignment" "owner" {
  for_each             = toset(var.owner_object_ids)
  scope                = azurerm_resource_group.workload.id
  role_definition_name = "Owner"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "network_contributor" {
  for_each             = toset(var.owner_object_ids)
  scope                = azurerm_resource_group.network.id
  role_definition_name = "Network Contributor"
  principal_id         = each.value
}
