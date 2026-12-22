# ============================================================
# NETWORK INTERFACE VARIABLES
# ============================================================

variable "network_interfaces" {
  description = "Network Interface configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string)
      public_ip_key                 = optional(string)
    })

    backend_pool_key = optional(string)
  }))
  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one Network Interface must be defined."
  }
  validation {
    condition     = alltrue([for key, nic in var.network_interfaces : contains(["Dynamic", "Static"], nic.ip_configuration.private_ip_address_allocation)])
    error_message = "NIC private_ip_address_allocation must be 'Dynamic' or 'Static'."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }"
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "public_ips" {
  description = "Map of public IP key -> { id, ip_address }"
  type = map(object({
    id         = string
    ip_address = string
  }))
}

variable "backend_address_pools" {
  description = "Map of LB key -> backend address pool id"
  type = map(object({
    id = string
  }))
  default = {}
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default     = {}
}
