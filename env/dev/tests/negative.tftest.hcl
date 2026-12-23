# ============================================================
# NEGATIVE TESTS — Invalid configurations must be rejected
# ============================================================
# Only parent-variable validations are tested here.
# Child-module preconditions (NSG guardrails, etc.) are tested
# via terraform plan on real environment.

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

# ----------------------------------------------------------
# 1. project_name
# ----------------------------------------------------------
run "project_name_uppercase_rejected" {
  command = plan
  variables { project_name = "NextOps" }
  expect_failures = [var.project_name]
}

run "project_name_too_long_rejected" {
  command = plan
  variables { project_name = "this-name-is-way-too-long-for-azure" }
  expect_failures = [var.project_name]
}

# ----------------------------------------------------------
# 2. environment
# ----------------------------------------------------------
run "environment_production_rejected" {
  command = plan
  variables { environment = "production" }
  expect_failures = [var.environment]
}

run "environment_invalid_value_rejected" {
  command = plan
  variables { environment = "qa" }
  expect_failures = [var.environment]
}

# ----------------------------------------------------------
# 3. location
# ----------------------------------------------------------
run "location_empty_rejected" {
  command = plan
  variables { location = "" }
  expect_failures = [var.location]
}

run "location_whitespace_rejected" {
  command = plan
  variables { location = "   " }
  expect_failures = [var.location]
}

# ----------------------------------------------------------
# 4. common_tags
# ----------------------------------------------------------
run "common_tags_empty_value_rejected" {
  command = plan
  variables {
    common_tags = {
      Environment = ""
      Owner       = "platform-team"
    }
  }
  expect_failures = [var.common_tags]
}

run "common_tags_all_empty_rejected" {
  command = plan
  variables {
    common_tags = {
      Environment = "  "
      Owner       = ""
    }
  }
  expect_failures = [var.common_tags]
}

# ----------------------------------------------------------
# 5. resource_groups
# ----------------------------------------------------------
run "resource_groups_missing_spoke_rejected" {
  command = plan
  variables {
    resource_groups = {
      hub = { name = "nextops-dev-rg-hub", location = "swedencentral" }
    }
  }
  expect_failures = [var.resource_groups]
}

run "resource_groups_invalid_name_rejected" {
  command = plan
  variables {
    resource_groups = {
      hub   = { name = "nextops-dev-rg-hub!", location = "swedencentral" }
      spoke = { name = "nextops-dev-rg-spoke", location = "swedencentral" }
    }
  }
  expect_failures = [var.resource_groups]
}

# ----------------------------------------------------------
# 6. storage_accounts
# ----------------------------------------------------------
run "storage_accounts_uppercase_rejected" {
  command = plan
  variables {
    storage_accounts = {
      spoke = {
        name                     = "NextOpsDevStore"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
      }
    }
  }
  expect_failures = [var.storage_accounts]
}

run "storage_accounts_public_access_rejected" {
  command = plan
  variables {
    storage_accounts = {
      spoke = {
        name                     = "nextopsdevstorespoke"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Enabled"
      }
    }
  }
  expect_failures = [var.storage_accounts]
}

# ----------------------------------------------------------
# 7. storage_containers
# ----------------------------------------------------------
run "storage_containers_blob_rejected" {
  command = plan
  variables {
    storage_containers = {
      app_uploads = {
        name                  = "app-uploads"
        storage_account_key   = "spoke"
        container_access_type = "blob"
      }
    }
  }
  expect_failures = [var.storage_containers]
}

run "storage_containers_public_rejected" {
  command = plan
  variables {
    storage_containers = {
      app_uploads = {
        name                  = "app-uploads"
        storage_account_key   = "spoke"
        container_access_type = "container"
      }
    }
  }
  expect_failures = [var.storage_containers]
}

# ----------------------------------------------------------
# 8. vnets
# ----------------------------------------------------------
run "vnets_missing_spoke_rejected" {
  command = plan
  variables {
    vnets = {
      hub = { name = "nextops-dev-hub-vnet", resource_group_key = "hub", address_space = ["10.0.0.0/16"] }
    }
  }
  expect_failures = [var.vnets]
}

run "vnets_invalid_cidr_rejected" {
  command = plan
  variables {
    vnets = {
      hub   = { name = "nextops-dev-hub-vnet",   resource_group_key = "hub",   address_space = ["not-a-cidr"] }
      spoke = { name = "nextops-dev-spoke-vnet", resource_group_key = "spoke", address_space = ["10.10.0.0/16"] }
    }
  }
  expect_failures = [var.vnets]
}

# ----------------------------------------------------------
# 9. subnets
# ----------------------------------------------------------
run "subnets_invalid_cidr_rejected" {
  command = plan
  variables {
    subnets = {
      hub_firewall = {
        name               = "AzureFirewallSubnet"
        vnet_key           = "hub"
        resource_group_key = "hub"
        address_prefixes   = ["999.999.999.999/24"]
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }
  expect_failures = [var.subnets]
}

run "subnets_invalid_policy_rejected" {
  command = plan
  variables {
    subnets = {
      hub_firewall = {
        name                                          = "AzureFirewallSubnet"
        vnet_key                                      = "hub"
        resource_group_key                            = "hub"
        address_prefixes                              = ["10.0.1.0/24"]
        private_endpoint_network_policies             = "InvalidPolicy"
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }
  expect_failures = [var.subnets]
}

# ----------------------------------------------------------
# 10. public_ips
# ----------------------------------------------------------
run "public_ips_dynamic_rejected" {
  command = plan
  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Dynamic"
        sku                = "Standard"
        zones              = ["1", "2", "3"]
      }
    }
  }
  expect_failures = [var.public_ips]
}

run "public_ips_basic_sku_rejected" {
  command = plan
  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Static"
        sku                = "Basic"
        zones              = ["1", "2", "3"]
      }
    }
  }
  expect_failures = [var.public_ips]
}

# ----------------------------------------------------------
# 11. network_security_groups — empty only
# ----------------------------------------------------------
run "nsg_empty_rejected" {
  command = plan
  variables { network_security_groups = {} }
  expect_failures = [var.network_security_groups]
}

# ----------------------------------------------------------
# 12. nsg_associations
# ----------------------------------------------------------
run "nsg_associations_empty_rejected" {
  command = plan
  variables { nsg_associations = {} }
  expect_failures = [var.nsg_associations]
}

# ----------------------------------------------------------
# 13. route_tables
# ----------------------------------------------------------
run "route_tables_empty_rejected" {
  command = plan
  variables { route_tables = {} }
  expect_failures = [var.route_tables]
}

run "route_tables_internet_with_ip_rejected" {
  command = plan
  variables {
    route_tables = {
      spoke = {
        name               = "nextops-dev-udr-spoke"
        resource_group_key = "spoke"
        routes = {
          bad = {
            route_key           = "bad-route"
            address_prefix      = "0.0.0.0/0"
            next_hop_type       = "Internet"
            next_hop_ip_address = "10.0.1.4"
          }
        }
      }
    }
  }
  expect_failures = [var.route_tables]
}

# ----------------------------------------------------------
# 14. route_table_associations
# ----------------------------------------------------------
run "route_table_associations_empty_rejected" {
  command = plan
  variables { route_table_associations = {} }
  expect_failures = [var.route_table_associations]
}

# ----------------------------------------------------------
# 15. network_interfaces
# ----------------------------------------------------------
run "network_interfaces_empty_rejected" {
  command = plan
  variables { network_interfaces = {} }
  expect_failures = [var.network_interfaces]
}

# ----------------------------------------------------------
# 16. vnet_peerings
# ----------------------------------------------------------
run "vnet_peerings_self_peering_rejected" {
  command = plan
  variables {
    vnet_peerings = {
      self_peer = {
        name                           = "self-peering"
        source_vnet_key                = "hub"
        source_vnet_resource_group_key = "hub"
        remote_vnet_key                = "hub"
      }
    }
  }
  expect_failures = [var.vnet_peerings]
}

run "vnet_peerings_empty_rejected" {
  command = plan
  variables { vnet_peerings = {} }
  expect_failures = [var.vnet_peerings]
}

# ----------------------------------------------------------
# 17. admin_username
# ----------------------------------------------------------
run "admin_username_starts_with_number_rejected" {
  command = plan
  variables { admin_username = "123user" }
  expect_failures = [var.admin_username]
}

run "admin_username_too_long_rejected" {
  command = plan
  variables { admin_username = "averyverylongusernamethatexceedstwentychars" }
  expect_failures = [var.admin_username]
}

# ----------------------------------------------------------
# 18. admin_ssh_public_key
# ----------------------------------------------------------
run "admin_ssh_invalid_format_rejected" {
  command = plan
  variables { admin_ssh_public_key = "not-a-valid-key" }
  expect_failures = [var.admin_ssh_public_key]
}

run "admin_ssh_empty_rejected" {
  command = plan
  variables { admin_ssh_public_key = "" }
  expect_failures = [var.admin_ssh_public_key]
}

# ----------------------------------------------------------
# 19. postgresql_admin_password
# ----------------------------------------------------------
run "postgresql_password_empty_rejected" {
  command = plan
  variables { postgresql_admin_password = "" }
  expect_failures = [var.postgresql_admin_password]
}

run "postgresql_password_whitespace_rejected" {
  command = plan
  variables { postgresql_admin_password = "   " }
  expect_failures = [var.postgresql_admin_password]
}

# ----------------------------------------------------------
# 20. rabbitmq_admin_password
# ----------------------------------------------------------
run "rabbitmq_password_empty_rejected" {
  command = plan
  variables { rabbitmq_admin_password = "" }
  expect_failures = [var.rabbitmq_admin_password]
}

run "rabbitmq_password_whitespace_rejected" {
  command = plan
  variables { rabbitmq_admin_password = "   " }
  expect_failures = [var.rabbitmq_admin_password]
}

# ----------------------------------------------------------
# 21. firewalls
# ----------------------------------------------------------
run "firewalls_empty_rejected" {
  command = plan
  variables { firewalls = {} }
  expect_failures = [var.firewalls]
}

# ----------------------------------------------------------
# 22. firewall_policies
# ----------------------------------------------------------
run "firewall_policies_empty_rejected" {
  command = plan
  variables { firewall_policies = {} }
  expect_failures = [var.firewall_policies]
}

# ----------------------------------------------------------
# 23. bastions
# ----------------------------------------------------------
run "bastions_empty_rejected" {
  command = plan
  variables { bastions = {} }
  expect_failures = [var.bastions]
}

run "bastions_basic_sku_rejected" {
  command = plan
  variables {
    bastions = {
      hub_bastion = {
        name               = "nextops-dev-bastion-hub"
        resource_group_key = "hub"
        subnet_key         = "hub_bastion"
        public_ip_key      = "bastion"
        sku                = "Basic"
      }
    }
  }
  expect_failures = [var.bastions]
}

# ----------------------------------------------------------
# 24. application_gateways
# ----------------------------------------------------------
run "agw_empty_rejected" {
  command = plan
  variables { application_gateways = {} }
  expect_failures = [var.application_gateways]
}

run "agw_invalid_sku_rejected" {
  command = plan
  variables {
    application_gateways = {
      hub_agw = {
        name               = "nextops-dev-agw-hub"
        resource_group_key = "hub"
        subnet_key         = "hub_agw"
        public_ip_key      = "agw"
        sku_name           = "Standard_v1"
        sku_tier           = "Standard"
        zones              = ["1", "2", "3"]
        gateway_ip_configuration_name  = "agw-hub-gateway-ip"
        frontend_ip_configuration_name = "agw-hub-frontend-ip"
        frontend_port_name             = "agw-hub-frontend-port"
        frontend_port                  = 80
        http_listener_name             = "agw-hub-http-listener"
        backend_pool_name              = "agw-hub-backend-pool"
        backend_ip_addresses           = ["10.10.1.4"]
        backend_http_settings_name     = "agw-hub-backend-http"
        backend_http_settings_port     = 80
        probe_name                     = "agw-hub-backend-probe"
        probe_path                     = "/healthz"
        request_routing_rule_name      = "agw-hub-routing-rule"
        request_routing_rule_priority  = 100
      }
    }
  }
  expect_failures = [var.application_gateways]
}

# ----------------------------------------------------------
# 25. key_vaults
# ----------------------------------------------------------
run "key_vaults_empty_rejected" {
  command = plan
  variables { key_vaults = {} }
  expect_failures = [var.key_vaults]
}

# ----------------------------------------------------------
# 26. private_dns_zones
# ----------------------------------------------------------
run "private_dns_zones_empty_rejected" {
  command = plan
  variables { private_dns_zones = {} }
  expect_failures = [var.private_dns_zones]
}

# ----------------------------------------------------------
# 27. diagnostic_settings
# ----------------------------------------------------------
run "diagnostic_settings_empty_rejected" {
  command = plan
  variables { diagnostic_settings = {} }
  expect_failures = [var.diagnostic_settings]
}

run "diagnostic_settings_invalid_destination_rejected" {
  command = plan
  variables {
    diagnostic_settings = {
      firewall_diagnostics = {
        name                           = "nextops-dev-fw-diagnostics"
        target_resource_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/azureFirewalls/fw"
        log_analytics_destination_type = "InvalidDestination"
        metrics = [{ category = "AllMetrics" }]
        logs    = [{ category = "AzureFirewallApplicationRule" }]
      }
    }
  }
  expect_failures = [var.diagnostic_settings]
}