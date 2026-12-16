variable "cluster_name" {
  type = string
}
variable "kubernetes_version" {
  type = string
}
variable "cluster_role_arn" {
  type = string
}
variable "node_role_arn" {
  type = string
}
variable "subnet_ids" {
  type = list(string)
}
variable "security_group_ids" {
  type    = list(string)
  default = []
}
variable "endpoint_private_access" {
  type    = bool
  default = true
}
variable "endpoint_public_access" {
  type    = bool
  default = true
}
variable "public_access_cidrs" {
  type    = list(string)
  default = ["127.0.0.1/32"]
}
variable "enabled_cluster_log_types" {
  type    = list(string)
  default = ["api", "audit", "authenticator"]
}
variable "node_pools" {
  type    = list(string)
  default = ["system", "general-purpose"]
}
variable "bootstrap_cluster_creator_admin_permissions" {
  type    = bool
  default = false
}
variable "deletion_protection" {
  type    = bool
  default = false
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "encryption_kms_key_arn" { type = string }
