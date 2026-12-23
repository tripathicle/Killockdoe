# ============================================================
# SUBNET MODULE — AzureRM 5.16.0
# ============================================================
# Manages Azure Subnets within Hub and Spoke VNets.
#
# AzureRM 5.x notes:
#   - service_endpoints property REMOVED; use dynamic
#     "service_endpoint" block instead.
#   - default_outbound_access_enabled: true (default) allows
#     default outbound internet access. Set to false to force
#     all egress through Azure Firewall (recommended for spoke
#     subnets in a forced-tunnel architecture).
# ============================================================

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                 = each.value.name
  resource_group_name  = var.resource_groups[each.value.resource_group_key].name
  virtual_network_name = var.vnets[each.value.vnet_key].name
  address_prefixes     = each.value.address_prefixes

  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = each.value.private_link_service_network_policies_enabled
  default_outbound_access_enabled               = each.value.default_outbound_access_enabled

  # AzureRM 5.x: service_endpoints list -> dynamic service_endpoint block
  dynamic "service_endpoint" {
    for_each = each.value.service_endpoints
    content {
      service = service_endpoint.value
    }
  }

  # Optional subnet delegation (App Service / Container Apps / SQL MI, etc.)
  dynamic "delegation" {
    for_each = each.value.delegations
    content {
      name = delegation.value.name

      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }

  lifecycle {
    # ---- Name validation ----
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Subnet name must not be empty."
    }

    precondition {
      condition     = length(each.value.name) <= 80
      error_message = "Subnet name must be 80 characters or fewer."
    }

    # ---- CIDR validation ----
    precondition {
      condition     = length(each.value.address_prefixes) > 0
      error_message = "Subnet must define at least one address prefix CIDR."
    }

    precondition {
      condition = alltrue([
        for cidr in each.value.address_prefixes :
        can(cidrhost(cidr, 0))
      ])
      error_message = "Every address_prefixes entry must be a valid CIDR notation."
    }

    # ---- Azure Firewall / Bastion mandatory naming + size guardrails ----
    precondition {
      condition = (
        each.value.name != "AzureFirewallSubnet" ||
        (
          length(each.value.address_prefixes) > 0 &&
          tonumber(split("/", each.value.address_prefixes[0])[1]) <= 26
        )
      )
      error_message = "AzureFirewallSubnet must use a prefix of /26 or larger (e.g. /26, /25, /24, /23, ...)."
    }

    precondition {
      condition = (
        each.value.name != "AzureBastionSubnet" ||
        (
          length(each.value.address_prefixes) > 0 &&
          tonumber(split("/", each.value.address_prefixes[0])[1]) <= 26
        )
      )
      error_message = "AzureBastionSubnet must use a prefix of /26 or larger (e.g. /26, /25, /24, /23, ...)."
    }

    # ---- Reference integrity guardrails ----
    precondition {
      condition     = contains(keys(var.vnets), each.value.vnet_key)
      error_message = "vnet_key '${each.value.vnet_key}' does not exist in var.vnets."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }

    # ---- Policy enum guardrails ----
    precondition {
      condition = contains(
        ["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"],
        each.value.private_endpoint_network_policies
      )
      error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled, or RouteTableEnabled."
    }

    # ---- Service endpoint namespace guardrail ----
    precondition {
      condition = alltrue([
        for svc in each.value.service_endpoints :
        can(regex("^Microsoft\\.[A-Za-z]+$", svc))
      ])
      error_message = "Each service_endpoint must be a valid Azure service namespace (e.g. Microsoft.Storage, Microsoft.KeyVault)."
    }
  }
}