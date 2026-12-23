# ============================================================
# AZURE FIREWALL POLICY MODULE — AzureRM 5.16.0
# ============================================================
# Premium Firewall Policy with Network/Application/NAT rule
# collection groups. Actual rules are defined inside each
# rule collection block via dynamic blocks.
# ============================================================

resource "azurerm_firewall_policy" "this" {
  for_each = var.firewall_policies

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  sku = each.value.sku_tier

  threat_intelligence_mode = each.value.threat_intelligence_mode

  # Premium: DNS proxy
  dns {
    proxy_enabled = each.value.dns_proxy_enabled
    servers       = each.value.dns_proxy_ip_addresses
  }

  # Premium: IDPS
  intrusion_detection {
    mode = each.value.idps_mode
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["Premium"], each.value.sku_tier)
      error_message = "Firewall Policy sku_tier must be 'Premium'."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(["Alert", "Deny", "Off"], each.value.threat_intelligence_mode)
      error_message = "threat_intelligence_mode must be 'Alert', 'Deny', or 'Off'."
    }

    precondition {
      condition     = contains(["Deny", "Alert"], each.value.idps_mode)
      error_message = "idps_mode must be 'Deny' or 'Alert'."
    }
  }
}

# ---- Network Rule Collection Groups ----
resource "azurerm_firewall_policy_rule_collection_group" "network" {
  for_each = var.firewall_policy_network_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  dynamic "network_rule_collection" {
    for_each = each.value.rule_collections
    content {
      name     = network_rule_collection.value.name
      priority = network_rule_collection.value.priority
      action   = network_rule_collection.value.action

      dynamic "rule" {
        for_each = network_rule_collection.value.rules
        content {
          name                  = rule.value.name
          description           = rule.value.description
          protocols             = rule.value.protocols
          source_addresses      = rule.value.source_addresses
          destination_addresses = rule.value.destination_addresses
          destination_ports     = rule.value.destination_ports
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "Network rule collection group priority must be between 100 and 65000."
    }

    precondition {
      condition     = contains(keys(var.firewall_policies), each.value.policy_key)
      error_message = "policy_key '${each.value.policy_key}' does not exist in var.firewall_policies."
    }
  }
}

# ---- Application Rule Collection Groups ----
resource "azurerm_firewall_policy_rule_collection_group" "application" {
  for_each = var.firewall_policy_application_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  dynamic "application_rule_collection" {
    for_each = each.value.rule_collections
    content {
      name     = application_rule_collection.value.name
      priority = application_rule_collection.value.priority
      action   = application_rule_collection.value.action

      dynamic "rule" {
        for_each = application_rule_collection.value.rules
        content {
          name              = rule.value.name
          description       = rule.value.description
          source_addresses  = rule.value.source_addresses
          destination_fqdns = rule.value.destination_fqdns

          dynamic "protocols" {
            for_each = rule.value.protocols
            content {
              type = protocols.value.protocol_type
              port = protocols.value.port
            }
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "Application rule collection group priority must be between 100 and 65000."
    }

    precondition {
      condition     = contains(keys(var.firewall_policies), each.value.policy_key)
      error_message = "policy_key '${each.value.policy_key}' does not exist in var.firewall_policies."
    }
  }
}

# ---- NAT Rule Collection Groups ----
resource "azurerm_firewall_policy_rule_collection_group" "nat" {
  for_each = var.firewall_policy_nat_rule_collection_groups

  name               = each.value.name
  firewall_policy_id = azurerm_firewall_policy.this[each.value.policy_key].id
  priority           = each.value.priority

  dynamic "nat_rule_collection" {
    for_each = each.value.rule_collections
    content {
      name     = nat_rule_collection.value.name
      priority = nat_rule_collection.value.priority
      action   = nat_rule_collection.value.action

      dynamic "rule" {
        for_each = nat_rule_collection.value.rules
        content {
          name                 = rule.value.name
          description          = rule.value.description
          source_addresses     = rule.value.source_addresses
          destination_address  = rule.value.destination_address
          destination_ports    = rule.value.destination_ports
          translated_address   = rule.value.translated_address
          translated_port      = rule.value.translated_port
          protocols            = rule.value.protocols
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 65000
      error_message = "NAT rule collection group priority must be between 100 and 65000."
    }

    precondition {
      condition     = contains(keys(var.firewall_policies), each.value.policy_key)
      error_message = "policy_key '${each.value.policy_key}' does not exist in var.firewall_policies."
    }
  }
}