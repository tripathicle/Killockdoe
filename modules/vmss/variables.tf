# ============================================================
# VMSS VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "vmss_scale_sets" {
  description = "VM Scale Set configuration for stateless tiers."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    vm_size        = string
    instance_count = number
    zones          = list(string)

    admin_username = string
    admin_password = optional(string, "")
    ssh_public_key = string
    custom_data    = optional(string, "")

    os_disk_size_gb = optional(number, 30)

    health_probe_path = optional(string, "/healthz")
    health_probe_port = optional(number, 80)
    frontend_port     = optional(number, 80)
    backend_port      = optional(number, 80)
  }))
  default = {}
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : vmss.instance_count >= 1 && vmss.instance_count <= 1000])
    error_message = "VMSS instance_count must be between 1 and 1000."
  }
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : alltrue([for zone in vmss.zones : contains(["1", "2", "3"], zone)])])
    error_message = "VMSS zones must contain only '1', '2', or '3'."
  }
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : vmss.frontend_port >= 1 && vmss.frontend_port <= 65535])
    error_message = "VMSS frontend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : vmss.backend_port >= 1 && vmss.backend_port <= 65535])
    error_message = "VMSS backend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : vmss.health_probe_port >= 1 && vmss.health_probe_port <= 65535])
    error_message = "VMSS health_probe_port must be between 1 and 65535."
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
