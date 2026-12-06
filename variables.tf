# ---------------------------------------------------------------------------
# Location
# ---------------------------------------------------------------------------
variable "database" {
  description = "Database that holds the tags and their masking policies."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.database))
    error_message = "database must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

variable "schema" {
  description = "Schema that holds the tags and their masking policies."
  type        = string
  default     = "TAGS"

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.schema))
    error_message = "schema must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

# ---------------------------------------------------------------------------
# Tags
# ---------------------------------------------------------------------------
variable "tags" {
  description = <<-EOT
    Tag name => settings. Everything except the key is optional.
      ordered_allowed_values - allowed values, most sensitive first; null = any value
      masking_policies       - short policy names in the same schema; [] = label only
      propagate              - NONE | ON_DEPENDENCY | ON_DATA_MOVEMENT | ON_DEPENDENCY_AND_DATA_MOVEMENT
      on_conflict            - { allowed_values_sequence = true } OR { custom_value = "X" }
      comment                - free text
  EOT
  type = map(object({
    ordered_allowed_values = optional(list(string))
    masking_policies       = optional(list(string), [])
    propagate              = optional(string)
    on_conflict = optional(object({
      allowed_values_sequence = optional(bool)
      custom_value            = optional(string)
    }))
    comment = optional(string)
  }))

  # --- Names ---------------------------------------------------------------
  validation {
    condition     = alltrue([for k in keys(var.tags) : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", k))])
    error_message = "Tag names must be plain Snowflake identifiers."
  }

  validation {
    condition = alltrue(flatten([
      for t in values(var.tags) : [
        for p in t.masking_policies : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", p))
      ]
    ]))
    error_message = "masking_policies takes short names only (e.g. MASK_STRING); database and schema are added for you."
  }

  # --- Allowed values ------------------------------------------------------
  validation {
    # An empty list would mean "no value is legal", which needs an experimental
    # provider flag. Use null for "anything goes".
    condition = alltrue([
      for t in values(var.tags) :
      t.ordered_allowed_values == null || length(coalesce(t.ordered_allowed_values, ["x"])) > 0
    ])
    error_message = "ordered_allowed_values must be null (any value) or a non-empty list."
  }

  validation {
    condition = alltrue([
      for t in values(var.tags) :
      length(coalesce(t.ordered_allowed_values, [])) == length(distinct(coalesce(t.ordered_allowed_values, [])))
    ])
    error_message = "ordered_allowed_values must not contain duplicates."
  }

  # --- Propagation ---------------------------------------------------------
  validation {
    condition = alltrue([
      for t in values(var.tags) : contains(
        ["NONE", "ON_DEPENDENCY", "ON_DATA_MOVEMENT", "ON_DEPENDENCY_AND_DATA_MOVEMENT"],
        coalesce(t.propagate, "NONE")
      )
    ])
    error_message = "propagate must be null or one of NONE, ON_DEPENDENCY, ON_DATA_MOVEMENT, ON_DEPENDENCY_AND_DATA_MOVEMENT."
  }

  # --- on_conflict ---------------------------------------------------------
  # Terraform 1.5 does not short-circuit || : both sides always run, so
  # try() and coalesce() guard against reading inside a null value.
  validation {
    condition = alltrue([
      for t in values(var.tags) : t.on_conflict == null || (
        (try(t.on_conflict.allowed_values_sequence, null) != null) !=
        (try(t.on_conflict.custom_value, null) != null)
      )
    ])
    error_message = "on_conflict: set exactly one of allowed_values_sequence or custom_value."
  }

  validation {
    condition = alltrue([
      for t in values(var.tags) :
      try(t.on_conflict.allowed_values_sequence, null) != true || t.ordered_allowed_values != null
    ])
    error_message = "on_conflict.allowed_values_sequence needs ordered_allowed_values: without an order there is nothing to pick a winner from."
  }

  validation {
    condition = alltrue([
      for t in values(var.tags) :
      try(t.on_conflict.custom_value, null) == null ||
      t.ordered_allowed_values == null ||
      contains(coalesce(t.ordered_allowed_values, []), try(t.on_conflict.custom_value, ""))
    ])
    error_message = "on_conflict.custom_value must be one of ordered_allowed_values."
  }

  validation {
    condition     = alltrue([for t in values(var.tags) : t.on_conflict == null || t.propagate != null])
    error_message = "on_conflict only matters when propagate is set."
  }
}