# Snowflake tags, one per entry in var.tags.
#
# Not exposed on purpose:
#   allowed_values    - deprecated by the provider; use ordered_allowed_values
#   no_allowed_values - only works with an experimental provider flag
#   timeouts          - provider defaults are fine
resource "snowflake_tag" "this" {
  for_each = var.tags

  database               = var.database
  schema                 = var.schema
  name                   = upper(each.key)
  ordered_allowed_values = each.value.ordered_allowed_values
  propagate              = each.value.propagate
  comment                = each.value.comment

  # "MASK_STRING" -> "\"GOV_DB_DEV\".\"TAGS\".\"MASK_STRING\""
  # No policies listed -> [] -> label-only tag.
  masking_policies = [
    for p in each.value.masking_policies :
    format("\"%s\".\"%s\".\"%s\"", var.database, var.schema, upper(p))
  ]

  # Rendered only when on_conflict is set: [] = no block, [obj] = one block.
  dynamic "on_conflict" {
    for_each = each.value.on_conflict == null ? [] : [each.value.on_conflict]
    content {
      allowed_values_sequence = on_conflict.value.allowed_values_sequence
      custom_value            = on_conflict.value.custom_value
    }
  }

  lifecycle {
    # Dropping a tag with masking policies silently UNMASKS every column it
    # protects. Removing a key from var.tags is blocked until done deliberately.
    prevent_destroy = true
  }
}