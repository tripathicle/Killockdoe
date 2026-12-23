# ============================================================
# POSTGRESQL VM MODULE — INPUT VARIABLES
# ============================================================

variable "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string

    vm_size         = string
    admin_username  = string
    os_disk_size_gb = number
    os_disk_type    = string
    admin_password  = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, vm in var.postgresql_vms :
      alltrue([
        for disk in vm.data_disks :
        disk.lun >= 0 && disk.lun <= 63
      ])
    ])
    error_message = "Data disk LUN must be between 0 and 63."
  }

  validation {
    condition = alltrue([
      for key, vm in var.postgresql_vms :
      alltrue([
        for disk in vm.data_disks :
        disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767
      ])
    ])
    error_message = "Data disk size must be between 1 and 32767 GB."
  }

  validation {
    condition = alltrue([
      for key, vm in var.postgresql_vms :
      vm.disable_password_auth == true ||
      (vm.admin_password != null && length(trimspace(vm.admin_password)) > 0)
    ])
    error_message = "If password authentication is enabled, admin_password must be provided."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key fallback for VMs that do not define ssh_public_key."
  type        = string
  sensitive   = true
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "network_interfaces" {
  description = "Map of NIC key -> { id, name, private_ip_address, subnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    private_ip_address  = string
    subnet_key          = string
    resource_group_name = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}