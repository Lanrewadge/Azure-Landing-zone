# Security Landing Zone Module
# Dedicated security subscription: Microsoft Sentinel, security Log Analytics workspace,
# Defender for Cloud, Action Groups, Alerts, Azure Update Manager (Maintenance Configurations)

resource "azurerm_resource_group" "security" {
  name     = "rg-security-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# ─── Log Analytics (security-dedicated, separate from platform management) ───

resource "azurerm_log_analytics_workspace" "security" {
  name                = "law-security-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.security.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_in_days
  tags                = var.tags
}

# ─── Microsoft Sentinel ───

resource "azurerm_sentinel_log_analytics_workspace_onboarding" "this" {
  workspace_id = azurerm_log_analytics_workspace.security.id
}

resource "azurerm_sentinel_data_connector_azure_active_directory" "this" {
  name                       = "aad-connector"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_azure_security_center" "this" {
  name                       = "asc-connector"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection" "this" {
  name                       = "mdatp-connector"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_office_365" "this" {
  name                       = "o365-connector"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_threat_intelligence" "this" {
  name                       = "ti-connector"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

# ─── Defender for Cloud ───

resource "azurerm_security_center_contact" "this" {
  email               = var.security_contact_email
  phone               = var.security_contact_phone
  alert_notifications = true
  alerts_to_admins    = true
}

resource "azurerm_security_center_subscription_pricing" "servers" {
  tier          = "Standard"
  resource_type = "VirtualMachines"
}

resource "azurerm_security_center_subscription_pricing" "containers" {
  tier          = "Standard"
  resource_type = "ContainerRegistry"
}

resource "azurerm_security_center_subscription_pricing" "key_vault" {
  tier          = "Standard"
  resource_type = "KeyVaults"
}

resource "azurerm_security_center_subscription_pricing" "storage" {
  tier          = "Standard"
  resource_type = "StorageAccounts"
}

resource "azurerm_security_center_subscription_pricing" "sql" {
  tier          = "Standard"
  resource_type = "SqlServers"
}

resource "azurerm_security_center_subscription_pricing" "arm" {
  tier          = "Standard"
  resource_type = "Arm"
}

resource "azurerm_security_center_subscription_pricing" "dns" {
  tier          = "Standard"
  resource_type = "Dns"
}

# ─── Action Group — security alerts ───

resource "azurerm_monitor_action_group" "security" {
  name                = "ag-security-${var.environment}-001"
  resource_group_name = azurerm_resource_group.security.name
  short_name          = "sec-alerts"
  tags                = var.tags

  dynamic "email_receiver" {
    for_each = { for idx, email in var.security_alert_emails : tostring(idx) => email }
    content {
      name                    = "email-${email_receiver.key}"
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }
}

# ─── Alerts ───

resource "azurerm_monitor_activity_log_alert" "policy_non_compliance" {
  name                = "alert-policy-noncompliance-${var.environment}"
  resource_group_name = azurerm_resource_group.security.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when Azure Policy evaluates a non-compliant resource"
  tags                = var.tags

  criteria {
    category       = "Policy"
    operation_name = "Microsoft.PolicyInsights/policyStates/triggerEvaluation/action"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security.id
  }
}

resource "azurerm_monitor_activity_log_alert" "security_contact_change" {
  name                = "alert-security-contact-change-${var.environment}"
  resource_group_name = azurerm_resource_group.security.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when Defender for Cloud security contact settings are modified"
  tags                = var.tags

  criteria {
    category       = "Security"
    operation_name = "Microsoft.Security/securityContacts/write"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security.id
  }
}

resource "azurerm_monitor_activity_log_alert" "defender_pricing_change" {
  name                = "alert-defender-pricing-change-${var.environment}"
  resource_group_name = azurerm_resource_group.security.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when Defender for Cloud plan pricing tier is changed"
  tags                = var.tags

  criteria {
    category       = "Security"
    operation_name = "Microsoft.Security/pricings/write"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security.id
  }
}

resource "azurerm_monitor_activity_log_alert" "create_or_update_nsg" {
  name                = "alert-nsg-create-or-update-${var.environment}"
  resource_group_name = azurerm_resource_group.security.name
  location            = "global"
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Fires when an NSG is created or modified"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Network/networkSecurityGroups/write"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security.id
  }
}

# ─── Diagnostic settings — subscription activity log → security LA ───

resource "azurerm_monitor_diagnostic_setting" "subscription_logs" {
  name               = "diag-subscription-to-security-law"
  target_resource_id = "/subscriptions/${var.subscription_id}"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.security.id

  enabled_log { category = "Administrative" }
  enabled_log { category = "Security" }
  enabled_log { category = "Alert" }
  enabled_log { category = "Policy" }
  enabled_log { category = "Recommendation" }
}

# ─── Azure Update Manager (Maintenance Configuration) ───

resource "azurerm_maintenance_configuration" "critical_security" {
  name                     = "mc-updates-critical-security-${var.environment}"
  resource_group_name      = azurerm_resource_group.security.name
  location                 = var.location
  scope                    = "InGuestPatch"
  in_guest_user_patch_mode = "Platform"
  tags                     = var.tags

  install_patches {
    reboot = "IfRequired"

    windows {
      classifications_to_include = ["Critical", "Security", "UpdateRollup"]
      kb_numbers_to_exclude      = []
    }

    linux {
      classifications_to_include = ["Critical", "Security"]
      package_names_mask_to_exclude = []
    }
  }

  window {
    start_date_time      = "2024-01-07 02:00"
    expiration_date_time = "9999-12-31 00:00"
    duration             = "03:55"
    recur_every          = "Week Sunday"
    time_zone            = "UTC"
  }
}

resource "azurerm_maintenance_configuration" "all_patches" {
  name                     = "mc-updates-all-${var.environment}"
  resource_group_name      = azurerm_resource_group.security.name
  location                 = var.location
  scope                    = "InGuestPatch"
  in_guest_user_patch_mode = "Platform"
  tags                     = var.tags

  install_patches {
    reboot = "IfRequired"

    windows {
      classifications_to_include = ["Critical", "Security", "UpdateRollup", "FeaturePack", "ServicePack", "Definition"]
    }

    linux {
      classifications_to_include = ["Critical", "Security", "Other"]
    }
  }

  window {
    start_date_time      = "2024-01-14 03:00"
    expiration_date_time = "9999-12-31 00:00"
    duration             = "03:55"
    recur_every          = "Month Second Sunday"
    time_zone            = "UTC"
  }
}

# ─── Network Watcher ───

resource "azurerm_resource_group" "network_watcher" {
  name     = "NetworkWatcherRG"
  location = var.location
  tags     = var.tags
}

resource "azurerm_network_watcher" "this" {
  name                = "nw-security-${var.location}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network_watcher.name
  tags                = var.tags
}

# ─── Budget ───

resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-security-${var.environment}"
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
    contact_emails = var.security_alert_emails
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = var.security_alert_emails
  }
}

# ─── RBAC ───

resource "azurerm_role_assignment" "security_reader" {
  for_each             = toset(var.security_team_object_ids)
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Security Reader"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "sentinel_contributor" {
  for_each             = toset(var.security_team_object_ids)
  scope                = azurerm_log_analytics_workspace.security.id
  role_definition_name = "Microsoft Sentinel Contributor"
  principal_id         = each.value
}
