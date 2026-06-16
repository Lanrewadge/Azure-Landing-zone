# Module: connectivity

Deploys advanced connectivity resources that sit alongside the hub managed by the CAF enterprise-scale module — specifically ExpressRoute circuits, site-to-site VPN connections, and Azure Front Door with WAF. All three features are optional and independently toggleable.

## When to use it

Use this module when you need connectivity beyond what the CAF hub provisions out of the box:

- **ExpressRoute** — you have a dedicated private circuit from a provider (BT, Equinix, Megaport, etc.) into Azure
- **VPN S2S** — you have on-premises sites or partner networks to connect over IPsec tunnels
- **Front Door + WAF** — you have internet-facing applications that need global load balancing, SSL offload, and a managed WAF policy

The module is commented out in the root main.tf by default. Uncomment and configure it once you know which of these you need.

## What it deploys

- **ExpressRoute circuit** — with configurable provider, peering location, bandwidth, and SKU; auto-generates a service key; creates an authorisation and connects to your existing ER gateway
- **VPN site-to-site connections** — one `azurerm_local_network_gateway` + `azurerm_virtual_network_gateway_connection` per entry in `vpn_sites`; IKEv2 with AES256/SHA256/DHGroup14/PFS14 by default
- **Azure Front Door (CDN profile)** — with endpoints, origin groups, Microsoft DefaultRuleSet 2.1, and BotManager 1.1 WAF policy; supports Detection or Prevention mode

## ASCII architecture

```
 On-premises / Provider
    │
    ├── ExpressRoute ──────────────────────────► ER Gateway (hub)
    │   (private dedicated circuit)
    │
    ├── VPN S2S (per site) ────────────────────► VPN Gateway (hub)
    │   IKEv2 / AES256 / DHGroup14
    │
 Internet users
    │
    └── Azure Front Door ───────────────────────► Origin group(s)
        ├── WAF: DefaultRuleSet 2.1              (your app backends)
        └── WAF: BotManager 1.1
```

## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `location` | string | — | Azure region for connectivity resources |
| `environment` | string | — | Environment label |
| `connectivity_resource_group_name` | string | — | RG where resources are created |
| `deploy_expressroute` | bool | `false` | Create the ExpressRoute circuit and connection |
| `circuit_name` | string | `""` | ExpressRoute circuit name |
| `er_service_provider` | string | `""` | Provider name (e.g. Equinix) |
| `er_peering_location` | string | `""` | Peering location (e.g. London) |
| `er_bandwidth_in_mbps` | number | `1000` | Circuit bandwidth |
| `er_sku_tier` / `er_sku_family` | string | `Standard/MeteredData` | ExpressRoute SKU |
| `expressroute_gateway_id` | string | `""` | Resource ID of the ER gateway in the hub |
| `vpn_gateway_id` | string | `""` | Resource ID of the VPN gateway in the hub |
| `vpn_sites` | map(object) | `{}` | Map of VPN site configs (sensitive) |
| `deploy_front_door` | bool | `false` | Create the Front Door profile and WAF |
| `front_door_name` | string | `""` | Front Door profile name |
| `front_door_sku` | string | `Standard_AzureFrontDoor` | Premium for WAF custom rules |
| `front_door_endpoints` | map(object) | `{}` | Endpoint definitions |
| `front_door_origin_groups` | map(object) | `{}` | Origin group definitions |
| `waf_mode` | string | `Prevention` | Detection or Prevention |
| `tags` | map(string) | `{}` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `expressroute_circuit_id` | Resource ID of the ExpressRoute circuit |
| `expressroute_service_key` | Service key to hand to your circuit provider (sensitive) |
| `vpn_connection_ids` | Map of site name → VPN connection resource IDs |
| `front_door_id` | Resource ID of the Front Door profile |
| `front_door_endpoint_hostnames` | Map of endpoint name → generated hostname |
| `waf_policy_id` | Resource ID of the WAF policy |
