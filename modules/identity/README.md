# Identity Module

Where your domain identity infrastructure lives. This gives every workload that needs domain-join, Kerberos, or LDAP a stable, secured home — separate from workload subscriptions and never shared with the platform team's operational tools.

You have two options for what runs inside it:
- **IaaS DCs** — Windows Server 2022 VMs acting as traditional Active Directory Domain Controllers
- **Entra Domain Services** — Microsoft's managed PaaS equivalent (no VMs to patch)

Set `dc_count > 0` for IaaS DCs, or `deploy_adds = true` for Entra Domain Services. Don't enable both.

---

## What it deploys

**Networking**
- Identity VNet with a dedicated DC subnet
- NSG allowing AD-specific ports inbound (Kerberos 88, LDAP 389/636, DNS 53, SMB 445, GC 3268/3269, RPC dynamic 49152-65535)
- NSG denying all internet inbound
- Route Table sending all other traffic through the hub Azure Firewall
- VNet peering to the hub
- Network Watcher

**Secrets & Backup**
- Key Vault (RBAC-authorised, purge-protected, network-locked to DC subnet) for DSRM passwords and DC certificates
- Recovery Services Vault with a daily DC backup policy:
  - Daily snapshots retained 30 days
  - Weekly backups retained 12 weeks
  - Monthly backups retained 6 months
  - Yearly backups retained 1 year

**Domain Controllers (IaaS path)**
- Windows Server 2022 Datacenter VMs with static private IPs
- System-assigned managed identity on each VM
- Automatic VM guest patching enabled
- Each VM enrolled in the backup policy above

**Entra Domain Services (PaaS path)**
- Managed domain joined to the DC subnet
- Notifications wired to the alert email list
- Secure defaults: NTLM v1 disabled, TLS 1.0 disabled

**Governance**
- Identity team gets Contributor on identity RG + Key Vault Administrator on Key Vault
- Monthly budget with 80%/100% alerts

---

## Architecture

```
Identity Subscription
│
├── rg-identity-network-prod-001
│   ├── vnet-identity-prod-001
│   │   └── snet-identity-dc-prod-001
│   │       ├── NSG (AD ports: 88, 389, 445, 636, 3268, 53, RPC dynamic)
│   │       │   └── Deny-Internet-Inbound (priority 4096)
│   │       └── Route Table ──► Azure Firewall (0.0.0.0/0)
│   ├── VNet Peering ◄──────────────────────────► Hub VNet
│   └── Network Watcher
│
└── rg-identity-prod-001
    ├── Key Vault (network-locked, purge-protected)
    │
    ├── Recovery Services Vault
    │   └── Backup Policy (daily 02:00, 30d / 12w / 6m / 1y retention)
    │
    ├── [IaaS path]
    │   ├── vm-dc1-prod  (Windows Server 2022, static IP .4, system identity)
    │   ├── vm-dc2-prod  (Windows Server 2022, static IP .5, system identity)
    │   └── Backup Protected VMs
    │
    └── [PaaS path]
        └── Entra Domain Services (managed, NTLM v1 off, TLS 1.0 off)
```

---

## When to use it

Use this module if **any** workload in your environment needs:
- Domain-join for Windows VMs
- Kerberos or NTLM authentication
- LDAP directory lookups
- Group Policy (IaaS DCs only)
- Legacy authentication protocols that Entra ID alone doesn't support

Skip it entirely if you're running a fully cloud-native estate where every application uses Entra ID directly — workload identities, managed identities, and OAuth are enough.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `subscription_id` | Identity subscription ID | required |
| `tenant_id` | Azure AD tenant ID (for Key Vault) | required |
| `hub_vnet_resource_id` | Hub VNet resource ID (for peering) | required |
| `firewall_private_ip` | Hub firewall private IP (for UDR) | required |
| `dc_count` | Number of DC VMs to deploy (0 = skip IaaS DCs) | `2` |
| `dc_admin_password` | Local admin password for DC VMs | required if `dc_count > 0` |
| `deploy_adds` | Deploy Entra Domain Services instead of IaaS DCs | `false` |
| `adds_domain_name` | Domain name for Entra Domain Services | `"aadds.example.com"` |
| `alert_emails` | Emails for budget and backup alerts | required |
| `identity_team_object_ids` | AAD object IDs of the identity platform team | `[]` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `dc_private_ips` | List of DC VM private IPs — set these as `dns_servers` in spoke VNets |
| `vnet_id` | Identity VNet ID — used for hub-side peering resource |
| `key_vault_id` | Identity Key Vault resource ID |
| `recovery_services_vault_id` | Recovery vault resource ID |
