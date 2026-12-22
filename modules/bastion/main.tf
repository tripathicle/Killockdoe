# ============================================================
# AZURE BASTION MODULE (Hub)
# ============================================================
# Deployed in Hub VNet AzureBastionSubnet across Availability Zones.
# Secure VM administration without public SSH exposure.
# ============================================================

resource "azurerm_public_ip" "bastion" {
  for_each = var.bastions

  name                = "${each.value.name}-pip"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = each.value.zones # ["1", "2", "3"]
  tags                = var.common_tags
}

resource "azurerm_bastion_host" "this" {
  for_each = var.bastions

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  sku = each.value.sku

  ip_configuration {
    name                 = "${each.value.name}-ip"
    subnet_id            = var.subnets[each.value.subnet_key].id # AzureBastionSubnet
    public_ip_address_id = azurerm_public_ip.bastion[each.key].id
  }

  copy_paste_enabled     = each.value.copy_paste_enabled
  file_copy_enabled      = each.value.file_copy_enabled
  ip_connect_enabled     = each.value.ip_connect_enabled
  shareable_link_enabled = each.value.shareable_link_enabled
  tunneling_enabled      = each.value.tunneling_enabled

  tags = var.common_tags
}
