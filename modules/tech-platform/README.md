# Tech Platform Module

For when a central platform team builds and operates a shared technology capability that multiple application teams consume. Instead of every team managing their own Kubernetes cluster, virtual desktop environment, or App Service Environment, one platform team runs it centrally and grants access to the teams that need it.

Supports four platform types: **AKS** (Kubernetes), **AVD** (Azure Virtual Desktop), **AVS** (Azure VMware Solution), and **ASE** (App Service Environment).

---

## What it deploys

**Networking**
- Spoke VNet — connectivity style determined by `connectivity_type` (`corp` = peered to hub, `online` = isolated)
- NSG per subnet
- Route Table → Azure Firewall (corp mode only)
- Network Watcher

**Resource Groups**
- Network RG (VNet, NSGs, Route Table)
- Platform RG (the platform service itself)
- Node RG (AKS only — where Kubernetes node VMs land)

**Platform Service** _(selected by `platform_type`)_

**AKS (Kubernetes)**
- Private cluster (API server not exposed publicly)
- System node pool (OS disk: 128 GB Premium SSD)
- User node pool
- Calico network policy
- `userDefinedRouting` outbound type (traffic goes through hub Firewall, not a managed NAT)
- SystemAssigned cluster identity
- OIDC issuer + Workload Identity enabled

**AVD (Azure Virtual Desktop)**
- Host pool (pooled or personal)
- Application group
- Workspace

**AVS (Azure VMware Solution)**
- Private cloud resource

**ASE (App Service Environment)**
- App Service Environment v3

**RBAC**
- Platform team: Contributor on the platform RG (they manage the platform)
- Application teams: Reader on the platform RG (they consume the platform, can't change it)

---

## Architecture

```
Tech-Platform Subscription
│
├── rg-{name}-network-{env}-001
│   ├── vnet-{name}-{env}-001
│   │   └── subnets (one NSG each)
│   ├── NSG per subnet
│   ├── Route Table ──► Azure Firewall  [corp mode only]
│   └── Network Watcher
│   │
│   VNet Peering ──► Hub VNet  [corp mode only]
│
├── rg-{name}-{env}-001  (platform RG)
│   │
│   ├── [platform_type = aks]
│   │   └── AKS Private Cluster
│   │       ├── System node pool
│   │       ├── User node pool
│   │       ├── Calico network policy
│   │       ├── userDefinedRouting (egress via Firewall)
│   │       └── OIDC + Workload Identity enabled
│   │
│   ├── [platform_type = avd]
│   │   ├── Host Pool
│   │   ├── Application Group
│   │   └── Workspace
│   │
│   ├── [platform_type = avs]
│   │   └── Private Cloud
│   │
│   └── [platform_type = ase]
│       └── App Service Environment v3
│
└── rg-{name}-nodes-{env}-001  [AKS only]
    └── Kubernetes node VMs (managed by AKS)

RBAC:
  Platform Team → Contributor (on platform RG)
  App Teams     → Reader      (on platform RG)
```

---

## When to use it

Use tech-platform when:
- A central team operates a shared service (a Kubernetes cluster, a VDI pool, a VMware private cloud) on behalf of multiple application teams
- You want cost consolidation — one large AKS cluster is cheaper than 10 small ones
- You need centralised expertise — not every team needs to know how to manage Kubernetes
- Application teams need access to the platform without being able to modify it

Each platform type suits a different use case:
| Type | Use when... |
|------|-------------|
| `aks` | Containerised applications, microservices, DevOps teams |
| `avd` | Remote workforce, BYOD, regulated environments needing managed desktops |
| `avs` | Migrating VMware workloads to Azure without re-platforming |
| `ase` | .NET or Windows apps needing App Service in a fully isolated environment |

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `platform_name` | Short name for this platform (used in resource names) | required |
| `platform_type` | `aks`, `avd`, `avs`, or `ase` | required |
| `connectivity_type` | `corp` (hub-peered) or `online` (isolated) | required |
| `environment` | Environment label | required |
| `subscription_id` | Target subscription ID | required |
| `vnet_address_space` | Spoke VNet CIDR | required |
| `hub_vnet_resource_id` | Hub VNet ID (corp mode only) | `""` |
| `firewall_private_ip` | Firewall private IP (corp mode only) | `""` |
| `platform_team_object_ids` | Platform team AAD object IDs — get Contributor | `[]` |
| `app_team_object_ids` | App team AAD object IDs — get Reader | `[]` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `vnet_id` | Platform spoke VNet resource ID |
| `subnet_ids` | Map of subnet name → resource ID |
| `platform_rg_name` | Platform resource group name |
| `aks_cluster_id` | AKS cluster resource ID (null if not AKS) |
| `aks_kube_config` | Raw kubeconfig for the AKS cluster (sensitive) |
