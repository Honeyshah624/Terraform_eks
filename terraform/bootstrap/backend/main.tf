data "aws_caller_identity" "current" {}

check "expected_account" {
  assert {
    condition     = data.aws_caller_identity.current.account_id == var.expected_account_id
    error_message = "Authenticated AWS account does not match expected_account_id."

  }
}

module "backend" {
  source      = "../../modules/s3-backend"
  bucket_name = var.bucket_name
  tags        = var.tags
}
