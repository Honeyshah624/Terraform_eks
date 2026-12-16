resource "aws_ssm_parameter" "state" {
  name        = "/${var.name_prefix}/lifecycle/state"
  description = "EKS environment lifecycle state"
  type        = "String"
  value       = var.initial_state
  overwrite   = true
  lifecycle {
    ignore_changes = [value]
  }
  tags = var.tags
}

resource "aws_dynamodb_table" "lock" {
  name         = "${var.name_prefix}-lifecycle-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "environment"
  attribute {
    name = "environment"
    type = "S"
  }
  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }
  point_in_time_recovery {
    enabled = true
  }
  server_side_encryption {
    enabled = true
  }
  tags = var.tags
}
