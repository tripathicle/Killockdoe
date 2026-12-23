# ============================================================
# NSG ASSOCIATION MODULE — AzureRM 5.16.0
# ============================================================
# Associates Network Security Groups with Subnets.
# One NSG per subnet; one subnet per association.
# ============================================================

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = var.nsg_associations

  subnet_id                 = var.subnets[each.value.subnet_key].id
  network_security_group_id = var.network_security_groups[each.value.nsg_key].id

  lifecycle {
    # ---- Reference integrity guardrails ----
    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist in var.subnets."
    }

    precondition {
      condition     = contains(keys(var.network_security_groups), each.value.nsg_key)
      error_message = "nsg_key '${each.value.nsg_key}' does not exist in var.network_security_groups."
    }

    # ---- Non-empty guardrails ----
    precondition {
      condition     = length(trimspace(each.value.subnet_key)) > 0
      error_message = "subnet_key must not be empty."
    }

    precondition {
      condition     = length(trimspace(each.value.nsg_key)) > 0
      error_message = "nsg_key must not be empty."
    }
  }
}