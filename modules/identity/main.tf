# Identity Landing Zone Module
# Dedicated identity subscription: VNet, Domain Controllers (or Entra Domain Services),
# Recovery Services Vault, Key Vault, Network Watcher, hub VNet peering, Budget, RBAC

resource "azurerm_resource_group" "network" {
  name     = "rg-identity-network-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

resource "azurerm_resource_group" "identity" {
  name     = "rg-identity-${var.environment}-001"
  location = var.location
  tags     = var.tags
}

# ─── Virtual Network — region 1 ───

resource "azurerm_virtual_network" "identity" {
  name                = "vnet-identity-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = var.vnet_address_space
  dns_servers         = var.dns_servers
  tags                = var.tags
}

# NSG — DC subnet: allow AD traffic, deny internet inbound
resource "azurerm_network_security_group" "dc" {
  name                = "nsg-identity-dc-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags

  security_rule {
    name                       = "Allow-AD-Replication-OnPrem"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = var.on_premises_address_space
    destination_address_prefix = var.dc_subnet_prefix
  }

  security_rule {
    name                       = "Allow-LDAP-Kerberos-DNS-SMB"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["88", "389", "445", "464", "636", "3268", "3269", "53"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  security_rule {
    name                       = "Allow-LDAP-Kerberos-DNS-UDP"
    priority                   = 111
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_ranges    = ["88", "389", "464", "53"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  security_rule {
    name                       = "Allow-RPC-Dynamic"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "49152-65535"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  security_rule {
    name                       = "Deny-Internet-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

# Route Table — all DC traffic via Azure Firewall
resource "azurerm_route_table" "identity" {
  name                          = "rt-identity-${var.environment}-001"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.network.name
  bgp_route_propagation_enabled = false
  tags                          = var.tags

  route {
    name                   = "DefaultToFirewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }
}

# DC Subnet
resource "azurerm_subnet" "dc" {
  name                 = "snet-identity-dc-${var.environment}-001"
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.identity.name
  address_prefixes     = [var.dc_subnet_prefix]
}

resource "azurerm_subnet_network_security_group_association" "dc" {
  subnet_id                 = azurerm_subnet.dc.id
  network_security_group_id = azurerm_network_security_group.dc.id
}

resource "azurerm_subnet_route_table_association" "dc" {
  subnet_id      = azurerm_subnet.dc.id
  route_table_id = azurerm_route_table.identity.id
}

# ─── VNet Peering — identity spoke ↔ hub ───

resource "azurerm_virtual_network_peering" "identity_to_hub" {
  name                      = "peer-identity-to-hub"
  resource_group_name       = azurerm_resource_group.network.name
  virtual_network_name      = azurerm_virtual_network.identity.name
  remote_virtual_network_id = var.hub_vnet_resource_id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = var.use_hub_gateway
}

# ─── Network Watcher ───

resource "azurerm_network_watcher" "identity" {
  name                = "nw-identity-${var.location}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  tags                = var.tags
}

# ─── Key Vault — identity secrets (DSRM, DC certificates, join accounts) ───

resource "azurerm_key_vault" "identity" {
  name                       = "kv-identity-${var.environment}-001"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.identity.name
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  soft_delete_retention_days = 90
  enable_rbac_authorization  = true
  tags                       = var.tags

  network_acls {
    bypass                     = "AzureServices"
    default_action             = "Deny"
    virtual_network_subnet_ids = [azurerm_subnet.dc.id]
    ip_rules                   = var.key_vault_allowed_ip_rules
  }
}

# ─── Recovery Services Vault — DC backup ───

resource "azurerm_recovery_services_vault" "identity" {
  name                = "rsv-identity-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.identity.name
  sku                 = "Standard"
  soft_delete_enabled = true
  tags                = var.tags
}

resource "azurerm_backup_policy_vm" "dc" {
  name                = "bp-dc-daily-${var.environment}"
  resource_group_name = azurerm_resource_group.identity.name
  recovery_vault_name = azurerm_recovery_services_vault.identity.name

  backup {
    frequency = "Daily"
    time      = "02:00"
  }

  retention_daily { count = 30 }

  retention_weekly {
    count    = 12
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = 6
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }

  retention_yearly {
    count    = 1
    weekdays = ["Sunday"]
    weeks    = ["First"]
    months   = ["January"]
  }
}

# ─── Domain Controllers (Windows Server VMs) ───

resource "azurerm_network_interface" "dc" {
  count               = var.dc_count
  name                = "nic-dc${count.index + 1}-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.identity.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.dc.id
    private_ip_address_allocation = "Static"
    private_ip_address            = cidrhost(var.dc_subnet_prefix, count.index + 4)
  }
}

resource "azurerm_windows_virtual_machine" "dc" {
  count               = var.dc_count
  name                = "vm-dc${count.index + 1}-${var.environment}"
  resource_group_name = azurerm_resource_group.identity.name
  location            = var.location
  size                = var.dc_vm_size
  admin_username      = "azureadmin"
  admin_password      = var.dc_admin_password
  tags                = var.tags

  network_interface_ids = [azurerm_network_interface.dc[count.index].id]

  os_disk {
    name                 = "osdisk-dc${count.index + 1}-${var.environment}"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-Datacenter"
    version   = "latest"
  }

  patch_mode               = "AutomaticByPlatform"
  enable_automatic_updates = true

  identity {
    type = "SystemAssigned"
  }

  lifecycle {
    ignore_changes = [admin_password]
  }
}

# Enroll DCs in Azure Backup
resource "azurerm_backup_protected_vm" "dc" {
  count               = var.dc_count
  resource_group_name = azurerm_resource_group.identity.name
  recovery_vault_name = azurerm_recovery_services_vault.identity.name
  source_vm_id        = azurerm_windows_virtual_machine.dc[count.index].id
  backup_policy_id    = azurerm_backup_policy_vm.dc.id
}

# ─── Entra Domain Services (alternative to IaaS DCs) ───

resource "azurerm_active_directory_domain_service" "adds" {
  count               = var.deploy_adds ? 1 : 0
  name                = "adds-${var.environment}-001"
  location            = var.location
  resource_group_name = azurerm_resource_group.identity.name
  domain_name         = var.adds_domain_name
  sku                 = var.adds_sku
  tags                = var.tags

  initial_replica_set {
    subnet_id = azurerm_subnet.dc.id
  }

  notifications {
    notify_dc_admins     = true
    notify_global_admins = true
    additional_recipients = var.alert_emails
  }

  security {
    ntlm_v1_enabled         = false
    sync_kerberos_passwords = true
    sync_ntlm_passwords     = true
    sync_on_prem_passwords  = true
    tls_v1_enabled          = false
  }
}

# ─── Budget ───

resource "azurerm_consumption_budget_subscription" "this" {
  name            = "budget-identity-${var.environment}"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    contact_emails = var.alert_emails
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = var.alert_emails
  }
}

# ─── RBAC ───

resource "azurerm_role_assignment" "identity_contributor" {
  for_each             = toset(var.identity_team_object_ids)
  scope                = azurerm_resource_group.identity.id
  role_definition_name = "Contributor"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "identity_kv_admin" {
  for_each             = toset(var.identity_team_object_ids)
  scope                = azurerm_key_vault.identity.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}
