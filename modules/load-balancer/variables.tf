# ============================================================
# LOAD BALANCER MODULE — INPUT VARIABLES
# ============================================================

variable "load_balancers" {
  description = "Map of Load Balancer key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    frontend_ip_configuration_name = string
    private_ip_address             = optional(string, null)
    zones                          = optional(list(string), [])

    sku = optional(string, "Standard")

    backend_pool_name = string

    health_probe = object({
      name                = string
      protocol            = string
      port                = number
      request_path        = optional(string, null)
      interval_in_seconds = optional(number, 5)
      number_of_probes    = optional(number, 2)
    })

    load_balancing_rule = object({
      name                    = string
      protocol                = string
      frontend_port           = number
      backend_port            = number
      idle_timeout_in_minutes = optional(number, 4)
    })
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      contains(["Standard", "StandardV2"], lb.sku)
    ])
    error_message = "Load Balancer sku must be 'Standard' or 'StandardV2' (Basic is retiring)."
  }

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      lb.load_balancing_rule.frontend_port >= 1 && lb.load_balancing_rule.frontend_port <= 65535
    ])
    error_message = "frontend_port must be between 1 and 65535."
  }

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      lb.load_balancing_rule.backend_port >= 1 && lb.load_balancing_rule.backend_port <= 65535
    ])
    error_message = "backend_port must be between 1 and 65535."
  }

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      contains(["Tcp", "Http", "Https"], lb.load_balancing_rule.protocol)
    ])
    error_message = "load_balancing_rule.protocol must be 'Tcp', 'Http', or 'Https'."
  }

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      contains(["Tcp", "Http"], lb.health_probe.protocol)
    ])
    error_message = "health_probe.protocol must be 'Tcp' or 'Http'."
  }

  validation {
    condition = alltrue([
      for key, lb in var.load_balancers :
      alltrue([
        for z in lb.zones :
        contains(["1", "2", "3"], z)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}