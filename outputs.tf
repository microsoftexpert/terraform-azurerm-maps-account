output "id" {
  description = "The Azure Resource ID of the Maps account."
  value       = azurerm_maps_account.this.id
}

output "name" {
  description = "The name of the Maps account."
  value       = azurerm_maps_account.this.name
}


output "location" {
  description = "Azure region the resource is deployed in, in the canonical form Azure uses. Read from the resource rather than echoed back from var.location: the provider normalises region names, so a caller writing East US and a caller writing eastus both get eastus here. Emitted so a composition can place dependent resources in the same region without re-deriving it."
  value       = azurerm_maps_account.this.location
}
output "sku_name" {
  description = "The pricing tier (SKU) of the Maps account."
  value       = azurerm_maps_account.this.sku_name
}

output "x_ms_client_id" {
  description = <<-EOT
    The unique client identifier of the Maps account. This is a non-secret identifier that
    applications present as the x-ms-client-id header when calling the Maps REST APIs with an
    Entra ID token. It is safe to expose to downstream modules and application configuration.
  EOT
  value       = azurerm_maps_account.this.x_ms_client_id
}

output "identity_principal_id" {
  description = "The principal ID of the account's managed identity, or null when no identity is configured. Not a secret."
  value       = try(azurerm_maps_account.this.identity[0].principal_id, null)
}

output "identity_tenant_id" {
  description = "The tenant ID of the account's managed identity, or null when no identity is configured. Not a secret."
  value       = try(azurerm_maps_account.this.identity[0].tenant_id, null)
}

output "resource_group_name" {
  description = "The resource group containing the Maps account. Emitted so a composition can place linked storage accounts and role assignments alongside it without re-threading the input."
  value       = azurerm_maps_account.this.resource_group_name
}

output "local_authentication_enabled" {
  description = "Whether shared-key authentication is accepted on the data plane. This module defaults it to FALSE, departing deliberately from the provider's default of true: with it false the primary and secondary access keys are refused and callers must present a Microsoft Entra token. Stated positively on purpose - double negatives are where security reviews go wrong."
  value       = azurerm_maps_account.this.local_authentication_enabled
}

output "shared_keys_are_accepted" {
  description = "True when the account still accepts its primary and secondary access keys - that is, when local_authentication_enabled is true. A key is a standing shared secret with no expiry and no per-caller identity, so a true value here means the account's access control cannot distinguish one caller from another however carefully RBAC is configured elsewhere."
  value       = var.local_authentication_enabled
}

output "cors_allows_any_origin" {
  description = "True when the CORS policy contains the wildcard \"*\", permitting any web origin to call the Maps REST APIs from a browser. Combined with shared keys still enabled, that is a browser-reachable data plane authenticated by a secret the browser must therefore hold. Reported rather than refused, because a public map viewer is a legitimate use."
  value       = var.cors != null && contains(try(var.cors.allowed_origins, []), "*")
}

output "has_linked_data_stores" {
  description = "Whether any storage account is linked to this Maps account. A linked store is where map data such as geofencing datasets is read from, and reaching it under managed-identity access requires the identity block to be configured - which this module cannot verify from here."
  value       = length(var.data_store) > 0
}

output "data_store_unique_names" {
  description = "Map of data_store key to the unique_name actually registered on the account. Emitted separately because unique_name defaults to the map key but can be overridden, so the two are not always the same string."
  value       = { for k, ds in var.data_store : k => coalesce(ds.unique_name, k) }
}

output "access_keys_are_not_emitted_by_this_module" {
  description = "Always true, recorded so the absence is understood as deliberate. The account's primary and secondary access keys are available on the underlying resource and are both withheld here: emitting one would copy a live, non-expiring credential into every consuming configuration's state as well as this module's. Read them at the point of use, or leave local_authentication_enabled at its default of false and authenticate with Entra tokens, which removes the secret rather than relocating it."
  value       = true
}

output "renaming_this_account_reissues_its_credentials" {
  description = "Always true. The account name is a force-new segment of the Resource ID, so changing it destroys the account and creates a new one - with new access keys and a NEW x_ms_client_id. Every application configured against the old client ID stops working, and nothing in the plan presents the rename as a credential rotation, which is what it is."
  value       = true
}

output "the_data_plane_is_global_regardless_of_location" {
  description = "Always true. Azure Maps serves requests from a global data plane; the location on this resource records where the ARM record and its metadata live, not where map requests are handled. Choosing a region here is a data-residency and governance decision rather than a latency one, and a reader expecting regional isolation of the service itself will not get it."
  value       = true
}
