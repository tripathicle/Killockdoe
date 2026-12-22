# ============================================================
# POSTGRESQL VM MODULE (self-managed IaaS)
# ============================================================

resource "azurerm_linux_virtual_machine" "this" {
  for_each = var.postgresql_vms

  name                            = each.value.name
  resource_group_name             = var.resource_groups[each.value.resource_group_key].name
  location                        = var.resource_groups[each.value.resource_group_key].location
  size                            = each.value.vm_size
  admin_username                  = each.value.admin_username
  disable_password_authentication = each.value.disable_password_auth
  admin_password                  = each.value.disable_password_auth == false ? each.value.admin_password : null
  admin_ssh_key {
    username   = each.value.admin_username
    public_key = try(each.value.ssh_public_key, var.admin_ssh_public_key)
  }

  network_interface_ids = try([var.network_interfaces[each.value.nic_key].id], [])

  os_disk {
    name                 = "${each.value.name}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = each.value.os_disk_type
    disk_size_gb         = each.value.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-pro-jammy"
    sku       = "pro-jammy"
    version   = "latest"
  }

  custom_data = each.value.custom_data

  tags = var.tags
}

# Persistent managed data disks for PostgreSQL
locals {
  pg_all_data_disks = flatten([
    for vm_key, vm in var.postgresql_vms : [
      for disk in vm.data_disks : merge({ vm_key = vm_key }, disk)
    ]
  ])
}

resource "azurerm_managed_disk" "pg_data" {
  for_each = {
    for d in local.pg_all_data_disks : "${d.vm_key}::${d.name}" => d
  }

  name                 = "${each.value.vm_key}-${each.value.name}"
  location             = var.resource_groups[each.value.resource_group_key].location
  resource_group_name  = var.resource_groups[each.value.resource_group_key].name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = each.value.disk_size_gb
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "pg_data" {
  for_each = azurerm_managed_disk.pg_data

  managed_disk_id    = each.value.id
  virtual_machine_id = azurerm_linux_virtual_machine.this[each.value.vm_key].id
  lun                = each.value.lun
  caching            = each.value.caching
}
