# ============================================================
# FRONT DOOR MODULE (Azure CDN Front Door Standard/Premium)
# ============================================================
# Azure Front Door Standard/Premium implemented via
# azurerm_cdn_frontdoor_* resources supported by AzureRM 5.x.
# Follows the same map(object) pattern as other modules.
# ============================================================

resource "azurerm_cdn_frontdoor_profile" "this" {
  for_each = var.front_doors

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  sku_name            = each.value.sku_name
  tags                = var.tags
}

resource "azurerm_cdn_frontdoor_endpoint" "this" {
  for_each = var.front_doors

  name                     = each.value.frontend_endpoint_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[each.key].id
  tags                     = var.tags
}

resource "azurerm_cdn_frontdoor_origin_group" "this" {
  for_each = var.front_doors

  name                     = "origin-group-${each.key}"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[each.key].id

  load_balancing {
  }
}

resource "azurerm_cdn_frontdoor_origin" "this" {
  for_each = var.front_doors

  name                           = "origin-${each.key}"
  cdn_frontdoor_origin_group_id  = azurerm_cdn_frontdoor_origin_group.this[each.key].id
  host_name                      = var.resource_groups[each.value.resource_group_key].name
  http_port                      = 80
  https_port                     = 443
  certificate_name_check_enabled = false
  priority                       = 1
  weight                         = 100
}

resource "azurerm_cdn_frontdoor_route" "this" {
  for_each = var.front_doors

  name                          = "route-${each.key}"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.this[each.key].id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.this[each.key].id
  supported_protocols           = ["Http", "Https"]
  patterns_to_match             = ["/*"]
  forwarding_protocol           = "MatchRequest"
}
