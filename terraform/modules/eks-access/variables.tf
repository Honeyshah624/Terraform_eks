variable "cluster_name" {
  type = string
}
variable "access_entries" {
  type = map(object({
    principal_arn = string
    type          = optional(string, "STANDARD")
    user_name     = optional(string)
    policy_arn    = optional(string, "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy")
    scope_type    = optional(string, "cluster")
    namespaces    = optional(list(string), [])
  }))
  default = {}
}
variable "tags" {
  type    = map(string)
  default = {}
}
