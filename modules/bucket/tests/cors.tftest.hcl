# Evaluate CORS outputs without AWS API calls.
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "testing"
  secret_key                  = "testing"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

override_data {
  target = data.aws_caller_identity.this
  values = { account_id = "123456789012" }
}

override_data {
  target = data.aws_canonical_user_id.this
  values = { id = "testing" }
}

variables {
  name           = "s3-configuration-test"
  region         = "us-east-1"
  resource_group = { enabled = false }
  telemetry      = { enabled = false }
}

run "defaults" {
  command = plan

  assert {
    condition = (
      length(aws_s3_bucket_cors_configuration.this) == 0 &&
      length(output.access_control.cors_rules) == 0
    )
    error_message = "CORS must remain absent when no rules are configured."
  }
}

run "configured_rules" {
  command = plan

  variables {
    cors_rules = [{
      id              = "read"
      allowed_headers = ["Authorization"]
      allowed_methods = ["GET", "HEAD"]
      allowed_origins = ["https://example.com"]
      expose_headers  = ["ETag"]
      max_age         = 3600
    }]
  }

  assert {
    condition = (
      length(output.access_control.cors_rules) == 1 &&
      output.access_control.cors_rules["read"].allowed_headers == toset(["Authorization"]) &&
      output.access_control.cors_rules["read"].allowed_methods == toset(["GET", "HEAD"]) &&
      output.access_control.cors_rules["read"].allowed_origins == toset(["https://example.com"]) &&
      output.access_control.cors_rules["read"].expose_headers == toset(["ETag"]) &&
      output.access_control.cors_rules["read"].max_age == 3600
    )
    error_message = "The CORS output must preserve all configured rule attributes."
  }
}
