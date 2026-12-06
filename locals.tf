locals {
  # "\"GOV_DB_DEV\".\"TAGS\""
  prefix = "\"${upper(var.database)}\".\"${upper(var.schema)}\""

  # Every tag, fully prepared for the resource.
  tags = {
    for name, t in var.tags : name => {
      name                   = upper(name)
      ordered_allowed_values = t.ordered_allowed_values
      propagate              = t.propagate
      comment                = t.comment

      # "MASK_STRING" -> "\"GOV_DB_DEV\".\"TAGS\".\"MASK_STRING\""
      # No policies -> [] -> label-only tag.
      masking_policies = [for p in t.masking_policies : "${local.prefix}.\"${upper(p)}\""]

      # Switch for the dynamic block: [] = no block, [obj] = one block.
      on_conflict = t.on_conflict == null ? [] : [t.on_conflict]
    }
  }
}