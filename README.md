# Azure Landing Zone — Terraform Modules

A complete set of Terraform modules that build out a production-ready Azure environment following the Microsoft Cloud Adoption Framework (CAF) landing zone architecture. Each module is a self-contained building block — deploy the ones that match your needs, leave out the ones you don't.

---

## How it fits together

```
Tenant Root
└── Enterprise Scale (root MG)
    ├── Platform              ← deploy this first, always
    │   ├── Management
    │   ├── Connectivity
    │   ├── Identity
    │   └── Security          ← new dedicated security sub
    └── Landing Zones
        ├── Corp              ← workloads that need on-prem connectivity
        ├── Online            ← internet-facing / cloud-native workloads
        ├── Local             ← local/sovereign workloads
        └── SAP               ← SAP workloads
    └── Sandbox               ← PoC and dev/test environments
```

---

## The modules

### `modules/platform`
**The foundation. Deploy this before anything else.**

Sets up the entire management group hierarchy, Azure Policy assignments, Defender for Cloud, Log Analytics, hub VNet with Azure Firewall, VPN and ExpressRoute gateways, Private DNS zones, DDoS Protection, and the DNS Private Resolver for split-horizon DNS.

Nothing else works without this. Run it once per organisation.

---

### `modules/security`
**A dedicated subscription just for security tooling.**

Deploys Microsoft Sentinel with data connectors (Entra ID, Defender, Office 365, Threat Intelligence), a separate Log Analytics workspace purely for security logs (kept isolated from platform management logs), Defender for Cloud plans, Action Groups for alerts, and Azure Update Manager maintenance schedules.

Use it when you want a clean separation between operational logs and security logs — which compliance frameworks like ISO 27001 and SOC 2 will ask for.

---

### `modules/identity`
**Where your domain controllers or Entra Domain Services live.**

Deploys the identity VNet, DC subnet with correct NSG rules for AD traffic (Kerberos, LDAP, RPC), a hub peering, Key Vault for storing DC secrets (DSRM passwords, certificates), a Recovery Services Vault with daily DC backups, and optionally spins up Windows Server VMs as DCs or enables Microsoft Entra Domain Services (PaaS).

Use it if any workload needs domain-join or Kerberos authentication. Skip it if you're going fully Entra ID (cloud-only identity).

---

### `modules/corp`
**For workloads that need to talk to on-premises or other spokes.**

Deploys a spoke VNet peered to the hub, an NSG per subnet, Application Security Groups, a Route Table that sends all traffic through Azure Firewall, a Key Vault, Recovery Services Vault, optional Container Registry, Network Watcher, a User Assigned Managed Identity, Action Group with alerts, and a budget.

Use it for: enterprise apps, APIs, databases, anything that needs Layer-3 IP connectivity back to on-premises or to other connected workloads.

---

### `modules/online`
**For internet-facing or fully cloud-native workloads — no on-prem connectivity.**

Same shape as corp (VNet, NSGs, ASGs, Key Vault, Recovery Vault, Managed Identity, Action Group, budget) but the VNet is **not peered to the hub**. Traffic in and out goes through Private Link and private endpoints. NSGs deny inbound internet by default.

Use it for: public APIs, web apps, SaaS products, microservices that only talk to other Azure services. If a workload doesn't need the corporate network, put it here — it's a smaller blast radius.

---

### `modules/tech-platform`
**Shared platform services built and operated by the platform team.**

Deploys infrastructure for AKS (private cluster with Calico network policy and user-defined routing), AVD (Azure Virtual Desktop), AVS (Azure VMware Solution), or ASE (App Service Environment). Supports either corp or online connectivity model.

Use it when a central platform team needs to offer a shared capability (like a Kubernetes cluster) across multiple application teams. App teams get Reader access; the platform team gets Contributor.

---

### `modules/shared-portfolio`
**Multiple applications sharing one subscription, each with their own resource group.**

Deploys a single corp-connected VNet with a hub peering, then creates one resource group per application listed in the config, with per-app RBAC so each team only sees their own resources. One subscription budget covers the whole portfolio.

Use it when you have a group of smaller related applications that don't each warrant their own subscription but still need isolation from each other at the resource group level.

---

### `modules/sandbox`
**A safe playground — isolated, time-boxed, budget-capped.**

Deploys a completely isolated VNet (no hub peering, no on-prem route), NSG that blocks inbound internet and outbound to RFC1918, a Network Watcher, Managed Identity, Action Group, and a budget with an end date matching the sandbox expiry. Owners get Contributor — not Owner — so they can't escalate their own permissions. Tags the resource group with an ExpiryDate.

Use it for: PoC work, MVPs, sprint demos, exploratory projects. The budget end date is the natural kill switch.

---

### `modules/shared-image-gallery`
**A library of approved, hardened VM images that every landing zone can pull from.**

Deploys an Azure Shared Image Gallery with four pre-defined image templates: Windows Server 2022 (full + Core), Ubuntu 22.04 LTS, and RHEL 9. All are defined with Trusted Launch and Gen 2. The platform team publishes images; landing zone subscriptions get read-only access to pull them.

Use it when you need to enforce that VMs are only deployed from a known-good baseline — CIS-hardened, with Azure Monitor Agent and Defender pre-baked. Required if you're working toward any security or compliance standard that mandates a golden image process.

---

## Quick decision guide

| Situation | Module to use |
|-----------|--------------|
| First deploy — nothing exists yet | `platform` |
| Need Sentinel + dedicated security logs | `security` |
| Workloads need domain-join or Kerberos | `identity` |
| App talks to on-prem or other VNets | `corp` |
| App is internet-facing, cloud-native only | `online` |
| Shared Kubernetes or AVD for multiple teams | `tech-platform` |
| Several small apps, one subscription | `shared-portfolio` |
| PoC, MVP, or short-lived dev environment | `sandbox` |
| Need to enforce hardened VM images | `shared-image-gallery` |
