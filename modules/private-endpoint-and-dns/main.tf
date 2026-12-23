# ============================================================
# PRIVATE ACCESS MODULE — AzureRM 5.16.0
# ============================================================
# Manages Private DNS Zones, VNet Links, and Private Endpoints
# for enterprise private connectivity (Key Vault, Storage, etc.).
#
# AzureRM 5.x notes:
#   - Private Endpoint requires private_service_connection and
#     optional private_dns_zone_group.
#   - private_connection_resource_id must be a valid ARM ID.
# ============================================================

resource "azurerm_private_dns_zone" "this" {
  for_each = var.private_dns_zones

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Private DNS Zone name must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = var.private_dns_zone_vnet_links

  name                  = "${each.value.dns_zone_key}-link-${each.value.vnet_key}"
  private_dns_zone_id   = azurerm_private_dns_zone.this[each.value.dns_zone_key].id
  virtual_network_id    = var.vnets[each.value.vnet_key].id
  registration_enabled  = each.value.registration

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.private_dns_zones), each.value.dns_zone_key)
      error_message = "dns_zone_key '${each.value.dns_zone_key}' does not exist in var.private_dns_zones."
    }

    precondition {
      condition     = contains(keys(var.vnets), each.value.vnet_key)
      error_message = "vnet_key '${each.value.vnet_key}' does not exist in var.vnets."
    }
  }
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  subnet_id = var.subnets[each.value.subnet_key].id

  private_service_connection {
    name                           = each.value.private_service_connection.name
    private_connection_resource_id = each.value.private_service_connection.private_connection_resource_id
    subresource_names              = each.value.private_service_connection.subresource_names
    is_manual_connection           = each.value.private_service_connection.is_manual_connection
  }

  private_dns_zone_group {
    name = each.value.private_dns_zone_group.name
    private_dns_zone_ids = [
      azurerm_private_dns_zone.this[each.value.private_dns_zone_group.dns_zone_key].id
    ]
  }

  tags = var.common_tags

  lifecycle {
    # ---- Subnet name guardrail ----
    precondition {
      condition     = var.subnets[each.value.subnet_key].name == "snet-private-endpoint"
      error_message = "Private Endpoints must be deployed in subnet 'snet-private-endpoint'."
    }

    # ---- Reference integrity ----
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.private_dns_zones), each.value.private_dns_zone_group.dns_zone_key)
      error_message = "dns_zone_key '${each.value.private_dns_zone_group.dns_zone_key}' does not exist in var.private_dns_zones."
    }

    # ---- Manual connection guardrail ----
    precondition {
      condition     = each.value.private_service_connection.is_manual_connection == false
      error_message = "is_manual_connection must be false for in-subscription private endpoints."
    }
  }
}