# ============================================================
# APPLICATION GATEWAY OUTPUTS
# ============================================================

output "application_gateways" {
  description = "Map of AGW key -> { id, name, frontend_public_ip }"
  value = {
    for key, agw in azurerm_application_gateway.this :
    key => {
      id                 = agw.id
      name               = agw.name
      frontend_public_ip = azurerm_public_ip.agw[key].ip_address
    }
  }
}
