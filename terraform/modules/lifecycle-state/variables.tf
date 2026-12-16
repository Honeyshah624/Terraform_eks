variable "name_prefix" {
  type = string
}
variable "initial_state" {
  type    = string
  default = "OFFLINE"
}
variable "tags" {
  type    = map(string)
  default = {}
}
