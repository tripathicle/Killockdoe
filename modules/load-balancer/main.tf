# ============================================================
# INTERNAL LOAD BALANCER MODULE — AzureRM 5.16.0
# ============================================================
# Internal Azure Load Balancer (Standard SKU) for spoke workloads.
# Backend pool + health probe + load balancing rule.
#
# AzureRM 5.x notes:
#   - Standard SKU only (Basic retiring).
#   - private_ip_address is optional (dynamic allocation supported).
#   - zones on frontend_ip_configuration for zone redundancy.
# ============================================================

resource "azurerm_lb" "this" {
  for_each = var.load_balancers

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  sku                 = each.value.sku

  frontend_ip_configuration {
    name                          = each.value.frontend_ip_configuration_name
    subnet_id                     = var.subnets[each.value.subnet_key].id
    private_ip_address_allocation = each.value.private_ip_address != null ? "Static" : "Dynamic"
    private_ip_address            = each.value.private_ip_address
    zones                         = each.value.zones
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist."
    }
  }
}

resource "azurerm_lb_backend_address_pool" "this" {
  for_each = var.load_balancers

  loadbalancer_id = azurerm_lb.this[each.key].id
  name            = each.value.backend_pool_name
}

resource "azurerm_lb_probe" "this" {
  for_each = var.load_balancers

  loadbalancer_id     = azurerm_lb.this[each.key].id
  name                = each.value.health_probe.name
  protocol            = each.value.health_probe.protocol
  port                = each.value.health_probe.port
  request_path        = each.value.health_probe.protocol == "Http" ? try(each.value.health_probe.request_path, "/") : null
  interval_in_seconds = each.value.health_probe.interval_in_seconds
  number_of_probes    = each.value.health_probe.number_of_probes

  lifecycle {
    precondition {
      condition = (
        each.value.health_probe.protocol != "Http" ||
        try(each.value.health_probe.request_path, null) != null
      )
      error_message = "request_path is required when health_probe.protocol is 'Http'."
    }

    precondition {
      condition = (
        each.value.health_probe.protocol != "Tcp" ||
        try(each.value.health_probe.request_path, null) == null
      )
      error_message = "request_path must not be set when health_probe.protocol is 'Tcp'."
    }
  }
}

resource "azurerm_lb_rule" "this" {
  for_each = var.load_balancers

  loadbalancer_id                = azurerm_lb.this[each.key].id
  name                           = each.value.load_balancing_rule.name
  protocol                       = each.value.load_balancing_rule.protocol
  frontend_port                  = each.value.load_balancing_rule.frontend_port
  backend_port                   = each.value.load_balancing_rule.backend_port
  idle_timeout_in_minutes        = each.value.load_balancing_rule.idle_timeout_in_minutes
  frontend_ip_configuration_name = each.value.frontend_ip_configuration_name
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.this[each.key].id]
  probe_id                       = azurerm_lb_probe.this[each.key].id

  lifecycle {
    precondition {
      condition = (
        each.value.load_balancing_rule.protocol != "Tcp" ||
        each.value.load_balancing_rule.frontend_port == each.value.load_balancing_rule.backend_port
      )
      error_message = "For TCP protocol, frontend_port must equal backend_port."
    }
  }
}