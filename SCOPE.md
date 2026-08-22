# SCOPE — terraform-azurerm-maps-account

## Design intent
Manages an Azure Maps account. The single resource `azurerm_maps_account` is named `this`. Secure by default: the empty call yields the hardened resource — shared-key (local) authentication is disabled and applications authenticate with Entra ID tokens — and every relaxation is an explicit caller opt-in. This is a standalone primitive; cross-cutting concerns (diagnostics, private endpoints, RBAC, linked storage) are composed from sibling modules and consumed by `id`.

## In scope
- `azurerm_maps_account` — a single resource named `this`, including its optional `identity`, `cors`, and repeatable `data_store` nested blocks.

## Out of scope / consumed by id
- The linked storage account behind a `data_store` entry (`storage_account_id`) — owned by a sibling storage-account module.
- Any user-assigned identity referenced by `identity.identity_ids` — owned by a sibling user-assigned-identity module.
- Diagnostic settings, private endpoints, and RBAC role assignments — owned by their respective sibling modules and wired to this account's `id`.

## 🔑 Required Azure RBAC Roles / Permissions
- **Management plane:** `Contributor` on the target resource group, or a custom role granting `Microsoft.Maps/accounts/*`, scoped as narrowly as the composition allows. Linking a `data_store` also requires read access to the referenced storage account.
- **Data plane:** grant applications the least-privilege Azure Maps data-plane role — for example **Azure Maps Data Reader** — at this account's scope with `terraform-azurerm-role-assignments`, in preference to enabling shared-key authentication.

## Azure Prerequisites
- An existing resource group in a supported US Azure region.
- The `Microsoft.Maps` resource provider registered on the target subscription.
- For any `data_store` entry: an existing storage account (its `id` is an input), and — when the store uses managed-identity access — an `identity {}` block so the account can authenticate to that storage account.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; the module declares none of these.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | `azurerm_maps_account` Resource ID (first) | role-assignments scope, diagnostics, private endpoints, downstream |
| `name` | `azurerm_maps_account` name | diagnostics / tagging |
| `location` | Azure region, in the canonical form Azure uses. | compositions placing dependent resources |
| `sku_name` | Pricing tier of the account | auditing / cost tagging |
| `x_ms_client_id` | Non-secret client identifier for Entra token auth (`x-ms-client-id` header) | application configuration |
| `identity_principal_id` | Managed-identity principal ID, or null | downstream role assignments |
| `identity_tenant_id` | Managed-identity tenant ID, or null | auditing |
| `resource_group_name` | resource group containing the account | co-located siblings |
| `local_authentication_enabled` | whether shared keys are accepted | policy and compliance assertions |
| `shared_keys_are_accepted` | the account still honours its access keys | security review |
| `cors_allows_any_origin` | the CORS policy contains the wildcard | security review |
| `has_linked_data_stores` | a storage account is linked | prerequisite review |
| `data_store_unique_names` | map: key to the registered unique_name | audit |
| `access_keys_are_not_emitted_by_this_module` | constant: the omission is deliberate | credential handling review |
| `renaming_this_account_reissues_its_credentials` | constant: a rename rotates keys and client ID | change-review gates |
| `the_data_plane_is_global_regardless_of_location` | constant: location is residency, not latency | data-residency review |

> No plaintext secret is emitted. The `primary_access_key` and `secondary_access_key` are computed and sensitive; this module never outputs them.

## Provider gotchas
- `name`, `resource_group_name`, and `location` are effectively immutable — changing any of them forces replacement.
- `sku_name` accepts only `S0`, `S1`, or `G2`; there is no default, so a tier is chosen deliberately rather than billed by surprise.
- `local_authentication_enabled` gates the shared access keys. When false (the default), the keys are rejected at the data plane and Entra ID token auth is required.
- `x_ms_client_id` is a computed, non-secret identifier applications present when calling the Maps REST APIs with an Entra token; `primary_access_key` / `secondary_access_key` are computed and sensitive.
- The `data_store` block is repeatable and keyed by `unique_name`; `cors` and `identity` are single blocks (max one each).
- The provider will not initialize without a caller-side `features {}` block; that belongs to the root module, not here.

## Design decisions
- Per this module suite's single-primary-resource convention, the resource is named `this`.
- Per this suite's secure-by-default convention, the empty call disables shared-key authentication (`local_authentication_enabled = false`) and provisions no CORS policy and no linked data store; each relaxation is an explicit caller opt-out.
- Per this suite's managed-identity preference, an `identity {}` is offered but not forced — a Maps account needs one only when it must itself reach another resource (for example a linked storage account).
- These are this module suite's conventions; all argument facts are confirmed against the live provider schema.
