# Security Module

A dedicated subscription solely for security tooling — completely separate from your platform management subscription. Giving security its own subscription means security logs never mix with operational logs, and your security team can work without touching anything operational.

Compliance frameworks like ISO 27001, SOC 2, and NIST 800-53 will ask for this kind of separation.

---

## What it deploys

**Microsoft Sentinel**
- Onboarded to a dedicated Log Analytics workspace (not the platform one)
- Data connectors: Entra ID, Defender for Cloud, Microsoft Defender ATP, Office 365, Threat Intelligence

**Defender for Cloud**
- Security contact with email + phone alerts
- Standard tier plans enabled for: VMs, Container Registry, Key Vault, Storage, SQL, ARM, DNS

**Monitoring & Alerts**
- Action Group wired to the security team's email addresses
- Activity log alerts for:
  - Azure Policy non-compliance events
  - Defender for Cloud security contact changes
  - Defender pricing tier modifications
  - NSG create/modify events

**Azure Update Manager**
- Weekly maintenance schedule: Critical and Security patches only
- Monthly maintenance schedule: all patch classifications
- Both schedules set to reboot only if required

**Other**
- Diagnostic settings pushing subscription activity logs (Administrative, Security, Alert, Policy, Recommendation) to the security Log Analytics workspace
- Network Watcher
- Monthly budget with 80% and 100% alerts

---

## Architecture

```
Security Subscription
└── rg-security-prod-001
    │
    ├── Log Analytics Workspace (security-dedicated)
    │   └── Microsoft Sentinel
    │       ├── Entra ID Connector
    │       ├── Defender for Cloud Connector
    │       ├── Microsoft Defender ATP Connector
    │       ├── Office 365 Connector
    │       └── Threat Intelligence Connector
    │
    ├── Defender for Cloud
    │   ├── VMs (Standard)
    │   ├── Container Registry (Standard)
    │   ├── Key Vault (Standard)
    │   ├── Storage (Standard)
    │   ├── SQL (Standard)
    │   ├── ARM (Standard)
    │   └── DNS (Standard)
    │
    ├── Action Group ──► security team email list
    │
    ├── Activity Log Alerts
    │   ├── Policy non-compliance
    │   ├── Security contact change
    │   ├── Defender pricing change
    │   └── NSG write
    │
    ├── Azure Update Manager
    │   ├── Critical/Security — weekly (Sunday 02:00 UTC)
    │   └── All patches — monthly (2nd Sunday 03:00 UTC)
    │
    └── Network Watcher
```

---

## When to use it

Deploy this right after the platform module whenever you need:
- A clean audit trail where security events are never co-mingled with operational logs
- Sentinel running without impacting the platform Log Analytics workspace's cost or retention
- A single pane for your security team to monitor across all subscriptions
- Compliance evidence that security monitoring is isolated

If you're running a small environment and don't need strict log separation, Sentinel can stay in the management subscription. For anything production or regulated, use this module.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `subscription_id` | Security subscription ID | required |
| `security_contact_email` | Primary email for Defender for Cloud | required |
| `security_alert_emails` | List of emails for Action Group | required |
| `security_team_object_ids` | AAD object IDs — get Security Reader + Sentinel Contributor | `[]` |
| `log_retention_in_days` | Sentinel workspace retention | `90` |
| `budget_amount` | Monthly spend threshold | `1000` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `security_log_analytics_workspace_id` | Pass to other modules that need to send logs to Sentinel |
| `security_action_group_id` | Reuse in landing zone modules for security alerting |
| `maintenance_configuration_critical_id` | Associate VMs to the weekly critical patch schedule |
| `maintenance_configuration_all_id` | Associate VMs to the monthly full patch schedule |
