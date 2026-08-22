# ☁️ Azure **Maps Account** Terraform Module

> Provisions an Azure Maps account — the control-plane resource that fronts the Azure Maps REST APIs for rendering, routing, search, and geospatial data — hardened by default and targeting `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32)](#)

---

## 🧩 Overview

- ☁️ Creates one **`azurerm_maps_account`** (the keystone `this`) — the account that meters and authorizes calls to the Azure Maps REST APIs.
- 🔐 Disables **shared-key (local) authentication** by default (`local_authentication_enabled = false`) so applications authenticate with Entra ID tokens instead of the account's access keys.
- 🪪 Optionally attaches a **managed `identity`** — needed only when the account must itself reach another resource, such as a linked storage account.
- 🗄️ Optionally links storage through a repeatable **`data_store`** block, keyed for stable `for_each` addressing.
- 🌐 Optionally sets a **`cors`** policy for browser origins that call the Maps APIs directly; off by default.
- 🏷️ Carries the universal **`tags`** and **`timeouts`** tail.

> 💡 **Why it matters:** A Maps account is a billed, data-plane gateway. Refusing shared keys by default, surfacing only the non-secret `x_ms_client_id`, and routing access through Entra ID / scoped RBAC keeps a regulated deployment auditable from the first `plan`.

---

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star the repository** on GitHub — it helps others discover the work.
- 🤝 **Connect on LinkedIn:** [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TD
  rg["terraform-azurerm-resource-group"]
  sa["terraform-azurerm-storage-account (sibling)"]
  uai["terraform-azurerm-user-assigned-identity (sibling)"]
  ra["terraform-azurerm-role-assignments"]
  diag["terraform-azurerm-monitor-diagnostic-setting"]
  mod["terraform-azurerm-maps-account"]
  maps["azurerm_maps_account"]
  apps["Applications (Entra ID token / SAS)"]

  rg -->|"resource_group_name + location"| mod
  uai -->|"identity_ids"| mod
  sa -->|"storage_account_id (data_store)"| mod
  mod -->|"creates"| maps
  apps -->|"call Maps REST APIs"| maps
  mod -->|"scope id"| ra
  maps -->|"diagnostic logs"| diag

  classDef self fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef keystone fill:#004578,stroke:#002a44,color:#ffffff;
  classDef neutral fill:#eef3f8,stroke:#b8c4d0,color:#1b2733;
  class mod self;
  class maps keystone;
  class rg,sa,uai,ra,diag,apps neutral;
```

---

## 🧬 What this module builds

```mermaid
flowchart LR
  subgraph inputs["Inputs"]
    n["name"]
    rgn["resource_group_name"]
    loc["location"]
    sku["sku_name"]
    la["local_authentication_enabled"]
    idn["identity"]
    cors["cors"]
    ds["data_store (map)"]
    tg["tags"]
  end

  this["azurerm_maps_account.this"]

  subgraph outputs["Outputs"]
    oid["id"]
    onm["name"]
    osku["sku_name"]
    ocid["x_ms_client_id"]
    opid["identity_principal_id"]
  end

  n --> this
  rgn --> this
  loc --> this
  sku --> this
  la --> this
  idn --> this
  cors --> this
  ds --> this
  tg --> this

  this --> oid
  this --> onm
  this --> osku
  this --> ocid
  this --> opid

  classDef self fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef keystone fill:#004578,stroke:#002a44,color:#ffffff;
  classDef neutral fill:#eef3f8,stroke:#b8c4d0,color:#1b2733;
  class this keystone;
  class n,rgn,loc,sku,la,idn,cors,ds,tg,oid,onm,osku,ocid,opid neutral;
```

**Resource inventory**

| Resource | Cardinality | Role |
|---|---|---|
| `azurerm_maps_account.this` | single (keystone) | The Azure Maps account, with optional `identity`, `cors`, and repeatable `data_store` blocks. |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| azurerm provider | `~> 4.0` |
| Provider block | **None in this module** — the caller configures `provider "azurerm" { features {} }`, auth, and subscription. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 `name`, `resource_group_name`, and `location` are **force-new** — changing any of them replaces the Maps account.
- 🌍 `location` **is required** on this resource even though Azure Maps is a globally-served data plane; `"global"` is an accepted value alongside standard regions such as `"eastus"`.
- 💳 `sku_name` is **required** and accepts only `S0`, `S1`, or `G2`; the module adds no default, so a pricing tier is a deliberate choice.
- 🔑 `local_authentication_enabled` gates the shared access keys. When `false` (the default) the keys are rejected and Entra ID token auth is required.
- 🪪 `x_ms_client_id` is **computed and non-secret** — the identifier applications send as `x-ms-client-id` with an Entra token. `primary_access_key` / `secondary_access_key` are **computed and sensitive**; this module never emits them.
- 🗄️ `data_store` is **repeatable** (keyed by `unique_name`); `cors` and `identity` are **single** blocks (at most one each).

---

## 🔑 Required Azure RBAC Roles / Permissions

- **Management plane:** `Contributor` on the target resource group, or a custom role granting `Microsoft.Maps/accounts/*`, scoped as narrowly as the composition allows. Linking a `data_store` also requires read access to the referenced storage account.
- **Data plane:** grant applications the least-privilege Azure Maps data-plane role — for example **Azure Maps Data Reader** — at this account's scope with `terraform-azurerm-role-assignments`, in preference to enabling shared-key authentication.

---

## Azure Prerequisites

- An existing resource group in a supported US Azure region.
- The `Microsoft.Maps` resource provider registered on the subscription.
- For any `data_store` entry: an existing storage account (its `id` is an input), and — when the store uses managed-identity access — an `identity {}` block so the account can authenticate to that storage account.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; this module declares none of these.

---

## 📁 Module Structure

```text
terraform-azurerm-maps-account/
├── providers.tf     # required_version + azurerm ~> 4.0; no provider block
├── variables.tf     # deeply-typed object() schemas + tags/timeouts tail
├── main.tf          # keystone `this` + dynamic identity / cors / data_store
├── outputs.tf       # id first, then name, sku_name, x_ms_client_id, identity ids
├── README.md        # this document
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT, Copyright (c) 2026 Casey Wood
└── .gitignore       # canonical library ignore set
```

---

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "maps_account" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-platform-prod"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"
  # local_authentication_enabled defaults to false — Entra ID token auth only
}
```

> ℹ️ The caller owns the provider configuration — authentication, subscription, and the mandatory `features {}` block. Library modules never declare a `provider {}` block. Always pin `?ref=v1.0.0`; never track a branch.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | From |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` |
| `location` | `string` | `terraform-azurerm-resource-group` output `location` |
| `identity.identity_ids[*]` | `string` | `terraform-azurerm-user-assigned-identity` output `id` |
| `data_store[*].storage_account_id` | `string` | `terraform-azurerm-storage-account` output `id` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Maps account Resource ID (first) | role-assignments scope, diagnostics, downstream |
| `name` | Maps account name | diagnostics / tagging |
| `sku_name` | Pricing tier | auditing / cost tagging |
| `x_ms_client_id` | Non-secret client identifier for Entra token auth | application configuration |
| `identity_principal_id` | Managed-identity principal ID (or null) | downstream role assignments |
| `identity_tenant_id` | Managed-identity tenant ID (or null) | auditing |

---

## 📚 Example Library

The examples below reference existing resources by ID or name rather than creating them; this module owns only
its own resource. Those references are declared inputs:

```hcl
variable "consumer_identity_principal_id" {
  description = "principal id of an existing consumer identity that these examples reference but do not create."
  type        = string
}

variable "geo_storage_id" {
  description = "id of an existing geo storage that these examples reference but do not create."
  type        = string
}

variable "maps_identity_id" {
  description = "id of an existing maps identity that these examples reference but do not create."
  type        = string
}

variable "route_storage_id" {
  description = "id of an existing route storage that these examples reference but do not create."
  type        = string
}
```

<details><summary><strong>1 · Minimal call (secure baseline)</strong></summary>

The smallest real call: shared-key auth is off, so applications must use Entra ID tokens.

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-platform-prod"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"
}
```

> 🔒 No access keys are emitted; the account exposes only the non-secret `x_ms_client_id` for token auth.

</details>

<details><summary><strong>2 · Gen2 (G2) tier — recommended for new accounts</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-gen2"
  resource_group_name = "rg-geo-prod"
  location            = "eastus2"
  sku_name            = "G2"
}
```

> 💡 `G2` is the current generation and the usual choice for new workloads.

</details>

<details><summary><strong>3 · S0 tier (Gen1 standard, legacy)</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-s0"
  resource_group_name = "rg-geo-dev"
  location            = "centralus"
  sku_name            = "S0"
}
```

> ℹ️ `S0` and `S1` are the Gen1 tiers. The module validates `sku_name` to `S0 | S1 | G2` before a plan reaches Azure.

</details>

<details><summary><strong>4 · S1 tier (Gen1 standard, higher limits)</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-s1"
  resource_group_name = "rg-geo-dev"
  location            = "westus2"
  sku_name            = "S1"
}
```

</details>

<details><summary><strong>5 · Global location</strong></summary>

Azure Maps is a globally-served data plane; the ARM resource still records a location and accepts `"global"`.

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-global"
  resource_group_name = "rg-geo-prod"
  location            = "global"
  sku_name            = "G2"
}
```

> ⚠️ `location` is force-new — moving between `global` and a region later replaces the account.

</details>

<details><summary><strong>6 · Entra-only authentication (explicit)</strong></summary>

The default already disables shared keys; this makes the intent explicit for reviewers.

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                         = "maps-entra-only"
  resource_group_name          = "rg-geo-prod"
  location                     = "eastus"
  sku_name                     = "G2"
  local_authentication_enabled = false
}
```

> 🔒 With local auth disabled, the primary/secondary access keys are rejected at the data plane. Applications present the `x_ms_client_id` with an Entra ID token.

</details>

<details><summary><strong>7 · Legacy client needing shared keys (opt-out)</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                         = "maps-legacy"
  resource_group_name          = "rg-geo-prod"
  location                     = "eastus"
  sku_name                     = "S1"
  local_authentication_enabled = true
}
```

> ⚠️ Setting this to `true` re-enables the shared access keys and widens the credential surface. Prefer migrating the client to Entra ID; read the key out of band, never from a module output.

</details>

<details><summary><strong>8 · System-assigned managed identity</strong></summary>

Attach an identity so the account can reach other resources (for example a linked storage account).

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-with-identity"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  identity = {
    type = "SystemAssigned"
  }
}
```

> 💡 The account's `x_ms_client_id` is available whether or not an identity is attached — the identity is for the account acting on other resources, not for applications calling the account.

</details>

<details><summary><strong>9 · User-assigned identity (sibling)</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-uai"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  identity = {
    type         = "UserAssigned"
    identity_ids = [var.maps_identity_id]
  }
}
```

> ℹ️ `identity_ids` is required whenever `type` includes `UserAssigned`; the IDs come from a sibling user-assigned-identity module.

</details>

<details><summary><strong>10 · CORS for a browser front end</strong></summary>

Allow specific web origins to call the Maps REST APIs directly from the browser.

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-web"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  cors = {
    allowed_origins = [
      "https://maps.example.com",
      "https://portal.example.com",
    ]
  }
}
```

> 🔒 CORS is off by default. List explicit origins rather than `["*"]`, which would permit any site to invoke the account from a browser.

</details>

<details><summary><strong>11 · Linked data store (sibling storage account)</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-geofencing"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  identity = {
    type = "SystemAssigned"
  }

  data_store = {
    geofences = {
      storage_account_id = var.geo_storage_id
    }
  }
}
```

> 💡 The map key (`geofences`) is the stable `for_each` identifier and doubles as `unique_name` when you omit it. Managed-identity access to the storage account needs the `identity {}` block above.

</details>

<details><summary><strong>12 · Multiple data stores with for_each at scale</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-datasets"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  identity = { type = "SystemAssigned" }

  data_store = {
    geofences = { unique_name = "geofences", storage_account_id = var.geo_storage_id }
    routes    = { unique_name = "routes", storage_account_id = var.route_storage_id }
  }
}
```

> 💡 Adding or removing one key never re-indexes the others — each `data_store` has a stable address.

</details>

<details><summary><strong>13 · Governance tagging</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-platform-prod"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  tags = {
    environment = "production"
    owner       = "platform-geo"
    cost_center = "CC-7731"
    data_class  = "internal"
  }
}
```

</details>

<details><summary><strong>14 · Custom operation timeouts</strong></summary>

```hcl
module "maps" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"

  name                = "maps-platform-prod"
  resource_group_name = "rg-geo-prod"
  location            = "eastus"
  sku_name            = "G2"

  timeouts = {
    create = "30m"
    delete = "30m"
  }
}
```

> ℹ️ Only the fields you set are passed through; omitted timeouts fall back to the provider defaults.

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

A resource group, a Maps account with a system-assigned identity, and a role assignment granting a workload the **Azure Maps Data Reader** data-plane role — no keys distributed.

```hcl
provider "azurerm" {
  features {}
}

module "rg" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"
  name     = "rg-geo-prod"
  location = "eastus"
}

module "maps" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-maps-account.git?ref=v1.0.0"
  name                = "maps-platform-prod"
  resource_group_name = module.rg.name
  location            = module.rg.location
  sku_name            = "G2"

  identity = {
    type = "SystemAssigned"
  }

  tags = {
    environment = "production"
    owner       = "platform-geo"
  }
}

# Grant a workload identity least-privilege data-plane access — no shared keys.
module "maps_reader_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-role-assignments.git?ref=v1.0.0"

  scope = module.maps.id
  role_assignments = {
    reader = {
      role_definition_name = "Azure Maps Data Reader"
      principal_id         = var.consumer_identity_principal_id
    }
  }
}
```

> 💡 The application reads `module.maps.x_ms_client_id` for its `x-ms-client-id` header and authenticates with an Entra ID token — the intended access path, with no secret in state or CI.

</details>

---

## 📥 Inputs

**Required**

| Name | Type | Description |
|---|---|---|
| `name` | `string` | Maps account name (force-new). |
| `resource_group_name` | `string` | Existing resource group name (force-new). |
| `location` | `string` | Region for the account; `"global"` accepted (force-new). |
| `sku_name` | `string` | Pricing tier — `S0 \| S1 \| G2`. |

**Optional**

| Name | Type | Default | Description |
|---|---|---|---|
| `local_authentication_enabled` | `bool` | `false` | Accept shared access keys at the data plane. |
| `identity` | `object` | `null` | Managed identity for the account. |
| `cors` | `object` | `null` | Cross-origin policy for browser callers. |
| `data_store` | `map(object)` | `{}` | Keyed linked storage accounts. |
| `tags` | `map(string)` | `{}` | Tags applied to the account. |
| `timeouts` | `object` | `null` | Create/read/update/delete timeouts. |

<details><summary><strong>Full input schemas</strong></summary>

```hcl
variable "name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "sku_name" {
  type = string
  # Legal values: S0, S1, G2.
}

variable "local_authentication_enabled" {
  type    = bool
  default = false
}

variable "identity" {
  type = object({
    type         = string
    identity_ids = optional(set(string), [])
  })
  default = null
  # type: SystemAssigned | UserAssigned | "SystemAssigned, UserAssigned"
}

variable "cors" {
  type = object({
    allowed_origins = list(string)
  })
  default = null
}

variable "data_store" {
  type = map(object({
    unique_name        = optional(string)
    storage_account_id = optional(string)
  }))
  default = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

</details>

---

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Maps account Resource ID | emitted first |
| `name` | Maps account name | — |
| `location` | Azure region, in the canonical form Azure uses. | Read from the resource, not `var.location`. |
| `sku_name` | Pricing tier | — |
| `x_ms_client_id` | Client identifier for Entra token auth | non-secret |
| `identity_principal_id` | Managed-identity principal ID | null when no identity configured |
| `identity_tenant_id` | Managed-identity tenant ID | null when no identity configured |
| `resource_group_name` | Resource group containing the account | — |
| `local_authentication_enabled` | Whether shared keys are accepted | Module default is `false`, against the provider's `true` |
| `shared_keys_are_accepted` | The account still honours its access keys | A standing secret with no expiry and no per-caller identity |
| `cors_allows_any_origin` | The CORS policy contains `"*"` | Browser-reachable from anywhere |
| `has_linked_data_stores` | A storage account is linked | Managed-identity access needs the `identity` block |
| `data_store_unique_names` | Map: key → registered `unique_name` | The name defaults to the key but can be overridden |
| `access_keys_are_not_emitted_by_this_module` | Always `true` | The omission is deliberate — see below |
| `renaming_this_account_reissues_its_credentials` | Always `true` | A rename is a credential rotation in disguise |
| `the_data_plane_is_global_regardless_of_location` | Always `true` | `location` is residency, not latency |

> 🔒 The primary/secondary access keys are computed and sensitive; this module deliberately does not output
> them. Emitting one would copy a live, non-expiring credential into every consuming configuration's state as
> well as this module's. Read them at the point of use, or leave `local_authentication_enabled` at its
> default of `false` and authenticate with Entra tokens — which removes the secret rather than relocating it.

---

## 🧠 Architecture Notes

- **One keystone, no children.** `azurerm_maps_account.this` is the single resource. The `identity`, `cors`, and `data_store` blocks render with `dynamic` only when their inputs are supplied, so the empty call stays minimal.
- **Force-new fields dominate the lifecycle.** `name`, `resource_group_name`, and `location` are immutable. Any change to these is a replacement, not an update — plan reviews should flag them.
- **`location` is required but Maps is global.** The ARM resource records a location even though the data plane is globally served; `"global"` is a valid value. Choose it deliberately because it is force-new.
- **`data_store` keys are stable addresses.** The map is rendered with `for_each`, and each key doubles as `unique_name` when the field is omitted. Keep keys meaningful and stable so a rename does not detach and re-create a store.
- **Identity is opt-in and purpose-built.** A Maps account needs an identity only to act on another resource (for example a linked storage account). The account's `x_ms_client_id` — what applications use for token auth — is available regardless.
- **Secrets stay out of state and outputs.** The access keys are computed and sensitive; the module neither accepts nor emits them, and `local_authentication_enabled` defaults to `false` so they are rejected at the data plane.
- **`features {}` dependence.** The module carries no `provider {}` block; it relies on the caller's `provider "azurerm" { features {} }`. In isolation it validates but only plans against a caller-configured provider.

---

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Shared-key auth | `local_authentication_enabled = false` (Entra ID tokens only) | set to `true` |
| Secret exposure | No access key accepted or emitted (only non-secret `x_ms_client_id`) | (not offered — use RBAC) |
| Access model | Entra ID / managed-identity + scoped RBAC | grant a broader role explicitly |
| Managed identity | none unless required for a linked resource | supply an `identity {}` block |
| CORS | none (no cross-origin browser access) | supply `cors.allowed_origins` |
| Linked storage | none (`data_store = {}`) | supply a keyed map of storage IDs |
| Ownership boundary | resource group referenced, never created here | — |

---

## 🚀 Runbook

```powershell
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module with `?ref=v1.0.0` — never a branch.
- This library is plan-only during authoring; a human runs `terraform plan` / `apply` from CI against real credentials.
- The caller must supply `provider "azurerm" { features {} }` before any plan.

---

## 🧪 Testing

The offline proof gate runs without Azure credentials and without a backend:

- `terraform init -backend=false` — resolves the pinned `azurerm ~> 4.0` provider.
- `terraform validate` — proves the configuration is type-correct against the pinned provider schema; the deeply-typed `object()` inputs, the `sku_name` enum, and the `identity.type` validation surface malformed input at parse time.
- `terraform fmt -check` — enforces canonical formatting.

What the gate does **not** cover: `validate` and `fmt` never call Azure. Only `terraform plan` (run by a human from CI, against real credentials) exercises the ARM API and confirms live behavior such as name availability and force-new replacements.

---

## 💬 Example Output

```text
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

Outputs:

id                    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-geo-prod/providers/Microsoft.Maps/accounts/maps-platform-prod"
name                  = "maps-platform-prod"
sku_name              = "G2"
x_ms_client_id        = "11111111-2222-3333-4444-555555555555"
identity_principal_id = "66666666-7777-8888-9999-aaaaaaaaaaaa"
identity_tenant_id    = "bbbbbbbb-cccc-dddd-eeee-ffffffffffff"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `sku_name must be one of: S0, S1, G2.` at plan time | An unsupported tier was supplied. | Use `S0`, `S1`, or `G2`. |
| `identity.type must be one of: …` at plan time | An invalid identity type was supplied. | Use `SystemAssigned`, `UserAssigned`, or `"SystemAssigned, UserAssigned"`. |
| Plan shows the account being **replaced** | A force-new field (`name`, `resource_group_name`, or `location`) changed. | Confirm the change is intended; force-new means destroy-and-recreate. |
| `401`/`403` from the Maps REST APIs | `local_authentication_enabled` is `false`, but the client used a shared key. | Authenticate with an Entra ID token and the `x_ms_client_id`, or grant the client an Azure Maps data-plane role. |
| A `data_store` is re-created unexpectedly | Its map key (or `unique_name`) was renamed. | Keep `data_store` keys stable; a rename detaches and re-links the store. |
| `Provider configuration ... features` error | The caller's root module is missing `provider "azurerm" { features {} }`. | Add the `features {}` block in the root module; the module never carries one. |
| Need an access key for a legacy client | The module intentionally does not emit keys. | Read the key out of band from the resource (after setting `local_authentication_enabled = true`), or migrate the client to Entra ID. |

---

## 🔗 Related Docs

- Provider resource: [`azurerm_maps_account`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/maps_account)
- Azure Maps documentation on Microsoft Learn, including Entra ID authentication and data-plane role definitions.
- Sibling modules: `terraform-azurerm-resource-group`, `terraform-azurerm-storage-account`, `terraform-azurerm-user-assigned-identity`, `terraform-azurerm-role-assignments`, `terraform-azurerm-monitor-diagnostic-setting`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
