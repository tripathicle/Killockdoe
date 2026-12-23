# ============================================================
# RABBITMQ VM MODULE — AzureRM 5.16.0
# ============================================================

resource "azurerm_linux_virtual_machine" "this" {
  for_each = var.rabbitmq_vms

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location
  size                = each.value.vm_size

  admin_username                  = each.value.admin_username
  disable_password_authentication = each.value.disable_password_auth

  admin_password = (
    each.value.disable_password_auth == false
    ? each.value.admin_password
    : null
  )

  admin_ssh_key {
    username = each.value.admin_username
    public_key = (
      each.value.ssh_public_key != null
      ? each.value.ssh_public_key
      : var.admin_ssh_public_key
    )
  }

  network_interface_ids = [var.network_interfaces[each.value.nic_key].id]

  os_disk {
    name                 = "${each.value.name}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = each.value.os_disk_type
    disk_size_gb         = each.value.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  custom_data = (
    length(trimspace(try(each.value.custom_data, ""))) > 0
    ? base64encode(each.value.custom_data)
    : null
  )

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.network_interfaces), each.value.nic_key)
      error_message = "nic_key '${each.value.nic_key}' does not exist in var.network_interfaces."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition = (
        each.value.disable_password_auth == true ||
        length(trimspace(try(each.value.admin_password, ""))) > 0
      )
      error_message = "If password authentication is enabled, admin_password must be provided."
    }
  }
}

locals {
  rmq_all_data_disks = flatten([
    for vm_key, vm in var.rabbitmq_vms : [
      for disk in vm.data_disks : merge({
        vm_key             = vm_key
        resource_group_key = vm.resource_group_key
      }, disk)
    ]
  ])

  rmq_data_disks_map = {
    for d in local.rmq_all_data_disks : "${d.vm_key}::${d.name}" => d
  }
}

resource "azurerm_managed_disk" "rmq_data" {
  for_each = local.rmq_data_disks_map

  name                 = "${each.value.vm_key}-${each.value.name}"
  location             = var.resource_groups[each.value.resource_group_key].location
  resource_group_name  = var.resource_groups[each.value.resource_group_key].name
  storage_account_type = try(each.value.storage_account_type, "StandardSSD_LRS")
  create_option        = each.value.create_option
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

resource "azurerm_virtual_machine_data_disk_attachment" "rmq_data" {
  for_each = local.rmq_data_disks_map

  managed_disk_id    = azurerm_managed_disk.rmq_data[each.key].id
  virtual_machine_id = azurerm_linux_virtual_machine.this[each.value.vm_key].id
  lun                = each.value.lun
  caching            = each.value.caching
}