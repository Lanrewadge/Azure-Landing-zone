# Shared Image Gallery Module

A central library of approved, hardened VM images that every landing zone can pull from. Instead of every team building their own VM from a base marketplace image and hoping they got the security configuration right, the platform team publishes a curated set of images here — and policy enforces that workloads only deploy from these approved sources.

This maps directly to the "Compliant Virtual Machine Templates" component (labelled G) in the ALZ architecture diagram.

---

## What it deploys

**Azure Shared Image Gallery**
- One gallery resource in a dedicated resource group

**Image Definitions** _(all Gen 2, Trusted Launch enabled, Accelerated Networking enabled)_

| Image | OS | Notes |
|-------|----|-------|
| `img-windows-server-2022` | Windows Server 2022 Datacenter | Full GUI, CIS-hardened baseline |
| `img-windows-server-2022-core` | Windows Server 2022 Core | No GUI, minimal attack surface |
| `img-ubuntu-2204` | Ubuntu 22.04 LTS | CIS Level 1 hardened |
| `img-rhel-9` | Red Hat Enterprise Linux 9 | CIS Level 1 hardened |

All images are expected to include Azure Monitor Agent and Microsoft Defender for Endpoint pre-installed as part of the image build pipeline (Packer or Azure Image Builder — outside scope of this module).

**RBAC**
- Platform team → Contributor on the gallery (they publish images)
- Landing zone subscription IDs → Reader on the gallery (they pull images)

**Policy Assignment**
- Assigns a built-in policy on the gallery that restricts VM deployments to only the approved image IDs listed in this gallery

---

## Architecture

```
Shared Image Gallery Subscription (or Management)
└── rg-shared-image-gallery-{env}-001
    └── Azure Shared Image Gallery
        │
        ├── img-windows-server-2022        (Gen2, Trusted Launch, CIS-hardened)
        ├── img-windows-server-2022-core   (Gen2, Trusted Launch, minimal footprint)
        ├── img-ubuntu-2204                (Gen2, Trusted Launch, CIS Level 1)
        └── img-rhel-9                     (Gen2, Trusted Launch, CIS Level 1)

Image build pipeline (outside this module):
  Azure Image Builder / Packer
    ├── Start from marketplace base
    ├── Apply CIS hardening scripts
    ├── Install Azure Monitor Agent
    ├── Install Defender for Endpoint
    └── Publish version to gallery ──► image definition above

RBAC:
  Platform Team  ──► Contributor  (build and publish images)
  Landing Zone A ──► Reader       (pull and deploy images)
  Landing Zone B ──► Reader       (pull and deploy images)
  Landing Zone N ──► Reader       (pull and deploy images)
```

---

## When to use it

Deploy this module when:
- You need to enforce that all VMs come from a known, audited baseline — not directly from the marketplace
- Your compliance framework (ISO 27001, CIS, NIST, PCI-DSS) requires a controlled image management process
- You want to pre-bake monitoring agents and security tooling so teams don't need to configure them per-VM
- You have multiple landing zone teams and want to avoid N separate "golden image" processes

You don't need this module for:
- Environments where only PaaS and serverless services are used (no VMs at all)
- Pure container workloads (use Container Registry instead)
- Early-stage exploration — start here once you're managing more than a handful of VMs

---

## Image build pipeline (recommended companion)

This module defines the image **definitions** (metadata). The actual image **versions** are published by a separate pipeline:

1. **Azure Image Builder** or **Packer** picks up a base marketplace image
2. Runs hardening scripts (CIS benchmarks, OS settings, firewall rules)
3. Installs Azure Monitor Agent and Defender for Endpoint
4. Runs Sysprep / generalisation
5. Publishes a versioned image to this gallery

Teams then reference the gallery image ID in their VM deployments instead of a marketplace URN.

---

## Key variables

| Variable | Description | Default |
|----------|-------------|---------|
| `gallery_name` | Alphanumeric name embedded in the gallery resource name (no hyphens) | required |
| `location` | Azure region for the gallery | required |
| `environment` | Environment label | `"prod"` |
| `platform_team_object_ids` | Platform team AAD object IDs — get Contributor | `[]` |
| `reader_subscription_ids` | Subscription IDs that can pull images — get Reader | `[]` |

---

## Key outputs

| Output | Description |
|--------|-------------|
| `gallery_id` | Shared Image Gallery resource ID |
| `gallery_name` | Gallery resource name |
| `image_ids` | Map of image name → resource ID (pass to VM deployments or policy) |
| `resource_group_name` | Gallery resource group name |
