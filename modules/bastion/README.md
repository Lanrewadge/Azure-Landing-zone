# Module: bastion

Deploys Azure Bastion into the hub virtual network, giving your team secure browser-based RDP and SSH access to VMs — without exposing any public IPs on those VMs and without needing a VPN client.

## When to use it

Wire this up once your hub VNet (deployed by the platform module) is live and you need operations teams to reach Windows or Linux VMs securely. Choose the SKU that matches your operational needs: Basic for simple RDP/SSH, Standard for file copy and tunnelling, Premium for session recording.

## What it deploys

- **AzureBastionSubnet** — the dedicated /26 (minimum) subnet Bastion requires; cannot be renamed
- **Public IP** — Standard/Static, zone-redundant (zones 1-2-3) for resilience
- **NSG with all 7 Microsoft-required rules** — inbound: HTTPS from internet, GatewayManager, AzureLoadBalancer, Bastion host comms; outbound: RDP/SSH to VNet, AzureCloud, Bastion host comms, session info
- **Azure Bastion Host** — SKU-conditional features (copy-paste, file copy, IP connect, shareable link, tunnelling)
- **Diagnostic settings** → Log Analytics workspace (BastionAuditLogs)

## ASCII architecture

```
 Internet
    │  HTTPS :443
    ▼
 ┌──────────────────────────────────────────────┐
 │  Hub VNet                                    │
 │                                              │
 │  ┌──────────────────────┐                    │
 │  │  AzureBastionSubnet  │◄── Public IP       │
 │  │  (min /26)           │    (Static/Std)    │
 │  │                      │                    │
 │  │  Azure Bastion Host  │──► RDP/SSH ──────► VM (no PIP)
 │  │  (Basic/Std/Premium) │    via private IP  │
 │  │                      │                    │
 │  │  NSG (7 rules)       │                    │
 │  └──────────────────────┘                    │
 │                                              │
 │  [All Bastion audit logs → Log Analytics]   │
 └──────────────────────────────────────────────┘
```

## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `location` | string | — | Azure region |
| `environment` | string | — | Environment label (prod/nonprod/dev) |
| `hub_vnet_name` | string | — | Name of the hub VNet to attach to |
| `hub_vnet_resource_group_name` | string | — | Resource group containing the hub VNet |
| `bastion_subnet_prefix` | string | `10.0.3.0/26` | CIDR for AzureBastionSubnet (min /26) |
| `bastion_sku` | string | `Standard` | Bastion SKU: Basic, Standard, or Premium |
| `log_analytics_workspace_id` | string | — | Workspace for diagnostic logs |
| `tags` | map(string) | `{}` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `bastion_id` | Resource ID of the Bastion host |
| `bastion_name` | Name of the Bastion host |
| `bastion_public_ip` | Public IP address |
| `bastion_subnet_id` | Resource ID of AzureBastionSubnet |
| `resource_group_name` | Resource group containing Bastion resources |
