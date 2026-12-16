variable "repository_names" {
  type = set(string)
}
variable "image_tag_mutability" {
  type    = string
  default = "IMMUTABLE"
}
variable "scan_on_push" {
  type    = bool
  default = true
}
variable "untagged_image_retention_days" {
  type    = number
  default = 7
}
variable "tagged_image_count" {
  type    = number
  default = 20
}
variable "tags" {
  type    = map(string)
  default = {}
}
