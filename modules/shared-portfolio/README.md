# Shared Portfolio Module

For when you have a group of related but independent applications that share one subscription. Rather than giving every application its own subscription (which adds management overhead when apps are small), this module carves the subscription into per-application resource groups — each one with its own RBAC, so teams only see what's theirs.

The whole portfolio shares one VNet connected to the hub, and one subscription-level budget that keeps the collective spend in check.

---

## What it deploys

**Networking**
- Corp-connected spoke VNet peered to the hub
- One NSG per subnet
- Route Table → Azure Firewall
- Hub peering

**Per-Application Resource Groups**
- One resource group per entry in `applications` map
- Each app RG tagged with its own metadata
- Per-app Owner RBAC — each team only controls their own RG

**Governance**
- Single subscription budget covering all apps combined
- 80% and 100% budget alerts to the portfolio owner

---

## Architecture

```
Shared Portfolio Subscription
│
├── rg-{portfolio}-network-{env}-001
│   ├── vnet-{portfolio}-{env}-001
│   │   └── subnets (one NSG + Route Table each)
│   ├── NSGs per subnet
│   ├── Route Table ──► Azure Firewall (0.0.0.0/0)
│   └── VNet Peering ◄──────────────► Hub VNet
│
├── rg-app-{app1}-{env}-001  ──► Team A: Owner
├── rg-app-{app2}-{env}-001  ──► Team B: Owner
├── rg-app-{app3}-{env}-001  ──► Team C: Owner
│   └── [each team deploys their own resources here]
│
└── Subscription Budget
    ├── 80%  alert ──► portfolio owner
    └── 100% alert ──► portfolio owner
```

---

## When to use it

Use shared-portfolio when:
- You have multiple small applications that belong to the same business domain or product group
- Each application is too small to justify its own subscription but still needs team-level isolation
- You want one network that all the apps share but don't want teams to step on each other's resources
- The combined spend of all apps fits reasonably within one subscription budget

Good examples:
- A suite of internal tools (HR self-service, asset tracking, expense portal)
- Microservices for a single product owned by different squads
- A group of departmental applications (Finance: payroll, reporting, reconciliation)

Don't use it if:
- Any single application in the portfolio has high compliance or regulatory requirements that demand subscription-level isolation
- The apps have wildly different cost profiles that make a shared budget meaningless
- App teams need to manage their own policies or custom roles — they can't do that at subscription scope here

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `portfolio_name` | Short name for the portfolio (used in shared resource names) | required |
| `environment` | Environment label | required |
| `subscription_id` | Portfolio subscription ID | required |
| `vnet_address_space` | Shared spoke VNet CIDR | required |
| `subnets` | List of subnet objects | required |
| `hub_vnet_resource_id` | Hub VNet resource ID for peering | required |
| `firewall_private_ip` | Hub firewall private IP for UDR | required |
| `applications` | Map of app name → `{ owner_object_ids, tags }` | required |
| `budget_amount` | Monthly budget covering all apps combined | `5000` |
| `budget_contact_email` | Portfolio owner email for budget alerts | required |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `vnet_id` | Portfolio spoke VNet resource ID |
| `subnet_ids` | Map of subnet name → resource ID |
| `app_resource_group_ids` | Map of app name → resource group resource ID |
