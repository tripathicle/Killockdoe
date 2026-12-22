# ============================================================
# NETWORK INTERFACE MODULE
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
    public_ip_address_id          = try(var.public_ips[each.value.ip_configuration.public_ip_key].id, null)
  }

  tags = var.tags
}
