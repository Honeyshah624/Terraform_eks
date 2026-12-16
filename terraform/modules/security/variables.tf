variable "name" {
  type = string
}
variable "vpc_id" {
  type = string
}
variable "create_cluster_security_group" {
  type    = bool
  default = false
}
variable "egress_rules" {
  type    = map(object({ protocol = string, from_port = number, to_port = number, cidr_blocks = optional(list(string), []), ipv6_cidr_blocks = optional(list(string), []) }))
  default = {}
}
variable "tags" {
  type    = map(string)
  default = {}
}
