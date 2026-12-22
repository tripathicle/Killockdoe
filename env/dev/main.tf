# ============================================================
# MODULE ORCHESTRATION ONLY — Hub-and-Spoke Landing Zone
# ============================================================
# No resources are defined directly in this file.
# Module calls follow dependency order: Hub network first,
# then Spoke network, then security, compute, data, and platform.
# ============================================================

# ----------------------------------------------------------
# 1. RESOURCE GROUPS (Hub, Spoke, Platform, Data)
# ----------------------------------------------------------

module "resource_group" {
  source = "../../modules/resource-group"

  resource_groups = var.resource_groups
  tags            = local.common_tags
}

# ----------------------------------------------------------
# 2. HUB VNET (10.0.0.0/16) — Platform Networking
#    Subnets: AzureFirewallSubnet, AzureBastionSubnet, snet-hub-agw
# ----------------------------------------------------------

module "hub_vnet" {
  source = "../../modules/vnet"

  location = var.location
  vnets = {
    hub = {
      name               = "${var.project_name}-hub-vnet-${var.environment}"
      resource_group_key = local.rg_keys.hub
      address_space      = ["10.0.0.0/16"]
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 3. SPOKE VNET (10.10.0.0/16) — Application Workload
#    Subnets: snet-frontend, snet-backend, snet-database,
#             snet-messaging, snet-private-endpoint
# ----------------------------------------------------------

module "spoke_vnet" {
  source = "../../modules/vnet"

  location = var.location
  vnets = {
    spoke = {
      name               = "${var.project_name}-spoke-vnet-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      address_space      = ["10.10.0.0/16"]
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 4. HUB SUBNETS (AzureFirewallSubnet, AzureBastionSubnet, snet-hub-agw)
# ----------------------------------------------------------

module "hub_subnets" {
  source = "../../modules/subnet"

  subnets = {
    hub_firewall = {
      name                                          = "AzureFirewallSubnet"
      vnet_key                                      = local.vnet_keys.hub
      resource_group_key                            = local.rg_keys.hub
      address_prefixes                              = ["10.0.1.0/24"]
      private_endpoint_network_policies             = "Disabled"
      private_link_service_network_policies_enabled = false
      service_endpoints                             = []
    }
    hub_bastion = {
      name                                          = "AzureBastionSubnet"
      vnet_key                                      = local.vnet_keys.hub
      resource_group_key                            = local.rg_keys.hub
      address_prefixes                              = ["10.0.2.0/24"]
      private_endpoint_network_policies             = "Disabled"
      private_link_service_network_policies_enabled = false
      service_endpoints                             = []
    }
    hub_agw = {
      name                                          = "snet-hub-agw"
      vnet_key                                      = local.vnet_keys.hub
      resource_group_key                            = local.rg_keys.hub
      address_prefixes                              = ["10.0.3.0/24"]
      private_endpoint_network_policies             = "Disabled"
      private_link_service_network_policies_enabled = false
      service_endpoints                             = []
    }
  }
  vnets           = module.hub_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 5. SPOKE SUBNETS (snet-frontend, snet-backend, snet-database,
#                  snet-messaging, snet-private-endpoint)
# ----------------------------------------------------------

module "spoke_subnets" {
  source = "../../modules/subnet"

  subnets = {
    spoke_frontend = {
      name                                          = "snet-frontend"
      vnet_key                                      = local.vnet_keys.spoke
      resource_group_key                            = local.rg_keys.spoke
      address_prefixes                              = ["10.10.1.0/24"]
      private_endpoint_network_policies             = "Enabled"
      private_link_service_network_policies_enabled = true
      service_endpoints                             = ["Microsoft.Storage"]
    }
    spoke_backend = {
      name                                          = "snet-backend"
      vnet_key                                      = local.vnet_keys.spoke
      resource_group_key                            = local.rg_keys.spoke
      address_prefixes                              = ["10.10.2.0/24"]
      private_endpoint_network_policies             = "Enabled"
      private_link_service_network_policies_enabled = true
      service_endpoints                             = ["Microsoft.Storage", "Microsoft.KeyVault"]
    }
    spoke_database = {
      name                                          = "snet-database"
      vnet_key                                      = local.vnet_keys.spoke
      resource_group_key                            = local.rg_keys.data
      address_prefixes                              = ["10.10.3.0/24"]
      private_endpoint_network_policies             = "Enabled"
      private_link_service_network_policies_enabled = true
      service_endpoints                             = ["Microsoft.Storage"]
    }
    spoke_messaging = {
      name                                          = "snet-messaging"
      vnet_key                                      = local.vnet_keys.spoke
      resource_group_key                            = local.rg_keys.data
      address_prefixes                              = ["10.10.4.0/24"]
      private_endpoint_network_policies             = "Enabled"
      private_link_service_network_policies_enabled = true
      service_endpoints                             = ["Microsoft.Storage"]
    }
    spoke_pe = {
      name                                          = "snet-private-endpoint"
      vnet_key                                      = local.vnet_keys.spoke
      resource_group_key                            = local.rg_keys.data
      address_prefixes                              = ["10.10.5.0/24"]
      private_endpoint_network_policies             = "Disabled"
      private_link_service_network_policies_enabled = false
      service_endpoints                             = []
    }
  }
  vnets           = module.spoke_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 6. PUBLIC IPs (Hub AGW, Hub Bastion, Hub Firewall)
# ----------------------------------------------------------

module "public_ip" {
  source = "../../modules/public-ip"

  location = var.location
  public_ips = {
    agw = {
      name               = "${var.project_name}-pip-hub-agw-${var.environment}"
      resource_group_key = local.rg_keys.hub
      allocation_method  = "Static"
      sku                = "Standard"
      zones              = ["1", "2", "3"]
    }
    bastion = {
      name               = "${var.project_name}-pip-hub-bastion-${var.environment}"
      resource_group_key = local.rg_keys.hub
      allocation_method  = "Static"
      sku                = "Standard"
      zones              = ["1", "2", "3"]
    }
    firewall = {
      name               = "${var.project_name}-pip-hub-firewall-${var.environment}"
      resource_group_key = local.rg_keys.hub
      allocation_method  = "Static"
      sku                = "Standard"
      zones              = []
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 7. NSGs (Hub + Spoke) with documented rules
# ----------------------------------------------------------

module "nsg" {
  source = "../../modules/nsg"

  location = var.location
  network_security_groups = {
    hub_agw = {
      name               = "${var.project_name}-nsg-hub-agw-${var.environment}"
      resource_group_key = local.rg_keys.hub
      security_rules = {
        allow_https_from_internet = {
          name                       = "allow_https_from_internet"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Public HTTPS via Application Gateway WAF_v2"
        }
        allow_http_from_internet = {
          name                       = "allow_http_from_internet"
          priority                   = 110
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "80"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "HTTP redirect to HTTPS via AGW"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to AGW subnet"
        }
      }
    }
    hub_bastion = {
      name               = "${var.project_name}-nsg-hub-bastion-${var.environment}"
      resource_group_key = local.rg_keys.hub
      security_rules = {
        allow_bastion_from_internet = {
          name                       = "allow_bastion_from_internet"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.0.2.0/24"
          description                = "Azure Bastion management plane"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to Bastion subnet"
        }
      }
    }
    hub_firewall = {
      name               = "${var.project_name}-nsg-hub-firewall-${var.environment}"
      resource_group_key = local.rg_keys.hub
      security_rules = {
        allow_firewall_management = {
          name                       = "allow_firewall_management"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.0.1.0/24"
          description                = "Azure Firewall management"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to Firewall subnet"
        }
      }
    }
    spoke_frontend = {
      name               = "${var.project_name}-nsg-spoke-frontend-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      security_rules = {
        allow_https_from_agw = {
          name                       = "allow_https_from_agw"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "80"
          source_address_prefix      = "10.0.3.0/24"
          destination_address_prefix = "10.10.1.0/24"
          description                = "Hub AGW to Frontend nginx (80)"
        }
        allow_http_from_agw = {
          name                       = "allow_http_from_agw"
          priority                   = 110
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "80"
          source_address_prefix      = "10.0.3.0/24"
          destination_address_prefix = "10.10.1.0/24"
          description                = "Hub AGW to Frontend nginx (80)"
        }
        allow_ssh_from_bastion = {
          name                       = "allow_ssh_from_bastion"
          priority                   = 120
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.10.1.0/24"
          description                = "SSH via Azure Bastion management plane"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to frontend subnet"
        }
      }
    }
    spoke_backend = {
      name               = "${var.project_name}-nsg-spoke-backend-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      security_rules = {
        allow_api_from_frontend = {
          name                       = "allow_api_from_frontend"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "8000"
          source_address_prefix      = "10.10.1.0/24"
          destination_address_prefix = "10.10.2.0/24"
          description                = "Frontend to Backend FastAPI ingestion/query (8000)"
        }
        allow_query_service_from_frontend = {
          name                       = "allow_query_service_from_frontend"
          priority                   = 110
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "8001"
          source_address_prefix      = "10.10.1.0/24"
          destination_address_prefix = "10.10.2.0/24"
          description                = "Frontend to Backend Query Service (8001)"
        }
        allow_ssh_from_bastion = {
          name                       = "allow_ssh_from_bastion"
          priority                   = 120
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.10.2.0/24"
          description                = "SSH via Azure Bastion management plane"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to backend subnet"
        }
      }
    }
    spoke_database = {
      name               = "${var.project_name}-nsg-spoke-database-${var.environment}"
      resource_group_key = local.rg_keys.data
      security_rules = {
        allow_postgres_from_backend = {
          name                       = "allow_postgres_from_backend"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "5432"
          source_address_prefix      = "10.10.2.0/24"
          destination_address_prefix = "10.10.3.0/24"
          description                = "PostgreSQL from authorized backend only"
        }
        allow_ssh_from_bastion = {
          name                       = "allow_ssh_from_bastion"
          priority                   = 110
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.10.3.0/24"
          description                = "SSH via Azure Bastion management plane"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to database subnet"
        }
      }
    }
    spoke_messaging = {
      name               = "${var.project_name}-nsg-spoke-messaging-${var.environment}"
      resource_group_key = local.rg_keys.data
      security_rules = {
        allow_rabbitmq_from_backend = {
          name                       = "allow_rabbitmq_from_backend"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "5672"
          source_address_prefix      = "10.10.2.0/24"
          destination_address_prefix = "10.10.4.0/24"
          description                = "RabbitMQ from authorized backend and worker paths"
        }
        allow_ssh_from_bastion = {
          name                       = "allow_ssh_from_bastion"
          priority                   = 110
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
          source_address_prefix      = "AzureCloud"
          destination_address_prefix = "10.10.4.0/24"
          description                = "SSH via Azure Bastion management plane"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to messaging subnet"
        }
      }
    }
    spoke_pe = {
      name               = "${var.project_name}-nsg-spoke-pe-${var.environment}"
      resource_group_key = local.rg_keys.data
      security_rules = {
        allow_private_endpoint = {
          name                       = "allow_private_endpoint"
          priority                   = 100
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "VirtualNetwork"
          destination_address_prefix = "10.10.5.0/24"
          description                = "Private Endpoint traffic within VNet"
        }
        deny_all_other_inbound = {
          name                       = "deny_all_other_inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
          description                = "Deny all other inbound to private endpoint subnet"
        }
      }
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 8. NSG ASSOCIATIONS (Hub + Spoke subnets)
# ----------------------------------------------------------

module "nsg_association" {
  source = "../../modules/nsg-association"

  nsg_associations = {
    hub_firewall = {
      subnet_key = "hub_firewall"
      nsg_key    = "hub_firewall"
    }
    hub_bastion = {
      subnet_key = "hub_bastion"
      nsg_key    = "hub_bastion"
    }
    hub_agw = {
      subnet_key = "hub_agw"
      nsg_key    = "hub_agw"
    }
    spoke_frontend = {
      subnet_key = "spoke_frontend"
      nsg_key    = "spoke_frontend"
    }
    spoke_backend = {
      subnet_key = "spoke_backend"
      nsg_key    = "spoke_backend"
    }
    spoke_database = {
      subnet_key = "spoke_database"
      nsg_key    = "spoke_database"
    }
    spoke_messaging = {
      subnet_key = "spoke_messaging"
      nsg_key    = "spoke_messaging"
    }
    spoke_pe = {
      subnet_key = "spoke_pe"
      nsg_key    = "spoke_pe"
    }
  }
  network_security_groups = module.nsg.network_security_groups
  subnets = {
    hub_firewall    = module.hub_subnets.subnets["hub_firewall"]
    hub_bastion     = module.hub_subnets.subnets["hub_bastion"]
    hub_agw         = module.hub_subnets.subnets["hub_agw"]
    spoke_frontend  = module.spoke_subnets.subnets["spoke_frontend"]
    spoke_backend   = module.spoke_subnets.subnets["spoke_backend"]
    spoke_database  = module.spoke_subnets.subnets["spoke_database"]
    spoke_messaging = module.spoke_subnets.subnets["spoke_messaging"]
    spoke_pe        = module.spoke_subnets.subnets["spoke_pe"]
  }
}

# ----------------------------------------------------------
# 9. AZURE FIREWALL POLICY (Hub - Premium)
#    Firewall Policy with Network, Application, and NAT rule collections
# ----------------------------------------------------------

module "firewall_policy" {
  source = "../../modules/azure-firewall-policy"

  location                                           = var.location
  firewall_policies                                  = var.firewall_policies
  firewall_policy_network_rule_collection_groups     = var.firewall_policy_network_rule_collection_groups
  firewall_policy_application_rule_collection_groups = var.firewall_policy_application_rule_collection_groups
  firewall_policy_nat_rule_collection_groups         = var.firewall_policy_nat_rule_collection_groups
  resource_groups                                    = module.resource_group.resource_groups
  common_tags                                        = local.common_tags
}

# ----------------------------------------------------------
# 10. AZURE FIREWALL (Hub AzureFirewallSubnet - Premium)
#    Forced-tunnel egress point for all spoke workloads
#    Associated with Azure Firewall Premium Policy
# ----------------------------------------------------------

module "firewall" {
  source = "../../modules/firewall"

  location = var.location
  firewalls = {
    hub_fw = {
      name               = "${var.project_name}-fw-hub-${var.environment}"
      resource_group_key = local.rg_keys.hub
      subnet_key         = "hub_firewall"
      public_ip_key      = "firewall"
      sku_name           = "AZFW_VNet"
      sku_tier           = "Premium"
      firewall_policy_id = module.firewall_policy.firewall_policies["hub_fw"].id
    }
  }
  subnets = {
    hub_firewall = module.hub_subnets.subnets["hub_firewall"]
  }
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 11. APPLICATION GATEWAY WAF_v2 (Hub snet-hub-agw, AZs 1-3)
# ----------------------------------------------------------

module "application_gateway" {
  source = "../../modules/application-gateway"

  location = var.location
  application_gateways = {
    hub_agw = {
      name                           = "${var.project_name}-agw-hub-${var.environment}"
      resource_group_key             = local.rg_keys.hub
      subnet_key                     = "hub_agw"
      sku_name                       = "WAF_v2"
      sku_tier                       = "WAF_v2"
      sku_capacity                   = 2
      zones                          = ["1", "2", "3"]
      gateway_ip_configuration_name  = "agw-hub-gateway-ip"
      frontend_ip_configuration_name = "agw-hub-frontend-ip"
      frontend_port_name             = "agw-hub-frontend-port"
      frontend_port                  = 443
      http_listener_name             = "agw-hub-https-listener"
      ssl_certificate_data           = null # Key Vault certificate data (configure when ready)
      backend_pool_name              = "agw-hub-backend-pool"
      backend_http_settings_name     = "agw-hub-backend-http"
      backend_http_settings_port     = 80
      probe_name                     = "agw-hub-backend-probe"
      probe_path                     = "/healthz"
      request_routing_rule_name      = "agw-hub-routing-rule"
      request_routing_rule_priority  = 100
    }
  }
  subnets = {
    hub_agw = module.hub_subnets.subnets["hub_agw"]
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 12. AZURE FRONT DOOR (Global — Azure Front Door Standard)
# ----------------------------------------------------------

module "front_door" {
  source = "../../modules/front-door"

  front_doors = var.front_doors
  resource_groups = {
    for key, rg in module.resource_group.resource_groups :
    key => {
      id       = rg.id
      name     = rg.name
      location = rg.location
    }
  }
  tags = local.common_tags
}

# ----------------------------------------------------------
# 13. AZURE BASTION (Hub AzureBastionSubnet, AZs 1-3)
# ----------------------------------------------------------

module "bastion" {
  source = "../../modules/bastion"

  location = var.location
  bastions = {
    hub_bastion = {
      name               = "${var.project_name}-bastion-hub-${var.environment}"
      resource_group_key = local.rg_keys.hub
      subnet_key         = "hub_bastion"
      sku                = "Standard"
      zones              = ["1", "2", "3"]
    }
  }
  subnets = {
    hub_bastion = module.hub_subnets.subnets["hub_bastion"]
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 14. NETWORK INTERFACES (Spoke VMs)
# ----------------------------------------------------------

module "network_interface" {
  source = "../../modules/network-interface"

  network_interfaces = {
    frontend = {
      name               = "${var.project_name}-nic-frontend-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      subnet_key         = "spoke_frontend"
      ip_configuration = {
        name                          = "ipconfig-frontend"
        private_ip_address_allocation = "Dynamic"
        public_ip_key                 = ""
      }
      backend_pool_key = ""
    }
    backend = {
      name               = "${var.project_name}-nic-backend-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      subnet_key         = "spoke_backend"
      ip_configuration = {
        name                          = "ipconfig-backend"
        private_ip_address_allocation = "Dynamic"
        public_ip_key                 = ""
      }
      backend_pool_key = ""
    }
    postgresql = {
      name               = "${var.project_name}-nic-postgresql-${var.environment}"
      resource_group_key = local.rg_keys.data
      subnet_key         = "spoke_database"
      ip_configuration = {
        name                          = "ipconfig-postgresql"
        private_ip_address_allocation = "Dynamic"
        public_ip_key                 = ""
      }
      backend_pool_key = ""
    }
    rabbitmq = {
      name               = "${var.project_name}-nic-rabbitmq-${var.environment}"
      resource_group_key = local.rg_keys.data
      subnet_key         = "spoke_messaging"
      ip_configuration = {
        name                          = "ipconfig-rabbitmq"
        private_ip_address_allocation = "Dynamic"
        public_ip_key                 = ""
      }
      backend_pool_key = ""
    }
  }
  resource_groups = module.resource_group.resource_groups
  subnets = {
    spoke_frontend  = module.spoke_subnets.subnets["spoke_frontend"]
    spoke_backend   = module.spoke_subnets.subnets["spoke_backend"]
    spoke_database  = module.spoke_subnets.subnets["spoke_database"]
    spoke_messaging = module.spoke_subnets.subnets["spoke_messaging"]
  }
  public_ips = module.public_ip.public_ips
  tags       = local.common_tags
}

# ----------------------------------------------------------
# 15. VIRTUAL MACHINES (Frontend, Backend — Spoke, AZs 1-3)
# ----------------------------------------------------------

module "linux_vm" {
  source = "../../modules/linux-vm"

  location = var.location
  virtual_machines = {
    for key, vm in var.virtual_machines :
    key => merge(
      vm,
      {
        admin_ssh_key = (
          vm.os_type == "Linux"
          ? var.admin_ssh_public_key
          : try(vm.admin_ssh_key, null)
        )
        custom_data = (
          key == "frontend"
          ? base64gzip(templatefile("${path.module}/../../modules/linux-vm/cloud-init-frontend.tmpl", {}))
          : key == "backend"
          ? base64gzip(templatefile("${path.module}/../../modules/linux-vm/cloud-init-backend.tmpl", {}))
          : vm.custom_data
        )
      }
    )
  }
  admin_ssh_public_key = var.admin_ssh_public_key
  subnets = {
    spoke_frontend  = module.spoke_subnets.subnets["spoke_frontend"]
    spoke_backend   = module.spoke_subnets.subnets["spoke_backend"]
    spoke_database  = module.spoke_subnets.subnets["spoke_database"]
    spoke_messaging = module.spoke_subnets.subnets["spoke_messaging"]
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 16. POSTGRESQL VM (Self-managed IaaS — Spoke, AZs)
# ----------------------------------------------------------

module "postgresql_vm" {
  source = "../../modules/postgresql-vm"

  postgresql_vms = {
    for key, vm in var.postgresql_vms :
    key => merge(vm, { admin_password = var.postgresql_admin_password })
  }
  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces = {
    spoke_database = module.network_interface.network_interfaces["postgresql"]
  }
  resource_groups = module.resource_group.resource_groups
  tags            = local.common_tags
}

# ----------------------------------------------------------
# 17. RABBITMQ VM (Self-managed IaaS — Spoke, AZs)
# ----------------------------------------------------------

module "rabbitmq_vm" {
  source = "../../modules/rabbitmq-vm"

  rabbitmq_vms = {
    for key, vm in var.rabbitmq_vms :
    key => merge(vm, { admin_password = var.rabbitmq_admin_password })
  }
  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces = {
    spoke_messaging = module.network_interface.network_interfaces["rabbitmq"]
  }
  resource_groups = module.resource_group.resource_groups
  tags            = local.common_tags
}

# ----------------------------------------------------------
# 18. INTERNAL LOAD BALANCER (Spoke — optional, only for multiple backend instances)
# ----------------------------------------------------------

module "load_balancer" {
  source = "../../modules/load-balancer"

  location       = var.location
  load_balancers = var.load_balancers
  subnets = {
    spoke_backend = module.spoke_subnets.subnets["spoke_backend"]
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 19. VNET PEERING (Bidirectional Hub-to-Spoke)
# ----------------------------------------------------------

module "vnet_peering" {
  source = "../../modules/vnet-peering"

  vnet_peerings = {
    hub_to_spoke = {
      name                           = "peering-hub-to-spoke-${var.environment}"
      source_vnet_key                = local.vnet_keys.hub
      source_vnet_resource_group_key = local.rg_keys.hub
      remote_vnet_key                = local.vnet_keys.spoke
      allow_virtual_network_access   = true
      allow_forwarded_traffic        = true
      allow_gateway_transit          = false
      use_remote_gateways            = false
    }
    spoke_to_hub = {
      name                           = "peering-spoke-to-hub-${var.environment}"
      source_vnet_key                = local.vnet_keys.spoke
      source_vnet_resource_group_key = local.rg_keys.spoke
      remote_vnet_key                = local.vnet_keys.hub
      allow_virtual_network_access   = true
      allow_forwarded_traffic        = true
      allow_gateway_transit          = false
      use_remote_gateways            = false
    }
  }
  vnets = {
    hub   = module.hub_vnet.vnets["hub"]
    spoke = module.spoke_vnet.vnets["spoke"]
  }
  remote_vnet_ids = local.vnet_remote_ids
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 20. ROUTE TABLES (UDR — Forced Tunneling via Azure Firewall)
#    0.0.0.0/0 → Firewall private IP (VirtualAppliance) for all spoke subnets
# ----------------------------------------------------------

module "route_table" {
  source = "../../modules/route-table"

  location = var.location
  route_tables = {
    spoke_forced_tunnel = {
      name               = "${var.project_name}-udr-spoke-${var.environment}"
      resource_group_key = local.rg_keys.spoke
      routes = {
        default_through_firewall = {
          route_key           = "default-through-firewall"
          address_prefix      = "0.0.0.0/0"
          next_hop_type       = "VirtualAppliance"
          next_hop_ip_address = module.firewall.firewalls["hub_fw"].private_ip
        }
      }
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 21. ROUTE TABLE ASSOCIATIONS (Spoke subnets → forced tunnel UDR)
# ----------------------------------------------------------

module "route_table_association" {
  source = "../../modules/route-table-association"

  route_table_associations = {
    spoke_frontend = {
      subnet_key      = "spoke_frontend"
      route_table_key = "spoke_forced_tunnel"
    }
    spoke_backend = {
      subnet_key      = "spoke_backend"
      route_table_key = "spoke_forced_tunnel"
    }
    spoke_database = {
      subnet_key      = "spoke_database"
      route_table_key = "spoke_forced_tunnel"
    }
    spoke_messaging = {
      subnet_key      = "spoke_messaging"
      route_table_key = "spoke_forced_tunnel"
    }
    spoke_pe = {
      subnet_key      = "spoke_pe"
      route_table_key = "spoke_forced_tunnel"
    }
  }
  subnets = {
    spoke_frontend  = module.spoke_subnets.subnets["spoke_frontend"]
    spoke_backend   = module.spoke_subnets.subnets["spoke_backend"]
    spoke_database  = module.spoke_subnets.subnets["spoke_database"]
    spoke_messaging = module.spoke_subnets.subnets["spoke_messaging"]
    spoke_pe        = module.spoke_subnets.subnets["spoke_pe"]
  }
  route_tables = module.route_table.route_tables
}

# ----------------------------------------------------------
# 22. KEY VAULT (Enterprise Security — RBAC, purge protection, private access)
# ----------------------------------------------------------

module "key_vault" {
  source = "../../modules/key-vault"

  location = var.location
  key_vaults = {
    kv-workload = {
      name                            = "${var.project_name}-kv-${var.environment}"
      resource_group_key              = local.rg_keys.platform
      sku_name                        = "standard"
      soft_delete_retention_days      = 90
      purge_protection_enabled        = true
      public_network_access_enabled   = false
      enabled_for_disk_encryption     = false
      enabled_for_deployment          = true
      enabled_for_template_deployment = true
      enable_rbac_authorization       = true
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 23. STORAGE ACCOUNT (Private Access — Blob Storage)
# ----------------------------------------------------------

module "storage_account" {
  source = "../../modules/storage-account"

  location = var.location
  storage_accounts = {
    platform = {
      name                          = "${var.project_name}store${var.environment}"
      resource_group_key            = local.rg_keys.data
      account_tier                  = "Standard"
      account_replication_type      = "LRS"
      access_tier                   = "Hot"
      min_tls_version               = "TLS1_2"
      public_network_access_enabled = false
    }
  }
  storage_containers = {
    app_uploads = {
      name                  = "app-uploads"
      storage_account_key   = "platform"
      container_access_type = "private"
    }
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 24. PRIVATE ENDPOINTS & PRIVATE DNS (Key Vault, Storage)
# ----------------------------------------------------------

module "private_access" {
  source = "../../modules/private-endpoint-and-dns"

  private_endpoints = local.private_endpoints

  private_dns_zones           = var.private_dns_zones
  private_dns_zone_vnet_links = var.private_dns_zone_vnet_links

  resource_groups = module.resource_group.resource_groups
  subnets = {
    spoke_pe = module.spoke_subnets.subnets["spoke_pe"]
  }
  vnets = {
    spoke = module.spoke_vnet.vnets["spoke"]
  }
  tags = local.common_tags
}

# ----------------------------------------------------------
# 25. MONITORING (Log Analytics + Application Insights)
# ----------------------------------------------------------

module "monitoring" {
  source = "../../modules/monitoring"

  location                                   = var.location
  log_analytics_workspace_name               = var.monitoring_log_analytics_workspace_name
  log_analytics_workspace_resource_group_key = var.monitoring_log_analytics_workspace_resource_group_key
  log_analytics_sku                          = var.monitoring_log_analytics_sku
  log_analytics_retention_in_days            = var.monitoring_log_analytics_retention_in_days
  application_insights_name                  = var.monitoring_application_insights_name
  application_insights_resource_group_key    = var.monitoring_application_insights_resource_group_key
  application_insights_application_type      = var.monitoring_application_insights_application_type
  application_insights_retention_in_days     = var.monitoring_application_insights_retention_in_days
  resource_groups                            = module.resource_group.resource_groups
  common_tags                                = local.common_tags
}

# ----------------------------------------------------------
# 26. DIAGNOSTIC SETTINGS (Azure Firewall -> Log Analytics)
# ----------------------------------------------------------

module "diagnostics" {
  source = "../../modules/diagnostics"

  log_analytics_workspace_id = module.monitoring.monitoring.log_analytics_workspace.id
  diagnostic_settings = {
    for key, ds in var.diagnostic_settings :
    key => merge(
      ds,
      {
        target_resource_id = key == "firewall_diagnostics" ? module.firewall.firewalls["hub_fw"].id : ds.target_resource_id
      }
    )
  }
  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 27. BACKUP (Recovery Services Vault — GRS, RPO 24h, RTO 4h)
# ----------------------------------------------------------

module "backup" {
  source = "../../modules/backup"

  location                                   = var.location
  recovery_services_vault_name               = var.backup_recovery_services_vault_name
  recovery_services_vault_resource_group_key = var.backup_recovery_services_vault_resource_group_key
  backup_policy_name                         = var.backup_policy_name
  rpo_hours                                  = var.backup_rpo_hours
  rto_hours                                  = var.backup_rto_hours
  vm_backup_protection                       = var.backup_vm_protection
  resource_groups                            = module.resource_group.resource_groups
  common_tags                                = local.common_tags
}

# ----------------------------------------------------------
# 28. VMSS (Stateless Frontend/Backend — Optional, AZs 1-3)
# ----------------------------------------------------------

module "vmss" {
  source = "../../modules/vmss"

  location        = var.location
  vmss_scale_sets = var.vmss_scale_sets
  subnets = {
    spoke_frontend = module.spoke_subnets.subnets["spoke_frontend"]
    spoke_backend  = module.spoke_subnets.subnets["spoke_backend"]
  }
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}
