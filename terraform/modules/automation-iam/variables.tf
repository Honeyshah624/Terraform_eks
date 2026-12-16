variable "name_prefix" {
  type = string
}
variable "ecr_repository_arns" {
  type = list(string)
}
variable "state_bucket_arn" {
  type = string
}
variable "state_parameter_arn" {
  type = string
}
variable "lock_table_arn" {
  type = string
}
variable "create_infrastructure_policy" {
  type    = bool
  default = true
}
variable "create_application_policy" {
  type    = bool
  default = true
}
variable "tags" {
  type    = map(string)
  default = {}
}
