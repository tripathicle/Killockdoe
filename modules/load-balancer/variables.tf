# ============================================================
# LOAD BALANCER VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "load_balancers" {
  description = "Internal Load Balancer configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    frontend_ip_configuration_name = string
    private_ip_address             = string

    sku = optional(string, "Standard")

    backend_pool_name = string

    health_probe = object({
      name                = string
      protocol            = string
      port                = number
      request_path        = optional(string)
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
    condition     = alltrue([for key, lb in var.load_balancers : contains(["Standard", "Basic"], lb.sku)])
    error_message = "Load Balancer sku must be 'Standard' or 'Basic'."
  }
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : lb.load_balancing_rule.frontend_port >= 1 && lb.load_balancing_rule.frontend_port <= 65535])
    error_message = "Load Balancer frontend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : lb.load_balancing_rule.backend_port >= 1 && lb.load_balancing_rule.backend_port <= 65535])
    error_message = "Load Balancer backend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : contains(["Tcp", "Http", "Https"], lb.load_balancing_rule.protocol)])
    error_message = "Load Balancer protocol must be 'Tcp', 'Http', or 'Https'."
  }
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : contains(["Tcp", "Http"], lb.health_probe.protocol)])
    error_message = "Load Balancer health probe protocol must be 'Tcp' or 'Http'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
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
