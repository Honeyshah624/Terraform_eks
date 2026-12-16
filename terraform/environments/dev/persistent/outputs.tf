output "ecr_repository_urls" {
  value = module.ecr.repository_urls
}
output "lifecycle_state_parameter" {
  value = module.lifecycle.state_parameter_name
}
output "lifecycle_lock_table" {
  value = module.lifecycle.lock_table_name
}
output "infrastructure_policy_arn" {
  value = module.automation_iam.infrastructure_policy_arn
}
output "application_policy_arn" {
  value = module.automation_iam.application_policy_arn
}
output "vpc_id" {
  value = var.network_persistent ? module.vpc[0].vpc_id : null
}
output "public_subnet_ids" {
  value = var.network_persistent ? module.vpc[0].public_subnet_ids : []
}
output "private_subnet_ids" {
  value = var.network_persistent ? module.vpc[0].private_subnet_ids : []
}
