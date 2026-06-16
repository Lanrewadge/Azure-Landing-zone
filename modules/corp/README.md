# Corp Module

For workloads that need to communicate with on-premises systems, other connected spokes, or internal services. The spoke VNet is peered to the hub, and a Route Table forces all outbound traffic through Azure Firewall — so the network team always has visibility and control.

Think of this as your standard enterprise workload pattern: connected, monitored, policy-governed.

---

## What it deploys

**Networking**
- Spoke VNet peered to the hub VNet
- One NSG per subnet
- Application Security Groups (ASGs) for fine-grained traffic rules between tiers
- Route Table with a default route (`0.0.0.0/0`) pointing to Azure Firewall
- Network Watcher

**Workload Infrastructure**
- Network resource group (VNet, NSG, Route Table, ASGs)
- Workload resource group (where application resources live)
- Shared resource group (Key Vault, Recovery Vault, ACR, Managed Identity)

**Security & Identity**
- User Assigned Managed Identity (no passwords in code — workloads authenticate via this identity)
- Key Vault (network-locked, purge-protected, workload identity granted Secrets User)
- Recovery Services Vault with daily VM backup policy (30d / 12w / 6m retention)
- Container Registry (optional, private network access only)
- Container Insights Log Analytics solution (optional)

**Monitoring & Alerts**
- Action Group wired to the team's email list
- Activity log alerts: resource group deletion, NSG write events
- Monthly budget with 80%/100% threshold alerts

**RBAC**
- Workload team: Owner on workload RG, Network Contributor on network RG

---

## Architecture

```
Corp Subscription
│
├── rg-{workload}-network-{env}-001
│   ├── vnet-{workload}-{env}-001
│   │   └── subnets (one NSG + Route Table each)
│   ├── NSG per subnet
│   ├── Application Security Groups (web / app / db tiers)
│   ├── Route Table ──► Azure Firewall (0.0.0.0/0)
│   └── Network Watcher
│   │
│   VNet Peering ◄──────────────────────────────► Hub VNet
│                                                   │
│                                              Azure Firewall
│                                             (inspects all traffic)
├── rg-{workload}-{env}-001
│   └── [your application resources here]
│
└── rg-{workload}-shared-{env}-001
    ├── User Assigned Managed Identity
    ├── Key Vault (network-locked, RBAC)
    ├── Recovery Services Vault + Backup Policy
    ├── Container Registry (optional, public access off)
    ├── Action Group ──► team emails
    ├── Alerts (RG delete, NSG write)
    └── Budget (80% / 100%)
```

---

## When to use it

Choose corp when a workload:
- Needs to reach on-premises databases, file shares, or APIs via ExpressRoute or VPN
- Needs to talk to other internal Azure services in connected spokes
- Is subject to network inspection and logging by a central firewall
- Is an enterprise application (ERP, CRM, internal APIs, backend services)

Do **not** use corp for internet-facing workloads that don't need the corporate network — use the [online module](../online/README.md) instead. Unnecessarily connecting a public workload to the hub increases blast radius.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `workload_name` | Short name used in all resource names | required |
| `environment` | Environment label (prod, nonprod, dev) | required |
| `subscription_id` | Target subscription ID | required |
| `tenant_id` | Azure AD tenant ID (for Key Vault) | required |
| `vnet_address_space` | Spoke VNet CIDR | required |
| `subnets` | List of `{ name, address_prefixes }` objects | required |
| `hub_vnet_resource_id` | Hub VNet resource ID for peering | required |
| `firewall_private_ip` | Hub firewall private IP for UDR | required |
| `asg_names` | ASG names to create (e.g. `["web","app","db"]`) | `[]` |
| `enable_container_registry` | Deploy an Azure Container Registry | `false` |
| `alert_emails` | Emails for alerts and budget notifications | `[]` |
| `owner_object_ids` | AAD object IDs of the workload team | `[]` |
| `budget_amount` | Monthly spend threshold | `1000` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `vnet_id` | Spoke VNet resource ID |
| `subnet_ids` | Map of subnet name → resource ID |
| `managed_identity_id` | Workload managed identity resource ID |
| `managed_identity_client_id` | Use in app configs (AKS, App Service, etc.) |
| `key_vault_uri` | Key Vault endpoint URL |
| `recovery_services_vault_id` | Recovery vault resource ID |
| `container_registry_login_server` | ACR login URL (null if not enabled) |
| `action_group_id` | Action Group resource ID |
| `asg_ids` | Map of ASG name → resource ID |
