output "state_parameter_name" {
  value = aws_ssm_parameter.state.name
}
output "lock_table_name" {
  value = aws_dynamodb_table.lock.name
}
output "lock_table_arn" {
  value = aws_dynamodb_table.lock.arn
}
