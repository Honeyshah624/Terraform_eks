variable "aws_region" {
  type = string
}
variable "expected_account_id" {
  type = string
}
variable "project_name" {
  type = string
}
variable "environment" {
  type = string
}
variable "cluster_name" {
  type = string
}
variable "kubernetes_version" {
  type = string
}
variable "create_vpc" {
  type    = bool
  default = true
}
variable "network_persistent" {
  type    = bool
  default = false
}
variable "state_bucket_name" {
  type    = string
  default = null
}
variable "persistent_state_key" {
  type    = string
  default = null
}
variable "existing_vpc_id" {
  type    = string
  default = null
}
variable "existing_public_subnet_ids" {
  type    = list(string)
  default = []
}
variable "existing_private_subnet_ids" {
  type    = list(string)
  default = []
}
variable "vpc_cidr" {
  type = string
}
variable "availability_zones" {
  type = list(string)
}
variable "public_subnet_cidrs" {
  type = list(string)
}
variable "private_subnet_cidrs" {
  type = list(string)
}
variable "nat_gateway_mode" {
  type    = string
  default = "single"
}
variable "endpoint_public_access" {
  type    = bool
  default = true
}
variable "endpoint_private_access" {
  type    = bool
  default = true
}
variable "cluster_public_access_cidrs" {
  type    = list(string)
  default = ["127.0.0.1/32"]
}
variable "enabled_cluster_log_types" {
  type    = list(string)
  default = ["api", "audit", "authenticator"]
}
variable "auto_mode_node_pools" {
  type    = list(string)
  default = ["system", "general-purpose"]
}
variable "eks_access_entries" {
  type    = map(object({ principal_arn = string, type = optional(string, "STANDARD"), user_name = optional(string), policy_arn = optional(string, "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"), scope_type = optional(string, "cluster"), namespaces = optional(list(string), []) }))
  default = {}
}
variable "iam_permissions_boundary_arn" {
  type    = string
  default = null
}
variable "deletion_protection" {
  type    = bool
  default = false
}
variable "extra_tags" {
  type    = map(string)
  default = {}
}

