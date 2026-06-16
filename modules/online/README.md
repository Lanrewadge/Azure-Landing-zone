# Online Module

For workloads that live entirely in Azure and talk to the internet or other cloud services — no on-premises connectivity needed. The VNet is intentionally **not peered to the hub**, so there is no path from this workload back to the corporate network.

Services communicate via Private Link and private endpoints. All public ingress goes through your own application layer (Azure Front Door, API Management, Application Gateway — whichever you deploy inside this subscription).

---

## What it deploys

**Networking**
- Isolated spoke VNet — no hub peering, no Route Table, no corporate route
- One NSG per subnet with `Deny-Inbound-Internet` rule baked in (your app exposes what it chooses via private endpoints or PaaS service policies, not open NSG rules)
- Application Security Groups (ASGs) for tier-level traffic control
- Private DNS Zone links — links platform-managed private DNS zones into this VNet so private endpoints resolve correctly
- Network Watcher

**Workload Infrastructure**
- Network resource group
- Workload resource group (where application resources live)
- Shared resource group (Key Vault, Recovery Vault, Managed Identity)

**Security & Identity**
- User Assigned Managed Identity
- Key Vault (network-locked, purge-protected, workload identity granted Secrets User)
- Recovery Services Vault with daily backup policy

**Monitoring & Alerts**
- Action Group wired to the team's email list
- Activity log alerts: resource group deletion, NSG write events
- Monthly budget with 80%/100% threshold alerts

**RBAC**
- Workload team: Owner on workload RG

---

## Architecture

```
Online Subscription
│
├── rg-{workload}-network-{env}-001
│   ├── vnet-{workload}-{env}-001  (ISOLATED — no hub peering)
│   │   └── subnets (each with NSG)
│   ├── NSG per subnet
│   │   └── Deny-Inbound-Internet (priority 100)
│   ├── Application Security Groups
│   ├── Private DNS Zone Links ──► Platform DNS Zones
│   │   (so private endpoints resolve inside this VNet)
│   └── Network Watcher
│
│   [No peering to hub — completely isolated from corporate network]
│
├── rg-{workload}-{env}-001
│   └── [application resources + private endpoints]
│       Private Endpoint ──► Key Vault
│       Private Endpoint ──► Storage / SQL / Service Bus / etc.
│
└── rg-{workload}-shared-{env}-001
    ├── User Assigned Managed Identity
    ├── Key Vault (network-locked, RBAC)
    ├── Recovery Services Vault + Backup Policy
    ├── Action Group ──► team emails
    ├── Alerts (RG delete, NSG write)
    └── Budget (80% / 100%)
```

---

## When to use it

Choose online when a workload:
- Is a public-facing API, web app, or SaaS product
- Only talks to other Azure PaaS services (Storage, SQL, Service Bus, etc.)
- Uses Private Link to consume shared services — it never needs a Layer-3 path to on-premises
- Is a cloud-native microservice architecture

Do **not** use online if the workload needs to reach on-premises resources, talk to other spokes over private IP, or be managed by an on-premises SCCM/SCOM. Use the [corp module](../corp/README.md) for that.

The lack of hub peering is a feature, not a gap. It limits blast radius — a compromised online workload cannot pivot into the corporate network.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `workload_name` | Short name used in all resource names | required |
| `environment` | Environment label (prod, nonprod, dev) | required |
| `subscription_id` | Target subscription ID | required |
| `tenant_id` | Azure AD tenant ID (for Key Vault) | required |
| `vnet_address_space` | Spoke VNet CIDR | required |
| `subnets` | List of subnet objects (supports service delegations) | required |
| `private_dns_zone_ids` | Resource IDs of platform Private DNS zones to link | `[]` |
| `asg_names` | ASG names to create | `[]` |
| `key_vault_allowed_subnet_names` | Subnet names allowed to reach Key Vault | `[]` |
| `alert_emails` | Emails for alerts and budget notifications | `[]` |
| `owner_object_ids` | AAD object IDs of the workload team | `[]` |
| `budget_amount` | Monthly spend threshold | `1000` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `vnet_id` | Isolated spoke VNet resource ID |
| `subnet_ids` | Map of subnet name → resource ID |
| `managed_identity_id` | Workload managed identity resource ID |
| `managed_identity_client_id` | Use in app configs |
| `key_vault_uri` | Key Vault endpoint URL |
| `recovery_services_vault_id` | Recovery vault resource ID |
| `action_group_id` | Action Group resource ID |
| `asg_ids` | Map of ASG name → resource ID |
