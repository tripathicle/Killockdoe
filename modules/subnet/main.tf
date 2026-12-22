# ============================================================
# SUBNET MODULE (Hub-and-Spoke)
# ============================================================
# Supports standard workload subnets plus AzureFirewallSubnet and
# AzureBastionSubnet required for Hub-and-Spoke Landing Zone.
# Each subnet is a map(object) entry keyed by a stable logical key.
# ============================================================

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                 = each.value.name
  resource_group_name  = var.resource_groups[each.value.resource_group_key].name
  virtual_network_name = var.vnets[each.value.vnet_key].name
  address_prefixes     = each.value.address_prefixes

  # Private endpoint network policies (standard subnets only)
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = each.value.private_link_service_network_policies_enabled

}
