# Module: vending

Automates the creation and baseline configuration of new Azure subscriptions ("vending" them into your landing zone). Instead of manually creating a subscription and hand-wiring it into the management group hierarchy, this module does it all in one Terraform call.

## When to use it

Call this once per subscription you want to onboard — a new application team, a new project, or a new workload. Pass in the business metadata (owner, cost centre, workload name) and the module places the subscription in the right management group, applies baseline Defender plans, creates a budget, and hands back the subscription ID for the workload modules to use.

## What it deploys

- **Subscription** — created via alias (or uses an existing one you pass in), tagged with business metadata
- **Management group association** — links the subscription to the correct MG (Corp, Online, Sandbox, etc.)
- **Baseline resource group** — a shared RG for platform-managed resources in the new subscription
- **Network Watcher** — required by policy in most ALZ deployments
- **Defender for Cloud plans** — Servers, Storage, and Key Vault defender enabled from day one
- **Budget** — monthly spend cap with 80% and 100% alert thresholds
- **RBAC** — Owner (or Contributor for sandbox) assigned to the nominated owner object IDs

## ASCII architecture

```
 Terraform call
      │
      ▼
 ┌────────────────────────────────────────────┐
 │  Vending Module                            │
 │                                            │
 │  1. Create subscription alias              │
 │  2. Move → Management Group                │
 │     (Corp / Online / Sandbox / etc.)       │
 │  3. Deploy into new subscription:          │
 │     ├── Baseline RG                        │
 │     ├── Network Watcher                    │
 │     ├── Defender plans (3)                 │
 │     ├── Budget + alerts                    │
 │     └── RBAC (Owner/Contributor)           │
 │                                            │
 │  Outputs subscription ID → workload module │
 └────────────────────────────────────────────┘
```

## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `subscription_id` | string | — | Existing subscription ID (leave empty to create a new one) |
| `subscription_alias` | string | — | Alias name for new subscription creation |
| `subscription_display_name` | string | — | Human-readable subscription display name |
| `management_group_id` | string | — | Target management group resource ID |
| `landing_zone_type` | string | — | Type: corp, online, sandbox, tech-platform, shared-portfolio |
| `workload_name` | string | — | Short workload name used in resource naming |
| `location` | string | — | Azure region for baseline resources |
| `business_unit` | string | — | Business unit tag value |
| `cost_centre` | string | — | Cost centre tag value |
| `owner_email` | string | — | Owner email for budget alerts |
| `owner_object_ids` | list(string) | `[]` | AAD object IDs to receive Owner/Contributor RBAC |
| `monthly_budget` | number | `500` | Monthly spend cap in GBP |
| `tags` | map(string) | `{}` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `subscription_id` | The vended subscription ID |
| `management_group_id` | Management group this subscription was placed into |
| `baseline_resource_group_name` | Name of the baseline resource group |
| `network_watcher_id` | Resource ID of the Network Watcher |
| `budget_id` | Resource ID of the subscription budget |
