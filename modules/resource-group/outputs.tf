# ============================================================
# RESOURCE GROUP MODULE — OUTPUTS
# ============================================================

output "resource_groups" {
  description = "Map of resource group key -> { id, name, location }. Consumed by downstream modules (vnet, subnet, nsg, etc.)."
  value = {
    for key, rg in azurerm_resource_group.this :
    key => {
      id       = rg.id
      name     = rg.name
      location = rg.location
    }
  }
}

output "resource_group_names" {
  description = "Map of resource group key -> name. Convenience output for modules that only need the name."
  value = {
    for key, rg in azurerm_resource_group.this :
    key => rg.name
  }
}

output "resource_group_ids" {
  description = "Map of resource group key -> Azure Resource ID. Convenience output for modules that only need the ID."
  value = {
    for key, rg in azurerm_resource_group.this :
    key => rg.id
  }
}