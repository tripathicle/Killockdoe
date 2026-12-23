# ============================================================
# FRONT DOOR MODULE — OUTPUTS
# ============================================================

output "front_doors" {
  description = "Map of Front Door key -> { id, name, endpoint_host_name, origin_host_name }."
  value = {
    for key, fd in var.front_doors :
    key => {
      id                 = azurerm_cdn_frontdoor_profile.this[key].id
      name               = azurerm_cdn_frontdoor_profile.this[key].name
      endpoint_host_name = azurerm_cdn_frontdoor_endpoint.this[key].host_name
      origin_host_name   = fd.origin_host_name
    }
  }
}