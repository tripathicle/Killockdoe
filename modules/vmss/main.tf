# ============================================================
# VM SCALE SET MODULE (Stateless Frontend/Backend Tiers)
# ============================================================
# Optional migration path from single VMs to VMSS for stateless tiers.
# Includes health probes, load balancer integration, and Availability Zones.
#
# NOTE: azurerm 5.x VMSS schema differs from earlier versions.
# This module provides a simplified structure. Adjust per provider version.
# ============================================================

resource "azurerm_public_ip" "vmss" {
  for_each = var.vmss_scale_sets

  name                = "${each.value.name}-pip"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.common_tags
}

resource "azurerm_lb" "vmss_lb" {
  for_each = var.vmss_scale_sets

  name                = "${each.value.name}-lb"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "lb-frontend"
    public_ip_address_id = azurerm_public_ip.vmss[each.key].id
  }

  tags = var.common_tags
}

resource "azurerm_lb_backend_address_pool" "vmss_lb" {
  for_each = var.vmss_scale_sets

  loadbalancer_id = azurerm_lb.vmss_lb[each.key].id
  name            = "vmss-backend-pool"
}
