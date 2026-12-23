# ============================================================
# AZURE FIREWALL POLICY MODULE — OUTPUTS
# ============================================================

output "firewall_policies" {
  description = "Map of Firewall Policy key -> { id, name }. Consumed by module.firewall."
  value = {
    for key, fp in azurerm_firewall_policy.this :
    key => {
      id   = fp.id
      name = fp.name
    }
  }
}

output "network_rule_collection_groups" {
  description = "Map of Network Rule Collection Group key -> { id, name }."
  value = {
    for key, rcg in azurerm_firewall_policy_rule_collection_group.network :
    key => {
      id   = rcg.id
      name = rcg.name
    }
  }
}

output "application_rule_collection_groups" {
  description = "Map of Application Rule Collection Group key -> { id, name }."
  value = {
    for key, rcg in azurerm_firewall_policy_rule_collection_group.application :
    key => {
      id   = rcg.id
      name = rcg.name
    }
  }
}

output "nat_rule_collection_groups" {
  description = "Map of NAT Rule Collection Group key -> { id, name }."
  value = {
    for key, rcg in azurerm_firewall_policy_rule_collection_group.nat :
    key => {
      id   = rcg.id
      name = rcg.name
    }
  }
}