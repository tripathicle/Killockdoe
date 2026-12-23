# ============================================================
# VNET PEERING MODULE — AzureRM 5.16.0
# ============================================================
# Manages bidirectional VNet Peering (Hub-to-Spoke and Spoke-to-Hub).
#
# AzureRM 5.x notes:
#   - peer_complete_virtual_networks_enabled: default true.
#     Set false for subnet-level peering.
#   - only_ipv6_peering_enabled: for IPv6-only subnet peering.
#   - Gateway transit pairing: allow_gateway_transit on one side
#     requires use_remote_gateways on the other.
# ============================================================

resource "azurerm_virtual_network_peering" "this" {
  for_each = var.vnet_peerings

  name                      = each.value.name
  resource_group_name       = var.resource_groups[each.value.source_vnet_resource_group_key].name
  virtual_network_name      = var.vnets[each.value.source_vnet_key].name
  remote_virtual_network_id = var.remote_vnet_ids[each.key]

  allow_virtual_network_access = each.value.allow_virtual_network_access
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic
  allow_gateway_transit        = each.value.allow_gateway_transit
  use_remote_gateways          = each.value.use_remote_gateways

  peer_complete_virtual_networks_enabled = try(each.value.peer_complete_virtual_networks_enabled, true)
  only_ipv6_peering_enabled              = try(each.value.only_ipv6_peering_enabled, false)

  lifecycle {
    # ---- Reference integrity guardrails ----
    precondition {
      condition     = contains(keys(var.vnets), each.value.source_vnet_key)
      error_message = "source_vnet_key '${each.value.source_vnet_key}' does not exist in var.vnets."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.source_vnet_resource_group_key)
      error_message = "source_vnet_resource_group_key '${each.value.source_vnet_resource_group_key}' does not exist in var.resource_groups."
    }

    precondition {
      condition     = contains(keys(var.remote_vnet_ids), each.key)
      error_message = "Peering key '${each.key}' does not exist in var.remote_vnet_ids. Add a corresponding remote VNet ID entry in locals.tf."
    }

    # ---- Self-peering guardrail ----
    precondition {
      condition     = each.value.source_vnet_key != each.value.remote_vnet_key
      error_message = "source_vnet_key and remote_vnet_key must be different (cannot peer a VNet to itself)."
    }

    # ---- Gateway transit pairing guardrail ----
    precondition {
      condition = (
        !each.value.use_remote_gateways ||
        each.value.allow_forwarded_traffic
      )
      error_message = "use_remote_gateways = true requires allow_forwarded_traffic = true on the same peering."
    }
  }
}