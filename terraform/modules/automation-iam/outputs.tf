output "application_policy_arn" {
  value = try(aws_iam_policy.application[0].arn, null)
}
output "infrastructure_policy_arn" {
  value = try(aws_iam_policy.infrastructure[0].arn, null)
}
