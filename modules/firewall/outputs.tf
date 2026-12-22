# ============================================================
# FIREWALL OUTPUTS
# ============================================================

output "firewalls" {
  description = "Map of firewall key -> { id, name, private_ip, public_ip, firewall_policy_id }"
  value = {
    for key, fw in azurerm_firewall.this :
    key => {
      id                 = fw.id
      name               = fw.name
      private_ip         = fw.ip_configuration.0.private_ip_address
      public_ip          = fw.ip_configuration.0.public_ip_address_id
      firewall_policy_id = fw.firewall_policy_id
    }
  }
}
