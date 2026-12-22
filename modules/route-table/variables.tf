# ============================================================
# ROUTE TABLE VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "route_tables" {
  description = "Route table (UDR) configuration."
  type = map(object({
    name               = string
    resource_group_key = string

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
    condition     = alltrue([for key, rt in var.route_tables : alltrue([for route_key, route in rt.routes : contains(["VirtualAppliance", "Internet", "None", "VnetLocal"], route.next_hop_type)])])
    error_message = "Route next_hop_type must be 'VirtualAppliance', 'Internet', 'None', or 'VnetLocal'."
  }
  validation {
    condition     = alltrue([for key, rt in var.route_tables : alltrue([for route_key, route in rt.routes : can(cidrhost(route.address_prefix, 0))])])
    error_message = "Each route address_prefix must be a valid CIDR notation."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}
