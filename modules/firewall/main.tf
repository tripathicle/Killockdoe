# ============================================================
# AZURE FIREWALL MODULE (Hub - Premium Support)
# ============================================================
# Deploys Azure Firewall in the Hub VNet AzureFirewallSubnet.
# Supports both Standard and Premium SKU tiers. For Premium,
# a Firewall Policy must be associated via firewall_policy_id.
# Used for forced-tunnel egress (0.0.0.0/0) from spoke workloads.
# ============================================================

resource "azurerm_firewall" "this" {
  for_each = var.firewalls

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  sku_name = each.value.sku_name # AZFW_VNet
  sku_tier = each.value.sku_tier # Standard or Premium

  firewall_policy_id = each.value.firewall_policy_id

  ip_configuration {
    name                 = "${each.value.name}-ipconfig"
    subnet_id            = var.subnets[each.value.subnet_key].id
    public_ip_address_id = var.public_ips[each.value.public_ip_key].id
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.subnet_key)) > 0
      error_message = "Firewall subnet_key must not be empty (must be AzureFirewallSubnet)."
    }
    precondition {
      condition     = contains(["Standard", "Premium"], each.value.sku_tier)
      error_message = "Firewall sku_tier must be 'Standard' or 'Premium'."
    }
    # Premium requires firewall_policy_id
    precondition {
      condition     = each.value.sku_tier != "Premium" || length(trimspace(each.value.firewall_policy_id)) > 0
      error_message = "Azure Firewall Premium requires a firewall_policy_id (Firewall Policy)."
    }
  }
}
