# Platform Module

The foundation of everything. This is the **first module you deploy** and the one that every other module depends on. You only run this once per organisation.

It wires up the full Azure management group hierarchy, assigns all the governance policies, and builds the hub network that all workload spokes connect to.

---

## What it deploys

**Management Groups**
- Enterprise Scale root MG and all child MGs (Platform, Landing Zones, Sandbox, Decommissioned)
- Security MG under Platform (for the dedicated security subscription)
- Local MG and SAP MG under Landing Zones

**Management Subscription**
- Log Analytics workspace (platform logs)
- Microsoft Sentinel (enabled on management LA)
- Automation Account (change tracking, inventory, update management)
- Defender for Cloud — full suite (servers, containers, Key Vault, SQL, storage, ARM, DNS, CSPM)

**Connectivity Subscription**
- Hub VNet
- Azure Firewall (zone-redundant, Standard tier, DNS proxy enabled, threat intelligence mode = Deny)
- VPN Gateway (VpnGw2AZ) + ExpressRoute Gateway (ErGw1AZ)
- DDoS Protection Standard plan
- Private DNS zones linked to hub and spokes
- DNS Private Resolver (inbound + outbound endpoints, forwarding ruleset for on-premises domains)

**Identity Subscription**
- Policy assignments: deny public IPs, deny RDP from internet, deny subnets without NSG, deploy backup on VMs

**Governance**
- All ALZ built-in policy set definitions assigned at the appropriate MG scopes
- Diagnostic settings pushing to Log Analytics

---

## Architecture

```
Tenant Root Management Group
└── Enterprise Scale (root_id = "alz")
    │
    ├── Platform
    │   ├── Management Subscription
    │   │   ├── Log Analytics Workspace
    │   │   ├── Microsoft Sentinel
    │   │   ├── Automation Account
    │   │   └── Defender for Cloud (full suite)
    │   │
    │   ├── Connectivity Subscription
    │   │   ├── Hub VNet
    │   │   │   ├── AzureFirewallSubnet ──► Azure Firewall (zone-redundant)
    │   │   │   └── GatewaySubnet ──────► VPN + ExpressRoute Gateways
    │   │   ├── Private DNS Zones
    │   │   ├── DDoS Protection Plan
    │   │   └── DNS Private Resolver
    │   │       ├── Inbound Endpoint (Azure → on-prem resolution)
    │   │       └── Outbound Endpoint (conditional forwarding)
    │   │
    │   ├── Identity Subscription (policies only — use identity module for resources)
    │   └── Security Subscription (use security module for resources)
    │
    ├── Landing Zones
    │   ├── Corp MG
    │   ├── Online MG
    │   ├── Local MG
    │   └── SAP MG
    │
    ├── Sandbox MG
    └── Decommissioned MG
```

---

## When to use it

Always — and before everything else. This is your control plane. Without it there are no management groups, no policies, and no hub network for spoke VNets to peer to.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `tenant_id` | Azure AD tenant ID | required |
| `root_id` | Prefix for all management group IDs | `"alz"` |
| `subscription_id_management` | Management subscription ID | required |
| `subscription_id_connectivity` | Connectivity subscription ID | required |
| `subscription_id_identity` | Identity subscription ID | required |
| `subscription_id_security` | Security subscription ID (optional) | `""` |
| `hub_address_space` | Hub VNet address space | `["10.0.0.0/16"]` |
| `enable_ddos_protection` | Deploy DDoS Protection Standard | `true` |
| `dns_forwarding_rules` | Map of on-prem domain → DNS server for conditional forwarding | `{}` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `management_group_ids` | All MG resource IDs |
| `policy_assignment_ids` | All policy assignment IDs |
| `dns_resolver_inbound_endpoint_ip` | IP to set as custom DNS on spoke VNets |
| `dns_forwarding_ruleset_id` | Link this to spoke VNets to apply conditional forwarding |
