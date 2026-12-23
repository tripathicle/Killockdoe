# ============================================================
# ROUTE TABLE MODULE — INPUT VARIABLES
# ============================================================

variable "route_tables" {
  description = "Map of route table key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string

    bgp_route_propagation_enabled = optional(bool, false)

    routes = map(object({
      route_key           = string
      address_prefix      = string
      next_hop_type       = string
      next_hop_ip_address = optional(string, null)
    }))
  }))

  validation {
    condition     = length(var.route_tables) > 0
    error_message = "At least one route table must be defined."
  }

  validation {
    condition = alltrue([
      for key, rt in var.route_tables :
      alltrue([
        for route_key, route in rt.routes :
        contains(["VirtualAppliance", "VirtualNetworkGateway", "VnetLocal", "Internet", "None"], route.next_hop_type)
      ])
    ])
    error_message = "next_hop_type must be VirtualAppliance, VirtualNetworkGateway, VnetLocal, Internet, or None."
  }

  validation {
    condition = alltrue([
      for key, rt in var.route_tables :
      alltrue([
        for route_key, route in rt.routes :
        can(cidrhost(route.address_prefix, 0))
      ])
    ])
    error_message = "Every address_prefix must be a valid CIDR notation."
  }

  validation {
    condition = alltrue([
      for key, rt in var.route_tables :
      alltrue([
        for route_key, route in rt.routes :
        route.next_hop_type != "VirtualAppliance" ||
        (try(route.next_hop_ip_address, null) != null && length(trimspace(route.next_hop_ip_address)) > 0)
      ])
    ])
    error_message = "next_hop_ip_address is required when next_hop_type is VirtualAppliance."
  }

  validation {
    condition = alltrue([
      for key, rt in var.route_tables :
      alltrue([
        for route_key, route in rt.routes :
        route.next_hop_type == "VirtualAppliance" ||
        try(route.next_hop_ip_address, null) == null
      ])
    ])
    error_message = "next_hop_ip_address may only be set when next_hop_type is VirtualAppliance."
  }

  validation {
    condition = alltrue([
      for key, rt in var.route_tables :
      length(distinct([for rk, r in rt.routes : r.route_key])) == length(rt.routes)
    ])
    error_message = "Route names (route_key) must be unique within each route table."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }. Consumed from module.resource_group output."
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