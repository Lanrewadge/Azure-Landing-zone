# Sandbox Module

A safe, self-contained playground. Built for PoC work, MVPs, sprint demos, and short-lived experiments where teams need freedom to try things without the risk of accidentally touching production or the corporate network.

Everything here is time-boxed and spend-capped. When the budget runs out or the expiry date hits, the sandbox naturally draws attention for cleanup.

---

## What it deploys

**Networking**
- Isolated VNet — **no hub peering**, **no route to on-premises**
- Single subnet
- NSG with two hard rules:
  - `Deny-Inbound-Internet` (priority 4096) — nothing comes in from the internet by default
  - `Deny-Outbound-OnPrem` (priority 4095) — blocks outbound to `10.0.0.0/8` (RFC1918 / on-prem ranges)
- Network Watcher

**Identity**
- User Assigned Managed Identity — so workloads can authenticate to Azure services without storing passwords

**Monitoring & Budget**
- Action Group wired to the sandbox owner's email
- Activity log alert on resource group deletion
- Time-boxed budget with `end_date` set to `expiry_date`:
  - 50% threshold alert
  - 100% threshold alert

**RBAC**
- Sandbox owner(s) get **Contributor** — not Owner. This prevents them from granting themselves or anyone else elevated permissions inside the sandbox.

**Tagging**
- Resource group is tagged with `ExpiryDate = var.expiry_date` so it's easy to find expired sandboxes in the portal or via Azure Resource Graph queries.

---

## Architecture

```
Sandbox Subscription
└── rg-sandbox-{name}-001  [tag: ExpiryDate = YYYY-MM-DD]
    │
    ├── vnet-sandbox-{name}-001  (ISOLATED)
    │   └── snet-sandbox-{name}-001
    │       └── nsg-sandbox-{name}-001
    │           ├── Deny-Inbound-Internet   (priority 4096)
    │           └── Deny-Outbound-OnPrem    (priority 4095, blocks 10.0.0.0/8)
    │
    ├── Network Watcher
    │
    ├── User Assigned Managed Identity
    │
    ├── Action Group ──► owner email
    │
    ├── Activity Log Alert (RG delete)
    │
    └── Budget (time-boxed to ExpiryDate)
        ├── 50% alert ──► owner email
        └── 100% alert ──► owner email

[No peering to hub — no path to corporate network or other spokes]
```

---

## When to use it

Use sandbox for:
- Proof of concept work before a formal architecture decision
- Developer environments where the team needs Contributor without going through change management every time
- Sprint demos, hackathons, innovation days
- Short-lived load testing or benchmarking rigs
- New-joiner onboarding environments

The key signal to use sandbox is: **this work is temporary and exploratory**. If the workload has a production lifecycle, use [corp](../corp/README.md) or [online](../online/README.md) instead.

Set `expiry_date` to a realistic date — if the work becomes permanent, migrate it to the right landing zone rather than extending the sandbox.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `sandbox_name` | Short name for this sandbox (team or project name) | required |
| `subscription_id` | Sandbox subscription ID | required |
| `location` | Azure region | required |
| `expiry_date` | Sandbox expiry date in `YYYY-MM-DD` format | required |
| `owner_object_ids` | AAD object IDs — get Contributor (not Owner) | required |
| `owner_email` | Email for budget and delete alerts | required |
| `budget_limit` | Monthly spend cap before 100% alert fires | `500` |
| `vnet_address_space` | Sandbox VNet CIDR | `["192.168.0.0/24"]` |
| `subnet_address_prefixes` | Sandbox subnet CIDR | `["192.168.0.0/26"]` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `resource_group_id` | Sandbox RG resource ID |
| `vnet_id` | Sandbox VNet resource ID |
| `subnet_id` | Sandbox subnet resource ID |
| `managed_identity_id` | Sandbox managed identity resource ID |
| `managed_identity_client_id` | Client ID for app authentication |
| `action_group_id` | Action Group resource ID |
