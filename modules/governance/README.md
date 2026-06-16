# Module: governance

Defines and assigns your organisation's custom Azure Policy definitions, a bundled policy initiative, and two custom RBAC roles at the root management group level. Everything here is generic — no org-specific values are hardcoded.

## When to use it

Deploy once, at the top of your management group hierarchy. Governance runs before any workload landing zones so that policies are already in place by the time subscriptions are vended. In the root main.tf this module is wired with `depends_on = [module.enterprise_scale]` to ensure the management group tree exists first.

## What it deploys

- **Policy definitions (4)**
  - `require-tags` — denies resources missing mandatory tags (Environment, ManagedBy, CostCentre, Owner)
  - `allowed-regions` — denies resources deployed outside allowed Azure regions
  - `naming-convention` — audits or denies resources that don't match your naming pattern
  - `allowed-vm-skus` — denies VM SKUs not on the approved list
- **Policy initiative (set)** — bundles the three assignable policies into one assignment
- **Management group policy assignment** — applies the initiative at root MG scope so all child subscriptions inherit it
- **Custom RBAC roles (2)**
  - `Landing Zone Reader` — read-only access across the platform; safe to give to auditors
  - `Subscription Vending Operator` — allows management group and subscription write operations needed by the vending automation

## ASCII architecture

```
 Root Management Group (var.root_id)
    │
    ├── Policy Initiative Assignment
    │     ├── require-tags (Deny)
    │     ├── allowed-regions (Deny)
    │     └── allowed-vm-skus (Deny)
    │
    └── Custom RBAC Roles (scoped at root MG)
          ├── Landing Zone Reader
          └── Subscription Vending Operator
```

## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `root_management_group_id` | string | — | Full resource ID of the root management group |
| `root_management_group_name` | string | — | Root MG name (used as policy initiative display name prefix) |
| `mandatory_tags` | list(string) | `["Environment","ManagedBy","CostCentre","Owner"]` | Tags that must be present on all resources |
| `allowed_locations` | list(string) | `["uksouth","ukwest"]` | Permitted Azure regions |
| `allowed_vm_skus` | list(string) | 9 Standard D/E/F SKUs | VM SKUs that pass the allowed-skus policy |
| `tags` | map(string) | `{}` | Tags on the policy assignment |

## Outputs

| Name | Description |
|------|-------------|
| `governance_initiative_id` | Resource ID of the policy set (initiative) |
| `require_tags_policy_id` | Resource ID of the require-tags policy definition |
| `allowed_regions_policy_id` | Resource ID of the allowed-regions policy definition |
| `allowed_vm_skus_policy_id` | Resource ID of the allowed-VM-SKUs policy definition |
| `landing_zone_reader_role_id` | Resource ID of the Landing Zone Reader custom role |
| `vending_operator_role_id` | Resource ID of the Subscription Vending Operator custom role |
