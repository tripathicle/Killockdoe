# ============================================================
# PUBLIC IP MODULE — AzureRM 5.16.0
# ============================================================
# Manages Azure Public IP addresses for Hub resources:
#   - Application Gateway (zone-redundant)
#   - Azure Bastion (zone-redundant)
#   - Azure Firewall (regional, no zones)
#
# AzureRM 5.x notes:
#   - Basic SKU retired Sept 30, 2025. Only Standard/StandardV2.
#   - Dynamic allocation unavailable for new public IPs.
#   - Standard SKU is secure-by-default: inbound traffic blocked
#     until NSG explicitly allows it.
# ============================================================

resource "azurerm_public_ip" "this" {
  for_each = var.public_ips

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  allocation_method = each.value.allocation_method
  sku               = each.value.sku
  sku_tier          = try(each.value.sku_tier, "Regional")
  ip_version        = try(each.value.ip_version, "IPv4")
  zones             = each.value.zones

  idle_timeout_in_minutes = try(each.value.idle_timeout_in_minutes, 4)
  domain_name_label       = try(each.value.domain_name_label, null)

  ddos_protection_mode = try(each.value.ddos_protection_mode, "VirtualNetworkInherited")
  ddos_protection_plan_id = (
    try(each.value.ddos_protection_mode, "VirtualNetworkInherited") == "Enabled"
    ? try(each.value.ddos_protection_plan_id, null)
    : null
  )

  ip_tags = try(each.value.ip_tags, null)

  tags = var.common_tags

  lifecycle {
    # ---- SKU guardrail: Basic retired ----
    precondition {
      condition     = contains(["Standard", "StandardV2"], each.value.sku)
      error_message = "Public IP SKU must be 'Standard' or 'StandardV2'. Basic SKU was retired on Sept 30, 2025."
    }

    # ---- Allocation guardrail: Static only ----
    precondition {
      condition     = each.value.allocation_method == "Static"
      error_message = "allocation_method must be 'Static'. Dynamic allocation is not available for new public IPs (Basic SKU retired)."
    }

    # ---- Zones guardrail: Standard SKU only ----
    precondition {
      condition = (
        length(each.value.zones) == 0 ||
        each.value.sku == "Standard" || each.value.sku == "StandardV2"
      )
      error_message = "Availability Zones are only supported with Standard/StandardV2 SKU."
    }

    # ---- Zone values guardrail ----
    precondition {
      condition = alltrue([
        for z in each.value.zones :
        contains(["1", "2", "3"], z)
      ])
      error_message = "zones must contain only '1', '2', or '3'."
    }

    # ---- RG key integrity ----
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }

    # ---- DDoS guardrail ----
    precondition {
      condition = (
        each.value.ddos_protection_mode != "Enabled" ||
        try(each.value.ddos_protection_plan_id, null) != null
      )
      error_message = "ddos_protection_plan_id is required when ddos_protection_mode is 'Enabled'."
    }
  }
}