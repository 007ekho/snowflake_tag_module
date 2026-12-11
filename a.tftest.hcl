mock_provider "snowflake" {}

run "masking_tag_binds_policy" {
  command = plan

  variables {
    tag_definitions = {
      personal_data = {
        name             = "PERSONAL_DATA"
        database         = "GOVERNANCE_DB"
        schema           = "TAGS"
        purpose          = "masking"
        masking_policies = ["GOVERNANCE_DB.TAGS.MASK_PERSONAL_DATA"]
      }
    }
  }

  assert {
    condition     = contains(snowflake_tag.tag["personal_data"].masking_policies, "GOVERNANCE_DB.TAGS.MASK_PERSONAL_DATA")
    error_message = "The masking tag must carry its masking policy."
  }
}

run "label_tag_has_no_policy" {
  command = plan

  variables {
    tag_definitions = {
      environment = {
        name     = "ENVIRONMENT"
        database = "GOVERNANCE_DB"
        schema   = "TAGS"
      }
    }
  }

  assert {
    condition     = length(snowflake_tag.tag["environment"].masking_policies) == 0
    error_message = "A label tag must not carry a masking policy."
  }
}

run "reject_policy_on_label_tag" {
  command = plan

  variables {
    tag_definitions = {
      environment = {
        name             = "ENVIRONMENT"
        database         = "GOVERNANCE_DB"
        schema           = "TAGS"
        masking_policies = ["GOVERNANCE_DB.TAGS.MASK_PERSONAL_DATA"]
      }
    }
  }

  expect_failures = [
    var.tag_definitions
  ]
}

run "reject_masking_tag_without_policy" {
  command = plan

  variables {
    tag_definitions = {
      personal_data = {
        name     = "PERSONAL_DATA"
        database = "GOVERNANCE_DB"
        schema   = "TAGS"
        purpose  = "masking"
      }
    }
  }

  expect_failures = [
    var.tag_definitions
  ]
}

run "reject_invalid_purpose" {
  command = plan

  variables {
    tag_definitions = {
      personal_data = {
        name     = "PERSONAL_DATA"
        database = "GOVERNANCE_DB"
        schema   = "TAGS"
        purpose  = "mask"
      }
    }
  }

  expect_failures = [
    var.tag_definitions
  ]
}

run "reject_short_policy_name" {
  command = plan

  variables {
    tag_definitions = {
      personal_data = {
        name             = "PERSONAL_DATA"
        database         = "GOVERNANCE_DB"
        schema           = "TAGS"
        purpose          = "masking"
        masking_policies = ["MASK_PERSONAL_DATA"]
      }
    }
  }

  expect_failures = [
    var.tag_definitions
  ]
}
