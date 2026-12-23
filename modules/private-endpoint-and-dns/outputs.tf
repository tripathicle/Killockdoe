# ============================================================
# PRIVATE ACCESS MODULE — OUTPUTS
# ============================================================

output "private_dns_zones" {
  description = "Map of Private DNS Zone key -> { id, name }."
  value = {
    for key, zone in azurerm_private_dns_zone.this :
    key => {
      id   = zone.id
      name = zone.name
    }
  }
}

output "private_dns_zone_vnet_links" {
  description = "Map of VNet Link key -> { id, name }."
  value = {
    for key, link in azurerm_private_dns_zone_virtual_network_link.this :
    key => {
      id   = link.id
      name = link.name
    }
  }
}

output "private_endpoints" {
  description = "Map of Private Endpoint key -> { id, name, private_ip_address }."
  value = {
    for key, pe in azurerm_private_endpoint.this :
    key => {
      id                 = pe.id
      name               = pe.name
      private_ip_address = pe.private_service_connection[0].private_ip_address
    }
  }
}

output "private_access" {
  description = "Aggregated output of all private access resources."
  value = {
    private_dns_zones           = { for k, z in azurerm_private_dns_zone.this : k => { id = z.id, name = z.name } }
    private_dns_zone_vnet_links = { for k, l in azurerm_private_dns_zone_virtual_network_link.this : k => { id = l.id, name = l.name } }
    private_endpoints           = { for k, pe in azurerm_private_endpoint.this : k => { id = pe.id, name = pe.name } }
  }
}