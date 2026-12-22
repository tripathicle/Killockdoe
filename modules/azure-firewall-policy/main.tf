# ============================================================
# AZURE FIREWALL POLICY MODULE (Premium)
# ============================================================
# Deploys an Azure Firewall Premium Policy.
# Rule collection groups are defined as container resources;
# individual rules are managed via the Azure Portal or separate
# resource definitions once the correct azurerm 5.x schema is
# confirmed for the specific rule collection type.
# ============================================================

resource "azurerm_firewall_policy" "this" {
  for_each = var.firewall_policies

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.location

  sku = each.value.sku_tier # Premium

  threat_intelligence_mode = each.value.threat_intelligence_mode

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["Premium"], each.value.sku_tier)
      error_message = "Firewall Policy sku_tier must be 'Premium'."
    }
  }
}

# Rule Collection Groups - Network Rules (Filter)
# Container resources; rules configured via Azure Portal or
# separate resource definitions once azurerm 5.x schema is confirmed.
resource "azurerm_firewall_policy_rule_collection_group" "network" {
  for_each = var.firewall_policy_network_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "Network rule collection group priority must be between 100 and 65000."
    }
    precondition {
      condition     = contains(["Allow", "Deny"], each.value.action)
      error_message = "Network rule collection group action must be 'Allow' or 'Deny'."
    }
  }
}

# Rule Collection Groups - Application Rules (Filter)
resource "azurerm_firewall_policy_rule_collection_group" "application" {
  for_each = var.firewall_policy_application_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "Application rule collection group priority must be between 100 and 65000."
    }
    precondition {
      condition     = contains(["Allow", "Deny"], each.value.action)
      error_message = "Application rule collection group action must be 'Allow' or 'Deny'."
    }
  }
}

# Rule Collection Groups - NAT Rules (DNAT/SNAT)
resource "azurerm_firewall_policy_rule_collection_group" "nat" {
  for_each = var.firewall_policy_nat_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "NAT rule collection group priority must be between 100 and 65000."
    }
    precondition {
      condition     = contains(["Dnat", "Snat"], each.value.action)
      error_message = "NAT rule collection group action must be 'Dnat' or 'Snat'."
    }
  }
}
