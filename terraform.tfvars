# Azure Landing Zone — Terraform variable values

tenant_id = "<your-tenant-id>"

# Root Management Group
root_id   = "alz"
root_name = "Enterprise-Scale"

# Locations
primary_location   = "<primary-region>"
secondary_location = "<secondary-region>"

# Platform subscriptions
subscription_id_management   = "<management-subscription-id>"
subscription_id_connectivity = "<connectivity-subscription-id>"
subscription_id_identity     = "<identity-subscription-id>"

# Security
email_security_contact = "<security-contact-email>"

# Logging
log_retention_in_days = 90

# DDoS Protection
enable_ddos_protection = true

# Hub VNet — Primary
hub_network_address_space      = ["10.0.0.0/16"]
firewall_subnet_address_prefix = "10.0.0.0/26"
gateway_subnet_address_prefix  = "10.0.1.0/27"
bastion_subnet_address_prefix  = "10.0.2.0/27"

# Hub VNet — Secondary
hub_network_address_space_secondary      = ["10.1.0.0/16"]
firewall_subnet_address_prefix_secondary = "10.1.0.0/26"
gateway_subnet_address_prefix_secondary  = "10.1.1.0/27"

# Tags
tags = {
  Environment = "Platform"
  ManagedBy   = "Terraform"
}
