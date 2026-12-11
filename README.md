# modules/tag

Creates Snowflake tags from a map, one `snowflake_tag` per entry.
Based on microsoftexpert/terraform-snowflake-tag v1.0.0.

## Inputs
| Name | Type | Default | Notes |
|---|---|---|---|
| `database` | string | (required) | Holds tags and masking policies |
| `schema` | string | `TAGS` | Holds tags and masking policies |
| `tags` | map(object) | (required) | See below |

Each `tags` entry (all optional):
| Field | Meaning |
|---|---|
| `ordered_allowed_values` | Allowed values, most sensitive first. `null` = any value |
| `masking_policies` | Short policy names in the same schema. `[]` = label only |
| `propagate` | `NONE`, `ON_DEPENDENCY`, `ON_DATA_MOVEMENT`, `ON_DEPENDENCY_AND_DATA_MOVEMENT` |
| `on_conflict` | `{ allowed_values_sequence = true }` or `{ custom_value = "X" }` |
| `comment` | Free text |

## Outputs
`fully_qualified_names`, `names` (maps keyed by tag name).

## Usage
```hcl
module "tags" {
  source   = "../modules/tag"
  database = "GOV_DB_DEV"

  tags = {
    PII_TYPE = {
      ordered_allowed_values = ["NATIONAL_ID", "DOB", "EMAIL", "PHONE", "NAME"]
      masking_policies       = ["MASK_STRING", "MASK_DATE"]
      propagate              = "ON_DEPENDENCY_AND_DATA_MOVEMENT"
      on_conflict            = { allowed_values_sequence = true }
    }
    COST_CENTRE = {
      ordered_allowed_values = ["CLAIMS", "UNDERWRITING", "FINANCE"]
    }
  }
}
```

## Changes from upstream
- Takes a map of tags, not a single tag.
- Terraform `>= 1.5.0` (upstream needs 1.12).
- Removed `no_allowed_values` (needs an experimental provider flag).
- Added `prevent_destroy`.
- All inputs validated, including on_conflict rules.

## Does not
- Create masking policies (they must already exist in `database.schema`).
- Attach tags to objects (Flyway does that).
- Manage tables, ever.

## Privileges
`CREATE TAG` on the schema, plus `APPLY` (or ownership) on any masking
policy bound to a tag.

## Safety
- Adding a policy to a tag masks every object carrying it, immediately.
- Removing a policy unmasks every object carrying it, immediately.
- Removing a tag: make sure nothing carries it, then in a dedicated MR
  temporarily remove `prevent_destroy`, apply, and restore it.



  validation {
    condition = alltrue(flatten([
      for t in values(var.tag_definitions) : [
        for p in t.masking_policies : can(regex("^[A-Z_][A-Z0-9_$]*\\.[A-Z_][A-Z0-9_$]*\\.[A-Z_][A-Z0-9_$]*$", replace(p, "\"", "")))
      ]
    ]))
    error_message = "masking_policies must be fully qualified upper-case names, e.g. GOVERNANCE.TAG_SCHEMA.MASK_PERSONAL_DATA."
  }

  validation {
    condition     = alltrue([for t in values(var.tag_definitions) : contains(["label", "masking"], t.purpose)])
    error_message = "purpose must be \"label\" or \"masking\"."
  }

  validation {
    condition = alltrue([
      for t in values(var.tag_definitions) :
      t.purpose == "masking" ? length(t.masking_policies) > 0 : length(t.masking_policies) == 0
    ])
    error_message = "Label tags must not have masking_policies; masking tags must have at least one."
  }
