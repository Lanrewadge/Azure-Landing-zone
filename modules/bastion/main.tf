# Bastion Module
# Azure Bastion provides secure RDP/SSH to VMs without exposing public IPs or opening
# inbound ports. Deployed into the hub VNet's AzureBastionSubnet.

resource "azurerm_resource_group" "bastion" {
  name     = "rg-bastion-${var.location}-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# ── Public IP for Bastion ─────────────────────────────────────────────────────
resource "azurerm_public_ip" "bastion" {
  name                = "pip-bastion-${var.location}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.bastion.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = var.tags
}

# ── AzureBastionSubnet in hub VNet ────────────────────────────────────────────
# Must be named exactly "AzureBastionSubnet" — Azure requirement.
resource "azurerm_subnet" "bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = var.hub_vnet_resource_group_name
  virtual_network_name = var.hub_vnet_name
  address_prefixes     = [var.bastion_subnet_prefix]
}

# NSG for Bastion subnet — Microsoft-required rules
resource "azurerm_network_security_group" "bastion" {
  name                = "nsg-AzureBastionSubnet-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.bastion.name
  tags                = var.tags

  # Inbound — allow HTTPS from internet (Bastion portal access)
  security_rule {
    name                       = "Allow-HTTPS-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  # Inbound — allow Gateway Manager (health probes)
  security_rule {
    name                       = "Allow-GatewayManager-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "GatewayManager"
    destination_address_prefix = "*"
  }

  # Inbound — allow Azure Load Balancer health probes
  security_rule {
    name                       = "Allow-AzureLoadBalancer-Inbound"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  # Inbound — allow Bastion host communication
  security_rule {
    name                       = "Allow-BastionHostComm-Inbound"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["8080", "5701"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  # Outbound — allow RDP/SSH to VMs in the VNet
  security_rule {
    name                       = "Allow-RDP-SSH-Outbound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["22", "3389"]
    source_address_prefix      = "*"
    destination_address_prefix = "VirtualNetwork"
  }

  # Outbound — allow Azure infrastructure traffic
  security_rule {
    name                       = "Allow-AzureCloud-Outbound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "AzureCloud"
  }

  # Outbound — allow Bastion host communication
  security_rule {
    name                       = "Allow-BastionHostComm-Outbound"
    priority                   = 120
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["8080", "5701"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  # Outbound — allow session information to internet
  security_rule {
    name                       = "Allow-SessionInformation-Outbound"
    priority                   = 130
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

resource "azurerm_subnet_network_security_group_association" "bastion" {
  subnet_id                 = azurerm_subnet.bastion.id
  network_security_group_id = azurerm_network_security_group.bastion.id
}

# ── Azure Bastion Host ─────────────────────────────────────────────────────────
resource "azurerm_bastion_host" "this" {
  name                = "bas-hub-${var.location}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.bastion.name
  sku                 = var.bastion_sku
  tags                = var.tags

  ip_configuration {
    name                 = "ipconfig1"
    subnet_id            = azurerm_subnet.bastion.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }

  # Standard/Premium SKU features
  copy_paste_enabled     = var.bastion_sku != "Basic"
  file_copy_enabled      = var.bastion_sku == "Standard" || var.bastion_sku == "Premium"
  tunneling_enabled      = var.bastion_sku == "Standard" || var.bastion_sku == "Premium"
  shareable_link_enabled = var.bastion_sku == "Standard" || var.bastion_sku == "Premium"
  ip_connect_enabled     = var.bastion_sku == "Standard" || var.bastion_sku == "Premium"
}

# ── Diagnostic settings ────────────────────────────────────────────────────────
resource "azurerm_monitor_diagnostic_setting" "bastion" {
  name                       = "diag-bastion-to-law"
  target_resource_id         = azurerm_bastion_host.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "BastionAuditLogs" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
