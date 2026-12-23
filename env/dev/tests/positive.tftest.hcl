run "subnets_cidr_valid" {
  command = plan
  variables {
    subnets = {
      hub_firewall = {
        name               = "AzureFirewallSubnet"
        vnet_key           = "hub"
        resource_group_key = "hub"
        address_prefixes   = ["10.0.1.0/24"]
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }
  assert {
    condition     = can(cidrhost(var.subnets["hub_firewall"].address_prefixes[0], 0))
    error_message = "Subnet CIDR must be valid."
  }
}

run "subnets_policy_valid" {
  command = plan
  variables {
    subnets = {
      hub_firewall = {
        name                                          = "AzureFirewallSubnet"
        vnet_key                                      = "hub"
        resource_group_key                            = "hub"
        address_prefixes                              = ["10.0.1.0/24"]
        private_endpoint_network_policies             = "Disabled"
        private_link_service_network_policies_enabled = false
      }
      spoke_frontend = {
        name               = "snet-frontend"
        vnet_key           = "spoke"
        resource_group_key = "spoke"
        address_prefixes   = ["10.10.1.0/24"]
      }
    }
  }
  assert {
    condition     = contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], var.subnets["hub_firewall"].private_endpoint_network_policies)
    error_message = "Subnet policy must be valid."
  }
}