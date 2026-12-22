# ============================================================
# FRONT DOOR OUTPUTS
# ============================================================

output "front_doors" {
  description = "Map of Front Door key -> { id, name }"
  value = {
    for key, fd in azurerm_frontdoor.this :
    key => {
      id   = fd.id
      name = fd.name
    }
  }
}
