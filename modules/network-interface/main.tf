# ============================================================
# NETWORK INTERFACE MODULE — AzureRM 5.16.0
# ============================================================
# Manages Azure Network Interfaces for spoke VMs.
#
# AzureRM 5.x notes:
#   - ip_configuration supports `primary` flag (required when
#     multiple IP configurations exist).
#   - public_ip_address_id is optional; must be null when no
#     public IP is attached.
# ============================================================

resource "azurerm_network_interface" "this" {
  for_each = var.network_interfaces

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  ip_configuration {
    name                          = each.value.ip_configuration.name
    subnet_id                     = var.subnets[each.value.subnet_key].id
    private_ip_address_allocation = each.value.ip_configuration.private_ip_address_allocation
    private_ip_address            = try(each.value.ip_configuration.private_ip_address, null)

    # Safe public IP resolution: only index when key is non-empty
    # and exists in var.public_ips. Avoids "Invalid index" error.
    public_ip_address_id = (
      try(each.value.ip_configuration.public_ip_key, "") != "" &&
      contains(keys(var.public_ips), each.value.ip_configuration.public_ip_key)
      ? var.public_ips[each.value.ip_configuration.public_ip_key].id
      : null
    )

    primary = try(each.value.ip_configuration.primary, true)
  }

  tags = var.common_tags

  lifecycle {
    # ---- Reference integrity guardrails ----
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist in var.subnets."
    }

    # ---- Static IP requires private_ip_address ----
    precondition {
      condition = (
        each.value.ip_configuration.private_ip_address_allocation != "Static" ||
        try(each.value.ip_configuration.private_ip_address, null) != null
      )
      error_message = "private_ip_address is required when private_ip_address_allocation is 'Static'."
    }

    # ---- Public IP key must exist when provided ----
    precondition {
      condition = (
        try(each.value.ip_configuration.public_ip_key, "") == "" ||
        contains(keys(var.public_ips), each.value.ip_configuration.public_ip_key)
      )
      error_message = "public_ip_key '${try(each.value.ip_configuration.public_ip_key, "")}' does not exist in var.public_ips."
    }
  }
}