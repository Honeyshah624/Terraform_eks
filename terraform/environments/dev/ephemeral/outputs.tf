output "cluster_name" {
  value = module.eks.cluster_name
}
output "cluster_arn" {
  value = module.eks.cluster_arn
}
output "cluster_endpoint" {
  value     = module.eks.endpoint
  sensitive = true
}
output "cluster_security_group_id" {
  value = module.eks.cluster_security_group_id
}
output "cluster_role_arn" {
  value = module.iam.cluster_role_arn
}
output "node_role_arn" {
  value = module.iam.node_role_arn
}
output "vpc_id" {
  value = local.vpc_id
}
output "public_subnet_ids" {
  value = local.public_subnet_ids
}
output "private_subnet_ids" {
  value = local.private_subnet_ids
}
output "nat_gateway_ids" {
  value = var.create_vpc && !var.network_persistent ? module.vpc[0].nat_gateway_ids : []
}
output "nat_eip_allocation_ids" {
  value = var.create_vpc && !var.network_persistent ? module.vpc[0].nat_eip_allocation_ids : []
}
