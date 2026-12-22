# ============================================================
# PRIVATE ACCESS OUTPUTS
# ============================================================

output "private_access" {
  description = "Private access resources (DNS zones, VNet links, private endpoints)"
  value = {
    private_dns_zones = {
      for key, zone in azurerm_private_dns_zone.this :
      key => {
        id   = zone.id
        name = zone.name
      }
    }
    private_dns_zone_vnet_links = {
      for key, link in azurerm_private_dns_zone_virtual_network_link.this :
      key => {
        id   = link.id
        name = link.name
      }
    }
    private_endpoints = {
      for key, pe in azurerm_private_endpoint.this :
      key => {
        id   = pe.id
        name = pe.name
      }
    }
  }
}
