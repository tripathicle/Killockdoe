# ============================================================
# LINUX VM VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "virtual_machines" {
  description = "Map of Linux Virtual Machines to provision."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    zones = list(string)

    os_type = string
    size    = string

    admin_username = string

    admin_ssh_key  = optional(string)
    admin_password = optional(string)

    public_ip_enabled  = optional(bool, false)
    private_ip_address = optional(string, null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching              = optional(string, "ReadWrite")
      storage_account_type = optional(string, "Premium_LRS")
      disk_size_gb         = optional(number, 30)
    }), {})

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    disable_password_auth = bool
  }))
  validation {
    condition     = length(var.virtual_machines) > 0
    error_message = "At least one Virtual Machine must be defined."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : contains(["Linux", "Windows"], vm.os_type)])
    error_message = "VM os_type must be 'Linux' or 'Windows'."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for zone in vm.zones : contains(["1", "2", "3"], zone)])])
    error_message = "VM zones must contain only '1', '2', or '3'."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : length(vm.data_disks) <= 16])
    error_message = "A VM can have at most 16 data disks (Azure managed disk limit)."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for disk in vm.data_disks : disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767])])
    error_message = "Data disk size must be between 1 and 32767 GB."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for disk in vm.data_disks : disk.lun >= 0 && disk.lun <= 63])])
    error_message = "Data disk LUN must be between 0 and 63."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : (vm.disable_password_auth == true) || (vm.disable_password_auth == false && length(trimspace(vm.admin_password)) > 0)])
    error_message = "If password authentication is enabled, admin_password must be provided."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : (vm.public_ip_enabled == false) || (vm.public_ip_enabled == true && length(trimspace(vm.admin_username)) > 0)])
    error_message = "VMs with public IP enabled must define admin_username."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key used for Linux VM administration. Must be ssh-rsa, ssh-ed25519, or ecdsa-sha2- format."
  type        = string
  sensitive   = true
  validation {
    condition = (
      length(trimspace(var.admin_ssh_public_key)) > 0 &&
      (
        startswith(trimspace(var.admin_ssh_public_key), "ssh-rsa") ||
        startswith(trimspace(var.admin_ssh_public_key), "ssh-ed25519") ||
        startswith(trimspace(var.admin_ssh_public_key), "ecdsa-sha2-")
      )
    )
    error_message = "admin_ssh_public_key must be a valid SSH public key (ssh-rsa, ssh-ed25519, or ecdsa-sha2-)."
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
