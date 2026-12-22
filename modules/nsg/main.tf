# ============================================================
# NSG MODULE (Hub-and-Spoke)
# ============================================================
# Network Security Groups with documented rules.
# Every rule documents: source, destination, port, protocol, purpose.
# Fixed port mismatches: Hub AGW -> Frontend (80/443), Hub AGW -> Backend (/api/* 3000/8000).
# ============================================================

resource "azurerm_network_security_group" "this" {
  for_each = var.network_security_groups

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "NSG name must not be empty."
    }
  }
}

locals {
  all_nsg_rules = flatten([
    for nsg_key, nsg in var.network_security_groups : [
      for rule_key, rule in nsg.security_rules : merge({
        nsg_key  = nsg_key
        rule_key = rule_key
      }, rule)
    ]
  ])
}

resource "azurerm_network_security_rule" "this" {
  for_each = {
    for r in local.all_nsg_rules : "${r.nsg_key}::${r.rule_key}" => r
  }

  name                         = each.value.name
  priority                     = each.value.priority
  direction                    = each.value.direction
  access                       = each.value.access
  protocol                     = each.value.protocol
  source_port_range            = each.value.source_port_range
  destination_port_range       = each.value.destination_port_range
  source_address_prefix        = each.value.source_address_prefix
  destination_address_prefix   = each.value.destination_address_prefix
  source_address_prefixes      = each.value.source_address_prefixes
  destination_address_prefixes = each.value.destination_address_prefixes
  description                  = each.value.description
  resource_group_name          = var.resource_groups[each.value.resource_group_key].name
  network_security_group_name  = azurerm_network_security_group.this[each.value.nsg_key].name

  lifecycle {
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 4096
      error_message = "NSG rule priority must be between 100 and 4096."
    }
    precondition {
      condition     = contains(["Inbound", "Outbound"], each.value.direction)
      error_message = "NSG rule direction must be 'Inbound' or 'Outbound'."
    }
    precondition {
      condition     = contains(["Allow", "Deny"], each.value.access)
      error_message = "NSG rule access must be 'Allow' or 'Deny'."
    }
    precondition {
      condition     = contains(["Tcp", "Udp", "*"], each.value.protocol)
      error_message = "NSG rule protocol must be 'Tcp', 'Udp', or '*'."
    }
    precondition {
      condition     = length(trimspace(each.value.description)) > 0
      error_message = "Every NSG rule must have a non-empty description documenting source/dest/port/protocol/purpose."
    }
    # Security guardrail: Prevent unrestricted SSH (22) or RDP (3389) from internet (*)
    precondition {
      condition = (
        each.value.direction != "Inbound" ||
        each.value.access != "Allow" ||
        each.value.source_address_prefix != "*" ||
        !contains(["22", "3389"], each.value.destination_port_range)
      )
      error_message = "Security guardrail: Inbound Allow rules for SSH (22) or RDP (3389) must not use source_address_prefix '*'. Use Azure Bastion instead."
    }
    # Security guardrail: Prevent unrestricted database ports from internet
    precondition {
      condition = (
        each.value.direction != "Inbound" ||
        each.value.access != "Allow" ||
        each.value.source_address_prefix != "*" ||
        !contains(["5432", "5672", "1433", "3306", "6379"], each.value.destination_port_range)
      )
      error_message = "Security guardrail: Inbound Allow rules for database ports (5432, 5672, 1433, 3306, 6379) must not use source_address_prefix '*'. Restrict to specific subnet CIDRs."
    }
  }
}
