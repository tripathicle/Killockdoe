# ============================================================
# NSG MODULE — AzureRM 5.16.0
# ============================================================
# Manages Network Security Groups and their rules via
# azurerm_network_security_group + azurerm_network_security_rule.
#
# Design notes:
#   - Rules are flattened to a single map keyed "nsg_key::rule_key"
#     so each rule has a stable Terraform address.
#   - Guardrails prevent unrestricted public SSH/RDP and
#     database ports.
#   - Every rule must have a non-empty description.
# ============================================================

resource "azurerm_network_security_group" "this" {
  for_each = var.network_security_groups

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "NSG name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }
  }
}

# Flatten nested map: nsg_key::rule_key -> rule
locals {
  nsg_rules_flat = merge([
    for nsg_key, nsg in var.network_security_groups : {
      for rule_key, rule in nsg.security_rules :
      "${nsg_key}::${rule_key}" => merge(
        { nsg_key = nsg_key, rule_key = rule_key },
        rule
      )
    }
  ]...)
}

resource "azurerm_network_security_rule" "this" {
  for_each = local.nsg_rules_flat

  name                         = each.value.name
  priority                     = each.value.priority
  direction                    = each.value.direction
  access                       = each.value.access
  protocol                     = each.value.protocol
  source_port_range            = try(each.value.source_port_range, "*")
  destination_port_range       = try(each.value.destination_port_range, "*")
  source_address_prefix        = try(each.value.source_address_prefix, null)
  destination_address_prefix   = try(each.value.destination_address_prefix, null)
  source_address_prefixes      = try(each.value.source_address_prefixes, null)
  destination_address_prefixes = try(each.value.destination_address_prefixes, null)
  description                  = each.value.description

  resource_group_name         = var.resource_groups[var.network_security_groups[each.value.nsg_key].resource_group_key].name
  network_security_group_name = azurerm_network_security_group.this[each.value.nsg_key].name

  lifecycle {
    # ---- Azure limit guardrails ----
    precondition {
      condition     = each.value.priority >= 100 && each.value.priority <= 4096
      error_message = "NSG rule priority must be between 100 and 4096."
    }

    precondition {
      condition     = contains(["Inbound", "Outbound"], each.value.direction)
      error_message = "direction must be 'Inbound' or 'Outbound'."
    }

    precondition {
      condition     = contains(["Allow", "Deny"], each.value.access)
      error_message = "access must be 'Allow' or 'Deny'."
    }

    precondition {
      condition     = contains(["Tcp", "Udp", "Icmp", "*"], each.value.protocol)
      error_message = "protocol must be 'Tcp', 'Udp', 'Icmp', or '*'."
    }

    precondition {
      condition     = length(trimspace(each.value.description)) > 0
      error_message = "Every NSG rule must have a non-empty description."
    }

    # ---- Exactly-one prefix guardrails ----
    precondition {
      condition = (
        (try(each.value.source_address_prefix, null) != null) !=
        (try(each.value.source_address_prefixes, null) != null)
      )
      error_message = "Set exactly one of source_address_prefix or source_address_prefixes."
    }

    precondition {
      condition = (
        (try(each.value.destination_address_prefix, null) != null) !=
        (try(each.value.destination_address_prefixes, null) != null)
      )
      error_message = "Set exactly one of destination_address_prefix or destination_address_prefixes."
    }

    # ---- Security guardrail: no public SSH/RDP ----
    precondition {
      condition = (
        each.value.direction != "Inbound" ||
        each.value.access != "Allow" ||
        !(
          try(each.value.source_address_prefix, null) == "*" ||
          contains(coalesce(each.value.source_address_prefixes, []), "*")
        ) ||
        !contains(["22", "3389"], coalesce(each.value.destination_port_range, ""))
      )
      error_message = "Security guardrail: Inbound Allow rules for SSH (22) or RDP (3389) must not use source_address_prefix '*'. Use Azure Bastion or a specific CIDR."
    }

    # ---- Security guardrail: no public database ports ----
    precondition {
      condition = (
        each.value.direction != "Inbound" ||
        each.value.access != "Allow" ||
        !(
          try(each.value.source_address_prefix, null) == "*" ||
          contains(coalesce(each.value.source_address_prefixes, []), "*")
        ) ||
        !contains(["5432", "5672", "1433", "3306", "6379"], coalesce(each.value.destination_port_range, ""))
      )
      error_message = "Security guardrail: Inbound Allow rules for database ports (5432, 5672, 1433, 3306, 6379) must not use source_address_prefix '*'. Restrict to specific subnet CIDRs."
    }

    # ---- Port range format guardrail ----
    precondition {
      condition = (
        coalesce(each.value.destination_port_range, "*") == "*" ||
        can(regex("^\\d+(-\\d+)?$", coalesce(each.value.destination_port_range, "*")))
      )
      error_message = "destination_port_range must be '*', a single port (e.g. '443'), or a range (e.g. '8000-8010')."
    }
  }
}