# ============================================================
# FRONT DOOR OUTPUTS
# ============================================================

output "front_doors" {
  description = "Map of Front Door key -> { id, name, endpoint }"
  value = {
    for key, _ in var.front_doors :
    key => {
      id       = azurerm_cdn_frontdoor_profile.this[key].id
      name     = azurerm_cdn_frontdoor_profile.this[key].name
      endpoint = azurerm_cdn_frontdoor_endpoint.this[key].host_name
    }
  }
}
