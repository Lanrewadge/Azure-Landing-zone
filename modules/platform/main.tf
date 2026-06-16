# Platform Landing Zone Module
# Deploys: Management Groups (incl. Security, Local, SAP), Policies, Connectivity Hub,
#          Management resources, Identity, DNS Private Resolver

module "enterprise_scale" {
  source  = "Azure/caf-enterprise-scale/azurerm"
  version = "~> 6.0"

  providers = {
    azurerm              = azurerm
    azurerm.connectivity = azurerm.connectivity
    azurerm.management   = azurerm.management
  }

  root_parent_id   = var.tenant_id
  root_id          = var.root_id
  root_name        = var.root_name
  default_location = var.primary_location

  deploy_core_landing_zones   = true
  deploy_corp_landing_zones   = true
  deploy_online_landing_zones = true
  deploy_sap_landing_zones    = true
  deploy_demo_landing_zones   = false

  subscription_id_management   = var.subscription_id_management
  subscription_id_connectivity = var.subscription_id_connectivity
  subscription_id_identity     = var.subscription_id_identity

  # ─── Management resources ───
  deploy_management_resources    = true
  deploy_diagnostics_for_mg      = true
  configure_management_resources = {
    settings = {
      log_analytics = {
        enabled = true
        config = {
          retention_in_days                      = var.log_retention_in_days
          enable_monitoring_for_vm               = true
          enable_monitoring_for_vmss             = true
          enable_sentinel                        = true
          enable_change_tracking                 = true
          enable_solution_for_vm_insights        = true
          enable_solution_for_container_insights = true
        }
      }
      security_center = {
        enabled = true
        config = {
          email_security_contact                                = var.email_security_contact
          enable_defender_for_app_services                      = true
          enable_defender_for_arm                               = true
          enable_defender_for_containers                        = true
          enable_defender_for_cosmosdbs                         = true
          enable_defender_for_cspm                              = true
          enable_defender_for_key_vault                         = true
          enable_defender_for_oss_databases                     = true
          enable_defender_for_servers                           = true
          enable_defender_for_servers_vulnerability_assessments = true
          enable_defender_for_sql_servers                       = true
          enable_defender_for_sql_server_vms                    = true
          enable_defender_for_storage                           = true
        }
      }
    }
    location = var.primary_location
    tags     = var.tags
  }

  # ─── Identity resources ───
  deploy_identity_resources    = true
  configure_identity_resources = {
    settings = {
      identity = {
        enabled = true
        config = {
          enable_deny_public_ip             = true
          enable_deny_rdp_from_internet     = true
          enable_deny_subnet_without_nsg    = true
          enable_deploy_azure_backup_on_vms = true
        }
      }
    }
  }

  # ─── Connectivity — Hub & Spoke ───
  deploy_connectivity_resources    = true
  configure_connectivity_resources = {
    settings = {
      hub_networks = [
        {
          enabled = true
          config = {
            address_space                = var.hub_address_space
            location                     = var.primary_location
            link_to_ddos_protection_plan = var.enable_ddos_protection
            dns_servers                  = []
            subnets                      = []

            virtual_network_gateway = {
              enabled = true
              config = {
                address_prefix           = var.gateway_subnet_prefix
                gateway_sku_expressroute = "ErGw1AZ"
                gateway_sku_vpn          = "VpnGw2AZ"
              }
            }

            azure_firewall = {
              enabled = true
              config = {
                address_prefix           = var.firewall_subnet_prefix
                enable_dns_proxy         = true
                sku_tier                 = "Standard"
                threat_intelligence_mode = "Deny"
                availability_zones = {
                  zone_1 = true
                  zone_2 = true
                  zone_3 = true
                }
              }
            }

            enable_outbound_virtual_network_peering = true
            spoke_virtual_network_resource_ids      = var.spoke_vnet_resource_ids
          }
        }
      ]

      dns = {
        enabled = true
        config = {
          location                                                = var.primary_location
          enable_private_dns_zone_virtual_network_link_on_hubs   = true
          enable_private_dns_zone_virtual_network_link_on_spokes = true
          public_dns_zones                                        = []
          private_dns_zones                                       = []
          is_private_dns_zone_replica                             = false
        }
      }

      ddos_protection_plan = {
        enabled = var.enable_ddos_protection
        config = {
          location = var.primary_location
        }
      }
    }
    location = var.primary_location
    tags     = var.tags
  }

  # ─── Custom management groups — Security, Local ───
  # SAP is enabled via deploy_sap_landing_zones = true above.
  # Security MG sits under Platform alongside Management, Identity, Connectivity.
  # Local MG sits under Landing Zones alongside Corp, Online, SAP.
  custom_landing_zones = {
    "${var.root_id}-platform-security" = {
      display_name               = "Security"
      parent_management_group_id = "${var.root_id}-platform"
      subscription_ids           = var.subscription_id_security != "" ? [var.subscription_id_security] : []
      archetype_config = {
        archetype_id   = "default_empty"
        access_control = {}
        parameters     = {}
      }
    }
    "${var.root_id}-landing-zones-local" = {
      display_name               = "Local"
      parent_management_group_id = "${var.root_id}-landing-zones"
      subscription_ids           = []
      archetype_config = {
        archetype_id   = "default_empty"
        access_control = {}
        parameters     = {}
      }
    }
  }
}

# ─── DNS Private Resolver ───
# Provides split-horizon DNS: inbound for Azure-to-on-prem, outbound for conditional forwarding.

resource "azurerm_resource_group" "dns_resolver" {
  provider            = azurerm.connectivity
  name                = "rg-dns-resolver-${var.primary_location}-001"
  location            = var.primary_location
  tags                = var.tags
}

resource "azurerm_subnet" "dns_inbound" {
  provider             = azurerm.connectivity
  name                 = "snet-dns-inbound-001"
  resource_group_name  = var.hub_vnet_resource_group_name
  virtual_network_name = var.hub_vnet_name
  address_prefixes     = [var.dns_resolver_inbound_subnet_prefix]

  delegation {
    name = "Microsoft.Network.dnsResolvers"
    service_delegation {
      name    = "Microsoft.Network/dnsResolvers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "dns_outbound" {
  provider             = azurerm.connectivity
  name                 = "snet-dns-outbound-001"
  resource_group_name  = var.hub_vnet_resource_group_name
  virtual_network_name = var.hub_vnet_name
  address_prefixes     = [var.dns_resolver_outbound_subnet_prefix]

  delegation {
    name = "Microsoft.Network.dnsResolvers"
    service_delegation {
      name    = "Microsoft.Network/dnsResolvers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_private_dns_resolver" "this" {
  provider            = azurerm.connectivity
  name                = "dnsresolver-hub-${var.primary_location}-001"
  resource_group_name = azurerm_resource_group.dns_resolver.name
  location            = var.primary_location
  virtual_network_id  = var.hub_vnet_resource_id
  tags                = var.tags
}

resource "azurerm_private_dns_resolver_inbound_endpoint" "this" {
  provider                = azurerm.connectivity
  name                    = "inbound-${var.primary_location}-001"
  private_dns_resolver_id = azurerm_private_dns_resolver.this.id
  location                = var.primary_location
  tags                    = var.tags

  ip_configurations {
    private_ip_allocation_method = "Dynamic"
    subnet_id                    = azurerm_subnet.dns_inbound.id
  }
}

resource "azurerm_private_dns_resolver_outbound_endpoint" "this" {
  provider                = azurerm.connectivity
  name                    = "outbound-${var.primary_location}-001"
  private_dns_resolver_id = azurerm_private_dns_resolver.this.id
  location                = var.primary_location
  subnet_id               = azurerm_subnet.dns_outbound.id
  tags                    = var.tags
}

# DNS Forwarding Ruleset — forward on-premises domains to on-premises DNS servers
resource "azurerm_private_dns_resolver_dns_forwarding_ruleset" "this" {
  provider                                   = azurerm.connectivity
  name                                       = "fwdruleset-hub-${var.primary_location}-001"
  resource_group_name                        = azurerm_resource_group.dns_resolver.name
  location                                   = var.primary_location
  private_dns_resolver_outbound_endpoint_ids = [azurerm_private_dns_resolver_outbound_endpoint.this.id]
  tags                                       = var.tags
}

resource "azurerm_private_dns_resolver_forwarding_rule" "on_premises" {
  for_each                  = var.dns_forwarding_rules
  name                      = each.key
  dns_forwarding_ruleset_id = azurerm_private_dns_resolver_dns_forwarding_ruleset.this.id
  domain_name               = each.value.domain_name
  enabled                   = true

  dynamic "target_dns_servers" {
    for_each = each.value.target_dns_servers
    content {
      ip_address = target_dns_servers.value.ip_address
      port       = target_dns_servers.value.port
    }
  }
}
