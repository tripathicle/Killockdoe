# ============================================================
# ROUTE TABLE ASSOCIATION MODULE — AzureRM 5.16.0
# ============================================================
# Associates Subnets with Route Tables (UDR).
# One route table per subnet.
# ============================================================

resource "azurerm_subnet_route_table_association" "this" {
  for_each = var.route_table_associations

  subnet_id      = var.subnets[each.value.subnet_key].id
  route_table_id = var.route_tables[each.value.route_table_key].id

  lifecycle {
    # ---- Reference integrity guardrails ----
    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist in var.subnets."
    }

    precondition {
      condition     = contains(keys(var.route_tables), each.value.route_table_key)
      error_message = "route_table_key '${each.value.route_table_key}' does not exist in var.route_tables."
    }

    # ---- Non-empty guardrails ----
    precondition {
      condition     = length(trimspace(each.value.subnet_key)) > 0
      error_message = "subnet_key must not be empty."
    }

    precondition {
      condition     = length(trimspace(each.value.route_table_key)) > 0
      error_message = "route_table_key must not be empty."
    }
  }
}