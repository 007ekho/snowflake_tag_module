resource "snowflake_tag" "this" {
  provider = snowflake.governance
  for_each = local.tags

  database               = var.database
  schema                 = var.schema
  name                   = each.value.name
  ordered_allowed_values = each.value.ordered_allowed_values
  masking_policies       = each.value.masking_policies
  propagate              = each.value.propagate
  comment                = each.value.comment

  dynamic "on_conflict" {
    for_each = each.value.on_conflict
    content {
      allowed_values_sequence = on_conflict.value.allowed_values_sequence
      custom_value            = on_conflict.value.custom_value
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}