output "fully_qualified_names" {
  description = "Tag key => quoted FQN, e.g. \"GOV_DB_DEV\".\"TAGS\".\"PII_TYPE\"."
  value       = { for k, t in snowflake_tag.this : k => t.fully_qualified_name }
}

output "names" {
  description = "Tag key => name as stored in Snowflake."
  value       = { for k, t in snowflake_tag.this : k => t.name }
}