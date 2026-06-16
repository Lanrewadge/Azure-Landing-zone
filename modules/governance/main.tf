# Governance Module
# Custom policy definitions and assignments on top of the CAF ALZ baseline.
# Covers: naming conventions, allowed regions, required tags, approved VM SKUs,
#         custom RBAC role definitions.

# ── Custom Policy Definitions ─────────────────────────────────────────────────

# Enforce required tags on all resource groups
resource "azurerm_policy_definition" "require_tags" {
  name         = "require-mandatory-tags-on-rg"
  policy_type  = "Custom"
  mode         = "All"
  display_name = "Require mandatory tags on resource groups"
  description  = "Denies creation or update of resource groups missing any of the mandatory tags."

  management_group_id = var.root_management_group_id

  metadata = jsonencode({ category = "Tagging" })

  policy_rule = jsonencode({
    if = {
      allOf = [
        {
          field  = "type"
          equals = "Microsoft.Resources/subscriptions/resourceGroups"
        },
        {
          anyOf = [
            for tag in var.mandatory_tags : {
              field  = "[concat('tags[', '${tag}', ']')]"
              exists = false
            }
          ]
        }
      ]
    }
    then = {
      effect = "Deny"
    }
  })

  parameters = jsonencode({})
}

# Restrict deployments to approved Azure regions
resource "azurerm_policy_definition" "allowed_regions" {
  name         = "allowed-azure-regions"
  policy_type  = "Custom"
  mode         = "All"
  display_name = "Restrict deployments to approved Azure regions"
  description  = "Denies resource deployment to any region not in the approved list."

  management_group_id = var.root_management_group_id

  metadata = jsonencode({ category = "General" })

  policy_rule = jsonencode({
    if = {
      allOf = [
        {
          field  = "type"
          notEquals = "Microsoft.Resources/subscriptions/resourceGroups"
        },
        {
          field  = "location"
          notIn  = "[parameters('allowedLocations')]"
        },
        {
          field  = "location"
          notEquals = "global"
        }
      ]
    }
    then = {
      effect = "Deny"
    }
  })

  parameters = jsonencode({
    allowedLocations = {
      type     = "Array"
      metadata = { displayName = "Allowed locations", description = "List of allowed Azure regions" }
    }
  })
}

# Enforce resource naming convention (prefix check)
resource "azurerm_policy_definition" "naming_convention" {
  name         = "enforce-resource-naming-convention"
  policy_type  = "Custom"
  mode         = "Indexed"
  display_name = "Enforce resource naming convention"
  description  = "Audits resources whose names do not follow the approved naming pattern."

  management_group_id = var.root_management_group_id

  metadata = jsonencode({ category = "Naming" })

  policy_rule = jsonencode({
    if = {
      allOf = [
        {
          field  = "name"
          notMatch = "[parameters('namePattern')]"
        }
      ]
    }
    then = {
      effect = "[parameters('effect')]"
    }
  })

  parameters = jsonencode({
    namePattern = {
      type     = "String"
      metadata = { displayName = "Name pattern", description = "Allowed name pattern, e.g. ???-*-???-001" }
    }
    effect = {
      type          = "String"
      defaultValue  = "Audit"
      allowedValues = ["Audit", "Deny", "Disabled"]
      metadata      = { displayName = "Effect" }
    }
  })
}

# Restrict allowed VM SKUs
resource "azurerm_policy_definition" "allowed_vm_skus" {
  name         = "allowed-vm-skus"
  policy_type  = "Custom"
  mode         = "Indexed"
  display_name = "Restrict VM sizes to approved SKUs"
  description  = "Denies VM deployment using SKUs not in the approved list."

  management_group_id = var.root_management_group_id

  metadata = jsonencode({ category = "Compute" })

  policy_rule = jsonencode({
    if = {
      allOf = [
        {
          field  = "type"
          equals = "Microsoft.Compute/virtualMachines"
        },
        {
          field  = "Microsoft.Compute/virtualMachines/sku.name"
          notIn  = "[parameters('allowedSkus')]"
        }
      ]
    }
    then = {
      effect = "Deny"
    }
  })

  parameters = jsonencode({
    allowedSkus = {
      type     = "Array"
      metadata = { displayName = "Allowed VM SKUs" }
    }
  })
}

# ── Policy Set (Initiative) ────────────────────────────────────────────────────

resource "azurerm_policy_set_definition" "governance_baseline" {
  name         = "governance-baseline-initiative"
  policy_type  = "Custom"
  display_name = "Governance Baseline"
  description  = "Bundles all custom governance policies into one assignable initiative."

  management_group_id = var.root_management_group_id

  metadata = jsonencode({ category = "General" })

  policy_definition_reference {
    policy_definition_id = azurerm_policy_definition.require_tags.id
    reference_id         = "require-tags"
    parameter_values     = jsonencode({})
  }

  policy_definition_reference {
    policy_definition_id = azurerm_policy_definition.allowed_regions.id
    reference_id         = "allowed-regions"
    parameter_values = jsonencode({
      allowedLocations = { value = var.allowed_locations }
    })
  }

  policy_definition_reference {
    policy_definition_id = azurerm_policy_definition.allowed_vm_skus.id
    reference_id         = "allowed-vm-skus"
    parameter_values = jsonencode({
      allowedSkus = { value = var.allowed_vm_skus }
    })
  }
}

# ── Policy Assignment at root MG ──────────────────────────────────────────────

resource "azurerm_management_group_policy_assignment" "governance_baseline" {
  name                 = "governance-baseline"
  display_name         = "Governance Baseline"
  policy_definition_id = azurerm_policy_set_definition.governance_baseline.id
  management_group_id  = var.root_management_group_id
  description          = "Assigns the governance baseline initiative at the root management group"

  parameters = jsonencode({
    allowedLocations = { value = var.allowed_locations }
    allowedSkus      = { value = var.allowed_vm_skus }
  })
}

# ── Custom RBAC Role — Landing Zone Reader ────────────────────────────────────
# Read-only across all landing zone resources. Useful for auditors and dashboards.

resource "azurerm_role_definition" "landing_zone_reader" {
  name        = "Landing Zone Reader"
  scope       = "/providers/Microsoft.Management/managementGroups/${var.root_management_group_name}"
  description = "Read-only access to all landing zone resources. For auditors and monitoring dashboards."

  permissions {
    actions = [
      "*/read",
      "Microsoft.Resources/subscriptions/resourceGroups/read",
      "Microsoft.Insights/*/read",
      "Microsoft.Security/*/read",
      "Microsoft.PolicyInsights/*/read",
      "Microsoft.Network/*/read",
      "Microsoft.Compute/*/read",
      "Microsoft.KeyVault/vaults/read",
      "Microsoft.Storage/storageAccounts/read",
    ]
    not_actions = []
  }

  assignable_scopes = [
    "/providers/Microsoft.Management/managementGroups/${var.root_management_group_name}"
  ]
}

# ── Custom RBAC Role — Subscription Vending Operator ─────────────────────────
# Allows the vending pipeline SP to assign subscriptions to MGs.

resource "azurerm_role_definition" "vending_operator" {
  name        = "Subscription Vending Operator"
  scope       = "/providers/Microsoft.Management/managementGroups/${var.root_management_group_name}"
  description = "Allows assigning subscriptions to management groups and applying baseline config. Used by the subscription vending pipeline."

  permissions {
    actions = [
      "Microsoft.Management/managementGroups/read",
      "Microsoft.Management/managementGroups/subscriptions/write",
      "Microsoft.Management/managementGroups/subscriptions/delete",
      "Microsoft.Subscription/aliases/read",
      "Microsoft.Subscription/aliases/write",
      "Microsoft.Resources/subscriptions/read",
      "Microsoft.Resources/subscriptions/resourceGroups/write",
      "Microsoft.Authorization/roleAssignments/write",
      "Microsoft.Authorization/roleAssignments/read",
      "Microsoft.Consumption/budgets/write",
    ]
    not_actions = []
  }

  assignable_scopes = [
    "/providers/Microsoft.Management/managementGroups/${var.root_management_group_name}"
  ]
}
