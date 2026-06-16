# Vending Module
# Automates onboarding of new Azure subscriptions into the landing zone.
# Each call to this module provisions one subscription: assigns it to the
# correct management group, applies baseline tags, and optionally creates
# the first resource group and budget.
#
# In enterprise ALZ, subscription vending is the front door — teams request
# a subscription via a form/pipeline, this module fulfils the request.

# ── Management Group assignment ───────────────────────────────────────────────
resource "azurerm_management_group_subscription_association" "this" {
  management_group_id = var.management_group_id
  subscription_id     = "/subscriptions/${var.subscription_id}"
}

# ── Baseline tags on the subscription ────────────────────────────────────────
resource "azurerm_subscription" "this" {
  subscription_id   = var.subscription_id
  alias             = var.subscription_alias
  subscription_name = var.subscription_display_name
  tags              = local.subscription_tags
}

locals {
  subscription_tags = merge(
    {
      LandingZoneType   = var.landing_zone_type
      WorkloadName      = var.workload_name
      BusinessUnit      = var.business_unit
      CostCentre        = var.cost_centre
      Owner             = var.owner_email
      ProvisionedBy     = "Terraform-Vending"
      ProvisionedDate   = formatdate("YYYY-MM-DD", timestamp())
    },
    var.tags
  )
}

# ── Baseline resource group ───────────────────────────────────────────────────
resource "azurerm_resource_group" "baseline" {
  provider = azurerm.vended

  name     = "rg-${var.workload_name}-baseline-001"
  location = var.location
  tags     = local.subscription_tags
}

# ── Subscription budget ───────────────────────────────────────────────────────
resource "azurerm_consumption_budget_subscription" "this" {
  provider = azurerm.vended

  name            = "budget-${var.workload_name}-monthly"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.monthly_budget
  time_grain      = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 80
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

# ── Owner RBAC for the requesting team ───────────────────────────────────────
resource "azurerm_role_assignment" "owner" {
  provider = azurerm.vended

  for_each             = toset(var.owner_object_ids)
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = var.landing_zone_type == "sandbox" ? "Contributor" : "Owner"
  principal_id         = each.value
}

# ── Defender for Cloud — baseline plan ───────────────────────────────────────
resource "azurerm_security_center_subscription_pricing" "servers" {
  provider = azurerm.vended

  tier          = "Standard"
  resource_type = "VirtualMachines"
}

resource "azurerm_security_center_subscription_pricing" "storage" {
  provider = azurerm.vended

  tier          = "Standard"
  resource_type = "StorageAccounts"
}

resource "azurerm_security_center_subscription_pricing" "key_vault" {
  provider = azurerm.vended

  tier          = "Standard"
  resource_type = "KeyVaults"
}

# ── Network Watcher ───────────────────────────────────────────────────────────
resource "azurerm_resource_group" "network_watcher" {
  provider = azurerm.vended

  name     = "NetworkWatcherRG"
  location = var.location
  tags     = local.subscription_tags
}

resource "azurerm_network_watcher" "this" {
  provider = azurerm.vended

  name                = "nw-${var.location}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network_watcher.name
  tags                = local.subscription_tags
}
