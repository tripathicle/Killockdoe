# ============================================================
# AZURE FIREWALL MODULE — OUTPUTS
# ============================================================

output "firewalls" {
  description = "Map of firewall key -> { id, name, private_ip, public_ip_id, firewall_policy_id }. Consumed by route-table and diagnostics."
  value = {
    for key, fw in azurerm_firewall.this :
    key => {
      id                 = fw.id
      name               = fw.name
      private_ip         = fw.ip_configuration[0].private_ip_address
      public_ip_id       = fw.ip_configuration[0].public_ip_address_id
      firewall_policy_id = fw.firewall_policy_id
    }
  }
}