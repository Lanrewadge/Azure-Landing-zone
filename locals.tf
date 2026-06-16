# Root locals — naming conventions, common tags, and computed values
# All modules inherit from these to ensure consistency across the estate.

locals {

  # ── Naming prefix ────────────────────────────────────────────────────────
  # Change this once here; all resource names update automatically.
  prefix = var.root_id  # e.g. "alz"

  # ── Common tags ──────────────────────────────────────────────────────────
  # Merged with per-module tags at call site. Module tags take precedence.
  common_tags = merge(
    {
      ManagedBy   = "Terraform"
      Repository  = "Azure-Landing-zone"
      RootId      = var.root_id
    },
    var.tags
  )

  # ── Platform subscription map ────────────────────────────────────────────
  # Useful for policy assignments and role assignments that target all platform subs.
  platform_subscription_ids = compact([
    var.subscription_id_management,
    var.subscription_id_connectivity,
    var.subscription_id_identity,
    var.subscription_id_security,
  ])

  # ── Hub networking ───────────────────────────────────────────────────────
  # Derived from variables so modules don't have to recompute.
  firewall_subnet_prefix  = var.firewall_subnet_address_prefix
  gateway_subnet_prefix   = var.gateway_subnet_address_prefix
  bastion_subnet_prefix   = var.bastion_subnet_address_prefix

  # ── Resource name helper ─────────────────────────────────────────────────
  # Standard ALZ naming: <type>-<workload>-<env>-<instance>
  # Example usage: "${local.name_prefix("vnet", "hub", "prod", "001")}"
  # (use inline where needed — Terraform doesn't support function definitions,
  # so these are example patterns documented here for reference)

  # ── Security subscription fallback ───────────────────────────────────────
  # If no dedicated security subscription is provided, security resources
  # fall back to the management subscription.
  effective_security_subscription_id = var.subscription_id_security != "" ? var.subscription_id_security : var.subscription_id_management

  # ── Caller identity ──────────────────────────────────────────────────────
  current_object_id       = data.azurerm_client_config.current.object_id
  current_tenant_id       = data.azurerm_client_config.current.tenant_id
  current_subscription_id = data.azurerm_client_config.current.subscription_id
}
