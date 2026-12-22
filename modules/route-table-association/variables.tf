# ============================================================
# ROUTE TABLE ASSOCIATION VARIABLES
# ============================================================

variable "route_table_associations" {
  description = "Subnet to route table associations."
  type = map(object({
    subnet_key      = string
    route_table_key = string
  }))
  validation {
    condition     = length(var.route_table_associations) > 0
    error_message = "At least one route table association must be defined."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "route_tables" {
  description = "Map of route table key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}
