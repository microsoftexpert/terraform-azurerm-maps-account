resource "azurerm_maps_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = var.sku_name

  local_authentication_enabled = var.local_authentication_enabled

  tags = var.tags

  dynamic "identity" {
    for_each = var.identity != null ? [var.identity] : []
    content {
      type         = identity.value.type
      identity_ids = try(identity.value.identity_ids, null)
    }
  }

  dynamic "cors" {
    for_each = var.cors != null ? [var.cors] : []
    content {
      allowed_origins = cors.value.allowed_origins
    }
  }

  dynamic "data_store" {
    for_each = var.data_store
    content {
      unique_name        = coalesce(data_store.value.unique_name, data_store.key)
      storage_account_id = try(data_store.value.storage_account_id, null)
    }
  }

  dynamic "timeouts" {
    for_each = var.timeouts != null ? [var.timeouts] : []
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
