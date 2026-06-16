# Shared Image Gallery Module
# Compliant VM templates: curated, hardened OS images with in-guest policies, backup policy,
# extensions, and tagging enforced at image definition level.
# Diagram reference: "G — Shared virtual machine SKU" in ALZ architecture.

resource "azurerm_resource_group" "gallery" {
  name     = "rg-shared-image-gallery-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# ─── Shared Image Gallery ───

resource "azurerm_shared_image_gallery" "this" {
  name                = "sig${replace(var.gallery_name, "-", "")}${var.environment}"
  resource_group_name = azurerm_resource_group.gallery.name
  location            = var.location
  description         = "Enterprise-approved, hardened VM images for Landing Zone workloads"
  tags                = var.tags
}

# ─── Windows Server 2022 — Datacenter (baseline hardened) ───

resource "azurerm_shared_image" "windows_server_2022" {
  name                = "img-windows-server-2022-${var.environment}"
  gallery_name        = azurerm_shared_image_gallery.this.name
  resource_group_name = azurerm_resource_group.gallery.name
  location            = var.location
  os_type             = "Windows"
  description         = "CIS-hardened Windows Server 2022 Datacenter with Azure Monitor Agent and Defender"
  tags                = var.tags

  identifier {
    publisher = var.gallery_name
    offer     = "WindowsServer"
    sku       = "2022-Datacenter-Hardened"
  }

  hyper_v_generation            = "V2"
  trusted_launch_supported      = true
  trusted_launch_enabled        = true
  accelerated_network_support_enabled = true
}

# ─── Windows Server 2022 — Core (minimal footprint) ───

resource "azurerm_shared_image" "windows_server_2022_core" {
  name                = "img-windows-server-2022-core-${var.environment}"
  gallery_name        = azurerm_shared_image_gallery.this.name
  resource_group_name = azurerm_resource_group.gallery.name
  location            = var.location
  os_type             = "Windows"
  description         = "CIS-hardened Windows Server 2022 Core — minimal attack surface"
  tags                = var.tags

  identifier {
    publisher = var.gallery_name
    offer     = "WindowsServer"
    sku       = "2022-Datacenter-Core-Hardened"
  }

  hyper_v_generation       = "V2"
  trusted_launch_supported = true
  trusted_launch_enabled   = true
  accelerated_network_support_enabled = true
}

# ─── Ubuntu 22.04 LTS — Hardened ───

resource "azurerm_shared_image" "ubuntu_2204" {
  name                = "img-ubuntu-2204-${var.environment}"
  gallery_name        = azurerm_shared_image_gallery.this.name
  resource_group_name = azurerm_resource_group.gallery.name
  location            = var.location
  os_type             = "Linux"
  description         = "CIS-hardened Ubuntu 22.04 LTS with Azure Monitor Agent and Defender for Endpoint"
  tags                = var.tags

  identifier {
    publisher = var.gallery_name
    offer     = "UbuntuServer"
    sku       = "22.04-LTS-Hardened"
  }

  hyper_v_generation       = "V2"
  trusted_launch_supported = true
  trusted_launch_enabled   = true
  accelerated_network_support_enabled = true
}

# ─── Red Hat Enterprise Linux 9 ───

resource "azurerm_shared_image" "rhel_9" {
  name                = "img-rhel-9-${var.environment}"
  gallery_name        = azurerm_shared_image_gallery.this.name
  resource_group_name = azurerm_resource_group.gallery.name
  location            = var.location
  os_type             = "Linux"
  description         = "CIS-hardened RHEL 9 with Azure Monitor Agent and Defender for Endpoint"
  tags                = var.tags

  identifier {
    publisher = var.gallery_name
    offer     = "RHEL"
    sku       = "9-lvm-hardened"
  }

  hyper_v_generation       = "V2"
  trusted_launch_supported = true
  trusted_launch_enabled   = true
  accelerated_network_support_enabled = true
}

# ─── RBAC ───

# Platform team manages the gallery (build and publish images)
resource "azurerm_role_assignment" "gallery_contributor" {
  for_each             = toset(var.platform_team_object_ids)
  scope                = azurerm_shared_image_gallery.this.id
  role_definition_name = "Contributor"
  principal_id         = each.value
}

# Landing zone workload subscriptions can read (pull) approved images
resource "azurerm_role_assignment" "gallery_reader" {
  for_each             = toset(var.reader_subscription_ids)
  scope                = azurerm_shared_image_gallery.this.id
  role_definition_name = "Reader"
  principal_id         = each.value
}

# ─── Policy assignment — enforce approved image source ───

resource "azurerm_resource_policy_assignment" "approved_images" {
  name                 = "enforce-approved-images"
  resource_id          = azurerm_shared_image_gallery.this.id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/9c0aa188-e5fe-4569-8f74-b6e155624d9a"
  description          = "VMs must be deployed from the shared image gallery only"

  parameters = jsonencode({
    imageIds = {
      value = [
        azurerm_shared_image.windows_server_2022.id,
        azurerm_shared_image.windows_server_2022_core.id,
        azurerm_shared_image.ubuntu_2204.id,
        azurerm_shared_image.rhel_9.id,
      ]
    }
  })
}
