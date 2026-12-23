# ============================================================
# ROUTE TABLE MODULE — AzureRM 5.16.0
# ============================================================
# Manages Route Tables (UDR) for Hub-and-Spoke forced tunneling.
#
# AzureRM 5.x notes:
#   - next_hop_in_ip_address: only set when next_hop_type is
#     VirtualAppliance; otherwise MUST be null.
#   - bgp_route_propagation_enabled: set false on spoke route
#     tables to prevent BGP routes from bypassing UDRs.
# ============================================================

resource "azurerm_route_table" "this" {
  for_each = var.route_tables

  name                          = each.value.name
  location                      = var.resource_groups[each.value.resource_group_key].location
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  bgp_route_propagation_enabled = try(each.value.bgp_route_propagation_enabled, false)
  tags                          = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Route table name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }
  }
}

locals {
  all_routes = flatten([
    for rt_key, rt in var.route_tables : [
      for route_key, route in rt.routes : merge(
        { rt_key = rt_key, route_key = route_key },
        route
      )
    ]
  ])

  routes_map = {
    for r in local.all_routes : "${r.rt_key}::${r.route_key}" => r
  }
}

resource "azurerm_route" "this" {
  for_each = local.routes_map

  name                = each.value.route_key
  resource_group_name = var.resource_groups[var.route_tables[each.value.rt_key].resource_group_key].name
  route_table_name    = azurerm_route_table.this[each.value.rt_key].name
  address_prefix      = each.value.address_prefix
  next_hop_type       = each.value.next_hop_type

  # Critical: only set next_hop_in_ip_address when VirtualAppliance
  next_hop_in_ip_address = (
    each.value.next_hop_type == "VirtualAppliance"
    ? each.value.next_hop_ip_address
    : null
  )

  lifecycle {
    precondition {
      condition     = contains(["VirtualAppliance", "VirtualNetworkGateway", "VnetLocal", "Internet", "None"], each.value.next_hop_type)
      error_message = "next_hop_type must be VirtualAppliance, VirtualNetworkGateway, VnetLocal, Internet, or None."
    }

    precondition {
      condition     = can(cidrhost(each.value.address_prefix, 0))
      error_message = "address_prefix must be a valid CIDR notation."
    }

    precondition {
      condition = (
        each.value.next_hop_type != "VirtualAppliance" ||
        (try(each.value.next_hop_ip_address, null) != null &&
        trimspace(each.value.next_hop_ip_address) != "")
      )
      error_message = "next_hop_ip_address is required when next_hop_type is VirtualAppliance."
    }

    precondition {
      condition = (
        each.value.next_hop_type == "VirtualAppliance" ||
        try(each.value.next_hop_ip_address, null) == null
      )
      error_message = "next_hop_ip_address may only be set when next_hop_type is VirtualAppliance."
    }
  }
}