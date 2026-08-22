variable "name" {
  description = <<-EOT
    Name of the Azure Maps account. Must be unique within the resource group.

    The provider enforces ^[A-Za-z0-9]{1}[A-Za-z0-9._-]{1,}$ - the first
    character must be alphanumeric and at least one more character must follow,
    so a ONE-character name is refused. The pattern sets no upper length bound at
    all, which means an over-long name passes validate and plan and is refused
    only by Azure. Mixed case is accepted here, unlike most Azure resource names.

    Immutable: the name is a segment of the Azure Resource ID and the argument
    carries ForceNew, so changing it destroys the account - issuing new access
    keys and a new client ID with the replacement, and breaking every application
    configured against the old ones.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]{1}[A-Za-z0-9._-]{1,}$", var.name))
    error_message = "name must begin with an alphanumeric character and be at least two characters long, using only alphanumerics, periods, underscores and hyphens (the provider's own pattern). Note it sets no upper length bound, so an over-long name is refused by Azure rather than here."
  }
}

variable "resource_group_name" {
  description = <<-EOT
    Name of the resource group in which the Maps account is created. The resource group
    must already exist; this module does not create it.

    Supply the NAME, not a Resource ID - the module rejects a value beginning
    with /subscriptions/ and names the mistake, because most cross-resource
    references in this library are IDs and the confusion is common.

    Immutable: the resource group is a segment of the Resource ID, and the
    argument is force-new by way of the provider's shared resource-group schema
    helper, which is why it does not appear in a plain search of the resource's
    own source for ForceNew.
  EOT
  type        = string

  validation {
    condition     = length(var.resource_group_name) > 0 && length(var.resource_group_name) <= 90 && !startswith(var.resource_group_name, "/subscriptions/")
    error_message = "resource_group_name must be a resource group NAME of 1-90 characters, not a Resource ID (a value starting with /subscriptions/ is an ID)."
  }
}

variable "location" {
  description = <<-EOT
    Azure region for the Maps account resource. Azure Maps is a globally-served data plane,
    but the ARM resource still records a location; "global" is a common and accepted value,
    as are standard regions such as "eastus". This module suite targets US Azure regions.

    Because the data plane is global, this location governs where the ARM record
    and its metadata live rather than where map requests are served - so it is a
    data-residency and governance choice, not a latency one.

    Immutable: location is force-new by way of the provider's shared location
    schema helper.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0 && !startswith(var.location, "/subscriptions/")
    error_message = "location must be a non-empty Azure region such as \"eastus\", or \"global\", not a Resource ID."
  }
}

variable "sku_name" {
  description = <<-EOT
    Pricing tier (SKU) for the Maps account. REQUIRED - there is deliberately no
    default here, so a tier is never billed by surprise.

      "S0" - Gen1 standard. The legacy tier, with the lowest included quota and
             the narrowest service coverage; several newer Maps services are not
             offered on it at all.
      "S1" - Gen1 standard with higher limits. Also legacy.
      "G2" - Gen2, the current generation and the right choice for anything new.
             Gen2 is where new Maps services land, and its billing model differs
             from Gen1 rather than simply scaling it - the two are not comparable
             by unit price alone.

    Case is significant: the provider accepts exactly these three strings, so
    "g2" or "s0" is refused.

    IMMUTABLE, and this is the trap. sku_name carries ForceNew - there is no
    in-place tier change. Moving between Gen1 and Gen2, or between S0 and S1,
    destroys the account and creates a new one, which reissues its access keys
    and its client ID. A tier change is therefore a credential rotation and an
    endpoint change as well as a billing one.
  EOT
  type        = string

  validation {
    condition     = contains(["S0", "S1", "G2"], var.sku_name)
    error_message = "sku_name must be one of: S0, S1, G2."
  }
}

variable "local_authentication_enabled" {
  description = <<-EOT
    Whether shared-key (local) authentication is accepted by the account's data
    plane.

    Defaults to FALSE, which departs deliberately from the provider's own default
    of true: with it false the account refuses its primary and secondary access
    keys, and every caller must present a Microsoft Entra token together with the
    account's client ID.

    What a shared key costs is worth stating plainly. It is a standing secret
    with no expiry, no per-caller identity and no revocation short of rotating it
    for everyone at once - so an account that accepts keys cannot tell one caller
    from another however carefully RBAC is configured elsewhere, and a leaked key
    is indistinguishable from legitimate traffic in any log. Entra tokens remove
    the secret rather than protecting it better.

    Set this to true only when a client genuinely cannot use Entra ID. The
    shared_keys_are_accepted output reports the resulting posture, and this
    module never emits the keys themselves.

    Stated positively on purpose: the same posture spelled as a negative -
    "local authentication disabled" - is where security reviews go wrong.

    Changing this is an in-place update.
  EOT
  type        = bool
  default     = false
}

variable "identity" {
  description = <<-EOT
    Optional managed identity for the Maps account. An identity is only required when the
    account itself must reach another resource — for example a linked storage account in a
    data_store using managed-identity access. Prefer a system-assigned identity over any
    embedded credential.
      type         = "SystemAssigned" | "UserAssigned" | "SystemAssigned, UserAssigned"
      identity_ids = set of user-assigned identity resource IDs
                     (required when type includes "UserAssigned")

    Defaults to null: no managed identity is created unless the caller opts in. The
    account's non-secret x_ms_client_id (used by applications for Entra token auth) is
    always available regardless of this block.
  EOT
  type = object({
    type         = string
    identity_ids = optional(set(string), [])
  })
  default = null

  validation {
    condition = var.identity == null ? true : contains(
      ["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"],
      var.identity.type
    )
    error_message = "identity.type must be one of: SystemAssigned, UserAssigned, \"SystemAssigned, UserAssigned\"."
  }

  validation {
    condition     = var.identity == null || !strcontains(try(var.identity.type, ""), "UserAssigned") || try(length(var.identity.identity_ids), 0) > 0
    error_message = "identity.identity_ids must contain at least one user-assigned identity Resource ID when identity.type includes UserAssigned."
  }

  validation {
    condition = var.identity == null || try(var.identity.identity_ids, null) == null || alltrue([
      for uai in var.identity.identity_ids :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]ManagedIdentity/userAssignedIdentities/[^/]+$", uai))
    ])
    error_message = "every entry in identity.identity_ids must be a full user-assigned identity Resource ID of the form /subscriptions/.../resourceGroups/.../providers/Microsoft.ManagedIdentity/userAssignedIdentities/<name>."
  }
}

variable "cors" {
  description = <<-EOT
    Optional cross-origin resource sharing (CORS) policy for the account's data
    plane. Defaults to null, meaning no browser origin is permitted cross-origin
    access at all.

      allowed_origins = list of origins permitted to make cross-origin requests,
                        for example ["https://maps.example.com"]

    The provider requires at least one entry when the block is present (MinItems
    is 1), which this module mirrors - omit the block entirely rather than
    supplying an empty list.

    An ORIGIN is a scheme, host and optional port - "https://maps.example.com" -
    not a bare hostname and not a path. This module checks that shape, because a
    bare hostname is silently ineffective rather than rejected.

    Avoid the wildcard "*". CORS is a browser-enforced control, so it restrains
    scripts running on other people's pages and nothing else - it is not a
    firewall, and it does not authenticate anyone. Its real weight is when shared
    keys are also enabled: a browser making authenticated calls must hold the key
    to do so, and the wildcard makes that reachable from any page. The
    cors_allows_any_origin output reports the combination.

    Changing this is an in-place update.
  EOT
  type = object({
    allowed_origins = list(string)
  })
  default = null

  validation {
    condition     = var.cors == null || length(try(var.cors.allowed_origins, [])) > 0
    error_message = "cors.allowed_origins must contain at least one origin - the provider sets MinItems to 1, so an empty list is refused. Omit the cors block entirely to permit no cross-origin access."
  }

  validation {
    condition = var.cors == null || alltrue([
      for origin in try(var.cors.allowed_origins, []) :
      origin == "*" || can(regex("^https?://", origin))
    ])
    error_message = "each cors.allowed_origins entry must be an origin URL beginning http:// or https:// - for example \"https://maps.example.com\" - or the wildcard \"*\". A bare hostname is not an origin."
  }
}

variable "data_store" {
  description = <<-EOT
    Optional map of linked data stores. Each entry links a storage account to the Maps
    account so map data (for example geofencing datasets) can be read from it. The map key
    is a stable identifier used for for_each, so adding or removing one store never
    re-indexes the rest; it also supplies unique_name when unique_name is omitted.

      unique_name        = stable identifier for the data store within the account
                           (defaults to the map key when omitted)
      storage_account_id = resource ID of the storage account to link
                           (from a sibling storage-account module output)

    Defaults to {} (no linked data stores). When a data store uses managed-identity access,
    supply an identity {} block so the account can authenticate to the storage account.
  EOT
  type = map(object({
    unique_name        = optional(string)
    storage_account_id = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, ds in var.data_store :
      length(trimspace(coalesce(ds.unique_name, k))) > 0
    ])
    error_message = "every data_store unique_name (or map key, when unique_name is omitted) must be non-empty; the provider checks the field for non-emptiness."
  }

  validation {
    condition = alltrue([
      for ds in var.data_store :
      ds.storage_account_id == null || can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Storage/storageAccounts/[^/]+$", coalesce(ds.storage_account_id, "")))
    ])
    error_message = "every data_store storage_account_id must be a full Storage account Resource ID of the form /subscriptions/.../resourceGroups/.../providers/Microsoft.Storage/storageAccounts/<name>."
  }
}

variable "tags" {
  description = <<-EOT
    Tags to apply to the Maps account.

    Azure Resource Manager limits a resource to 50 tags, tag names to 512
    characters and tag values to 256 characters; all three are checked here so a
    bulk-generated tag map fails at validate rather than at apply.

    Tags are visible to anyone with read access and are returned by
    resource-graph queries across the subscription, so they are not a place for
    the account's client ID, its access keys, or anything else describing how the
    data plane is reached.
  EOT
  type        = map(string)
  default     = {}

  validation {
    condition     = length(var.tags) <= 50
    error_message = "tags may contain at most 50 entries, which is Azure Resource Manager's per-resource limit."
  }

  validation {
    condition = alltrue([
      for k, v in var.tags : length(k) <= 512 && length(v) <= 256
    ])
    error_message = "each tag name must be 512 characters or fewer and each tag value 256 characters or fewer, per Azure Resource Manager's limits."
  }
}

variable "timeouts" {
  description = <<-EOT
    Optional create, read, update and delete timeouts for the Maps account.
    Defaults to null, which leaves the provider's own defaults in place: 30
    minutes for create, update and delete, and 5 minutes for read.

    A Maps account is a lightweight control-plane record - there is no cluster or
    machine to provision - so these operations normally complete in seconds and
    the generous defaults are headroom rather than an expectation.

    A timeout that expires does not roll the operation back: Azure carries on
    while Terraform gives up, leaving a resource that exists but is absent from
    state.

    Values are Go duration strings such as "30m"; a bare number is not accepted.
    Note that this object type silently discards any key it does not declare, so
    a misspelled field name produces no error at all.
      create = timeout for create
      read   = timeout for read
      update = timeout for update
      delete = timeout for delete
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null

  validation {
    condition = var.timeouts == null || alltrue([
      for d in [
        try(var.timeouts.create, null),
        try(var.timeouts.read, null),
        try(var.timeouts.update, null),
        try(var.timeouts.delete, null),
      ] : d == null || can(regex("^[0-9]+([.][0-9]+)?(ns|us|ms|s|m|h)$", d))
    ])
    error_message = "each timeouts value must be a Go duration string such as \"5m\" or \"30m\"; a bare number is not accepted."
  }
}
