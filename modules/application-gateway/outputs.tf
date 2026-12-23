output "application_gateways" {
  description = "Map of AGW key -> { id, name, frontend_public_ip, waf_policy_id }."
  value = {
    for key, agw in azurerm_application_gateway.this :
    key => {
      id                 = agw.id
      name               = agw.name
      frontend_public_ip = var.public_ips[var.application_gateways[key].public_ip_key].ip_address
      waf_policy_id      = azurerm_web_application_firewall_policy.this[key].id
    }
  }
}