# Azure Landing Zone — root deployment
# Wires together: platform (CAF), governance, security, identity, bastion
# Workload modules (corp, online, sandbox, etc.) are called separately per landing zone subscription.

module "enterprise_scale" {
  source  = "Azure/caf-enterprise-scale/azurerm"
  version = "~> 6.0"

  providers = {
    azurerm              = azurerm
    azurerm.connectivity = azurerm.connectivity
    azurerm.management   = azurerm.management
  }

  # ── Root Management Group ──────────────────────────────────────────────────
  root_parent_id   = var.tenant_id
  root_id          = var.root_id
  root_name        = var.root_name
  default_location = var.primary_location

  # ── Core Landing Zones (MG hierarchy + policies + roles) ──────────────────
  deploy_core_landing_zones   = true
  deploy_corp_landing_zones   = true
  deploy_online_landing_zones = true
  deploy_sap_landing_zones    = false
  deploy_demo_landing_zones   = false

  # ── Subscription assignments to platform MGs ──────────────────────────────
  subscription_id_management   = var.subscription_id_management
  subscription_id_connectivity = var.subscription_id_connectivity
  subscription_id_identity     = var.subscription_id_identity

  # ── Management Resources ───────────────────────────────────────────────────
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

  # ── Identity Resources ─────────────────────────────────────────────────────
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

  # ── Connectivity Resources — Hub & Spoke ───────────────────────────────────
  deploy_connectivity_resources    = true
  configure_connectivity_resources = {
    settings = {
      hub_networks = [
        # Primary Hub — UK South
        {
          enabled = true
          config = {
            address_space                = var.hub_network_address_space
            location                     = var.primary_location
            link_to_ddos_protection_plan = var.enable_ddos_protection
            dns_servers                  = []
            subnets                      = []

            virtual_network_gateway = {
              enabled = true
              config = {
                address_prefix           = var.gateway_subnet_address_prefix
                gateway_sku_expressroute = "ErGw1AZ"
                gateway_sku_vpn          = "VpnGw2AZ"
              }
            }

            azure_firewall = {
              enabled = true
              config = {
                address_prefix           = var.firewall_subnet_address_prefix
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
            # Spoke VNet IDs are added here as workload landing zones are provisioned.
            # Pass module.corp.vnet_id, module.online.vnet_id etc. once those modules are called.
            spoke_virtual_network_resource_ids = []
          }
        },
        # Secondary Hub — UK West
        {
          enabled = true
          config = {
            address_space                = var.hub_network_address_space_secondary
            location                     = var.secondary_location
            link_to_ddos_protection_plan = false
            dns_servers                  = []
            subnets                      = []

            virtual_network_gateway = {
              enabled = true
              config = {
                address_prefix           = var.gateway_subnet_address_prefix_secondary
                gateway_sku_expressroute = ""
                gateway_sku_vpn          = "VpnGw1AZ"
              }
            }

            azure_firewall = {
              enabled = true
              config = {
                address_prefix           = var.firewall_subnet_address_prefix_secondary
                enable_dns_proxy         = true
                sku_tier                 = "Standard"
                threat_intelligence_mode = "Deny"
                availability_zones = {
                  zone_1 = true
                  zone_2 = true
                  zone_3 = false
                }
              }
            }

            enable_outbound_virtual_network_peering = true
            spoke_virtual_network_resource_ids      = []
          }
        }
      ]

      dns = {
        enabled = true
        config = {
          location = var.primary_location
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
}

# ── Governance — custom policies, initiatives, and RBAC roles ─────────────────
module "governance" {
  source = "./modules/governance"

  root_management_group_id   = "/providers/Microsoft.Management/managementGroups/${var.root_id}"
  root_management_group_name = var.root_id
  allowed_locations          = [var.primary_location, var.secondary_location]
  tags                       = local.common_tags

  depends_on = [module.enterprise_scale]
}

# ── Security — Sentinel, Defender, Update Manager ────────────────────────────
module "security" {
  source = "./modules/security"

  providers = { azurerm = azurerm.security }

  subscription_id        = local.effective_security_subscription_id
  location               = var.primary_location
  security_contact_email = var.email_security_contact
  security_alert_emails  = [var.email_security_contact]
  tags                   = local.common_tags

  depends_on = [module.enterprise_scale]
}

# ── Bastion — secure RDP/SSH access to VMs in the hub ────────────────────────
# Uncomment and fill in hub VNet details once the platform module has deployed.
#
# module "bastion" {
#   source = "./modules/bastion"
#
#   providers = { azurerm = azurerm.connectivity }
#
#   location                     = var.primary_location
#   environment                  = "prod"
#   hub_vnet_name                = "<hub-vnet-name>"
#   hub_vnet_resource_group_name = "<hub-vnet-rg>"
#   bastion_subnet_prefix        = var.bastion_subnet_address_prefix
#   log_analytics_workspace_id   = module.security.security_log_analytics_workspace_id
#   tags                         = local.common_tags
#
#   depends_on = [module.enterprise_scale]
# }

# ── Connectivity extras — ExpressRoute, VPN S2S, Front Door ──────────────────
# Uncomment when connectivity resources are needed beyond the hub managed by CAF.
#
# module "connectivity" {
#   source = "./modules/connectivity"
#
#   providers = { azurerm = azurerm.connectivity }
#
#   location                         = var.primary_location
#   connectivity_resource_group_name = "<connectivity-rg-name>"
#   deploy_expressroute              = false
#   deploy_front_door                = false
#   tags                             = local.common_tags
#
#   depends_on = [module.enterprise_scale]
# }
