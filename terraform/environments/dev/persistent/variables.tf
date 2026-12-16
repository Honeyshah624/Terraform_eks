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
variable "state_bucket_name" {
  type = string
}
variable "application_components" {
  type = set(string)
}
variable "network_persistent" {
  type    = bool
  default = false
}
variable "vpc_cidr" {
  type    = string
  default = "10.42.0.0/16"
}
variable "availability_zones" {
  type    = list(string)
  default = []
}
variable "public_subnet_cidrs" {
  type    = list(string)
  default = []
}
variable "private_subnet_cidrs" {
  type    = list(string)
  default = []
}
variable "nat_gateway_mode" {
  type    = string
  default = "single"
}
variable "ecr_tagged_image_count" {
  type    = number
  default = 20
}
variable "extra_tags" {
  type    = map(string)
  default = {}
}
