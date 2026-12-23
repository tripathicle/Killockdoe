# ============================================================
# NSG MODULE — OUTPUTS
# ============================================================

output "network_security_groups" {
  description = "Map of NSG key -> { id, name, resource_group_name }. Consumed by nsg-association."
  value = {
    for key, nsg in azurerm_network_security_group.this :
    key => {
      id                  = nsg.id
      name                = nsg.name
      resource_group_name = nsg.resource_group_name
    }
  }
}

output "security_rules" {
  description = "Map of 'nsg_key::rule_key' -> { id, name, priority, direction, access, protocol }. For audit and diagnostics."
  value = {
    for key, rule in azurerm_network_security_rule.this :
    key => {
      id        = rule.id
      name      = rule.name
      priority  = rule.priority
      direction = rule.direction
      access    = rule.access
      protocol  = rule.protocol
    }
  }
}