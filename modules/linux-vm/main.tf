# ============================================================
# LINUX VIRTUAL MACHINE MODULE (IaaS Compute)
# ============================================================
# Ubuntu LTS VMs with Availability Zone support, managed disks,
# systemd process management, and cloud-init bootstrap.
# Each VM is a map(object) entry keyed by a stable logical key.
# ============================================================

resource "azurerm_public_ip" "vm" {
  for_each = {
    for k, v in var.virtual_machines : k => v
    if v.public_ip_enabled == true
  }

  name                = "${each.value.name}-pip"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = each.value.zones # ["1", "2", "3"]
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = each.value.public_ip_enabled == true
      error_message = "Public IP should only be created for VMs with public_ip_enabled = true."
    }
  }
}

resource "azurerm_network_interface" "vm" {
  for_each = var.virtual_machines

  name                = "${each.value.name}-nic"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  ip_configuration {
    name                          = "${each.value.name}-ipconfig"
    subnet_id                     = var.subnets[each.value.subnet_key].id
    private_ip_address_allocation = "Dynamic"
    private_ip_address            = try(each.value.private_ip_address, null)
    public_ip_address_id          = each.value.public_ip_enabled == true ? azurerm_public_ip.vm[each.key].id : ""
  }

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(var.subnets[each.value.subnet_key].id)) > 0
      error_message = "NIC must reference a valid subnet ID."
    }
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  for_each = var.virtual_machines

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.location
  size                = each.value.size
  # zones                            = each.value.zones   # ["1", "2", "3"] -- azurerm 5.x does not support zones on linux_vm directly
  admin_username                  = each.value.admin_username
  disable_password_authentication = each.value.disable_password_auth
  admin_ssh_key {
    username   = each.value.admin_username
    public_key = try(each.value.admin_ssh_key, var.admin_ssh_public_key)
  }

  network_interface_ids = [azurerm_network_interface.vm[each.key].id]

  os_disk {
    name                 = "${each.value.name}-osdisk"
    caching              = each.value.os_disk.caching
    storage_account_type = each.value.os_disk.storage_account_type
    disk_size_gb         = each.value.os_disk.disk_size_gb
  }

  source_image_reference {
    publisher = each.value.source_image_reference.publisher
    offer     = each.value.source_image_reference.offer
    sku       = each.value.source_image_reference.sku
    version   = each.value.source_image_reference.version
  }

  custom_data = length(trimspace(each.value.custom_data)) > 0 ? each.value.custom_data : null

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = each.value.disable_password_auth == true || length(trimspace(each.value.admin_password)) > 0
      error_message = "If password authentication is disabled (recommended), admin_password is not required. If enabled, admin_password must be provided."
    }
    precondition {
      condition     = length(trimspace(each.value.admin_ssh_key)) > 0 || length(trimspace(var.admin_ssh_public_key)) > 0
      error_message = "SSH public key must be provided either per-VM or via admin_ssh_public_key variable."
    }
    postcondition {
      condition     = self.disable_password_authentication == each.value.disable_password_auth
      error_message = "VM password authentication setting must match configuration after creation."
    }
  }
}

# Persistent managed data disks (flattened for_each across VMs)
locals {
  all_data_disks = flatten([
    for vm_key, vm in var.virtual_machines : [
      for disk in vm.data_disks : merge({ vm_key = vm_key }, disk)
    ]
  ])
}

resource "azurerm_managed_disk" "data" {
  for_each = {
    for d in local.all_data_disks : "${d.vm_key}::${d.name}" => d
  }

  name                 = "${each.value.vm_key}-${each.value.name}"
  location             = var.location
  resource_group_name  = var.resource_groups[each.value.vm_key].name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = each.value.disk_size_gb
  tags                 = var.common_tags

  lifecycle {
    precondition {
      condition     = each.value.disk_size_gb >= 1 && each.value.disk_size_gb <= 32767
      error_message = "Data disk size must be between 1 and 32767 GB."
    }
    precondition {
      condition     = each.value.lun >= 0 && each.value.lun <= 63
      error_message = "Data disk LUN must be between 0 and 63."
    }
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = azurerm_managed_disk.data

  managed_disk_id    = each.value.id
  virtual_machine_id = azurerm_linux_virtual_machine.vm[each.value.vm_key].id
  lun                = each.value.lun
  caching            = each.value.caching
}
