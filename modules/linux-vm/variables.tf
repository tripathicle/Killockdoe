# ============================================================
# LINUX VM MODULE — INPUT VARIABLES
# ============================================================

variable "virtual_machines" {
  description = "Map of Linux VM key -> configuration. Consumes existing NICs from network_interfaces."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string

    zones = list(string)

    os_type = string
    size    = string

    admin_username = string

    admin_ssh_key  = optional(string, null)
    admin_password = optional(string, null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching              = optional(string, "ReadWrite")
      storage_account_type = optional(string, "StandardSSD_LRS")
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
    condition = alltrue([
      for key, vm in var.virtual_machines :
      contains(["Linux"], vm.os_type)
    ])
    error_message = "os_type must be 'Linux'."
  }

  validation {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      alltrue([
        for zone in vm.zones :
        contains(["1", "2", "3"], zone)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }

  validation {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      length(vm.data_disks) <= 16
    ])
    error_message = "A VM can have at most 16 data disks."
  }

  validation {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      alltrue([
        for disk in vm.data_disks :
        disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767
      ])
    ])
    error_message = "Data disk size must be between 1 and 32767 GB."
  }

  validation {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      alltrue([
        for disk in vm.data_disks :
        disk.lun >= 0 && disk.lun <= 63
      ])
    ])
    error_message = "Data disk LUN must be between 0 and 63."
  }

  validation {
    condition = alltrue([
      for key, vm in var.virtual_machines :
      vm.disable_password_auth == true ||
      length(trimspace(try(vm.admin_password, ""))) > 0
    ])
    error_message = "If password authentication is enabled, admin_password must be provided."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key for Linux VM administration."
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
    error_message = "admin_ssh_public_key must be a valid SSH public key."
  }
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

# ----------------------------------------------------------
# CREDENTIALS / SSH
# ----------------------------------------------------------

variable "admin_username" {
  description = "Default admin username for Linux VMs."
  type        = string
  default     = "azureuser"

  validation {
    condition     = length(trimspace(var.admin_username)) >= 1 && length(trimspace(var.admin_username)) <= 20 && can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]*$", var.admin_username))
    error_message = "admin_username must be 1-20 alphanumeric characters or hyphens, must start with a letter or number."
  }
}

