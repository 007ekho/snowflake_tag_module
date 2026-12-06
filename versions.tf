terraform {
  # 1.5 is enough: optional() defaults need 1.3.
  required_version = ">= 1.5.0"

  required_providers {
    snowflake = {
      source = "snowflakedb/snowflake"
      # 2.17+ is required for ordered_allowed_values, propagate and on_conflict.
      version = ">= 2.17.0, < 3.0.0"
    }
  }
}