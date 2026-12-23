# ============================================================
# AZURE FIREWALL MODULE — AzureRM 5.16.0
# ============================================================
# Deploys Azure Firewall in Hub AzureFirewallSubnet.
# Supports Standard and Premium SKU tiers.
# ============================================================

resource "azurerm_firewall" "this" {
  for_each = var.firewalls

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  sku_name = each.value.sku_name
  sku_tier = each.value.sku_tier

  firewall_policy_id = each.value.firewall_policy_id
  private_ip_ranges  = each.value.private_ip_ranges
  zones              = each.value.zones

  dns_proxy_enabled = each.value.dns_proxy_enabled
  dns_servers       = each.value.dns_servers

  ip_configuration {
    name                 = "${each.value.name}-ipconfig"
    subnet_id            = var.subnets[each.value.subnet_key].id
    public_ip_address_id = var.public_ips[each.value.public_ip_key].id
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["AZFW_VNet", "AZFW_Hub"], each.value.sku_name)
      error_message = "sku_name must be 'AZFW_VNet' or 'AZFW_Hub'."
    }

    precondition {
      condition     = contains(["Standard", "Premium"], each.value.sku_tier)
      error_message = "sku_tier must be 'Standard' or 'Premium'."
    }

    precondition {
      condition = (
        each.value.sku_tier != "Premium" ||
        (each.value.firewall_policy_id != null && length(trimspace(each.value.firewall_policy_id)) > 0)
      )
      error_message = "Azure Firewall Premium requires a firewall_policy_id."
    }

    precondition {
      condition     = var.subnets[each.value.subnet_key].name == "AzureFirewallSubnet"
      error_message = "Azure Firewall must be deployed in a subnet named 'AzureFirewallSubnet'."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.public_ips), each.value.public_ip_key)
      error_message = "public_ip_key '${each.value.public_ip_key}' does not exist."
    }

    precondition {
      condition = alltrue([
        for z in each.value.zones :
        contains(["1", "2", "3"], z)
      ])
      error_message = "zones must contain only '1', '2', or '3'."
    }
  }
}