variable "name" {
  type = string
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
  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be none, single, or per_az."
  }
}
variable "enable_dns_hostnames" {
  type    = bool
  default = true
}
variable "tags" {
  type    = map(string)
  default = {}
}
