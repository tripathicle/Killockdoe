# ============================================================
# PUBLIC IP MODULE — OUTPUTS
# ============================================================

output "public_ips" {
  description = "Map of public IP key -> { id, name, ip_address, fqdn, zones, sku }. Consumed by AGW, Bastion, and Firewall modules."
  value = {
    for key, pip in azurerm_public_ip.this :
    key => {
      id         = pip.id
      name       = pip.name
      ip_address = pip.ip_address
      fqdn       = pip.fqdn
      zones      = pip.zones
      sku        = pip.sku
    }
  }
}