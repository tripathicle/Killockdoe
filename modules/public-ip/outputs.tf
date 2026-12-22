# ============================================================
# PUBLIC IP OUTPUTS
# ============================================================

output "public_ips" {
  description = "Map of public IP key -> { id, ip_address }"
  value = {
    for key, pip in azurerm_public_ip.this :
    key => {
      id         = pip.id
      ip_address = pip.ip_address
    }
  }
}
