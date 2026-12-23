# ============================================================
# ROUTE TABLE ASSOCIATION MODULE — INPUT VARIABLES
# ============================================================

variable "route_table_associations" {
  description = "Map of association key -> { subnet_key, route_table_key }. Both referenced keys must exist in var.subnets and var.route_tables."
  type = map(object({
    subnet_key      = string
    route_table_key = string
  }))

  validation {
    condition     = length(var.route_table_associations) > 0
    error_message = "At least one route table association must be defined."
  }

  validation {
    condition = alltrue([
      for key, assoc in var.route_table_associations :
      length(trimspace(assoc.subnet_key)) > 0
    ])
    error_message = "Every association must define a non-empty subnet_key."
  }

  validation {
    condition = alltrue([
      for key, assoc in var.route_table_associations :
      length(trimspace(assoc.route_table_key)) > 0
    ])
    error_message = "Every association must define a non-empty route_table_key."
  }

  # Azure enforces one route table per subnet. Catch duplicates at plan time.
  validation {
    condition = (
      length([
        for key, assoc in var.route_table_associations : assoc.subnet_key
      ]) ==
      length(distinct([
        for key, assoc in var.route_table_associations : assoc.subnet_key
      ]))
    )
    error_message = "Each subnet_key may only be associated with one route table."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }. Consumed from module.subnet output."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "route_tables" {
  description = "Map of route table key -> { id, name, resource_group_name }. Consumed from module.route_table output."
  type = map(object({
    id                  = string
    name                = string
    resource_group_name = string
  }))
}