variable "name_prefix" {
  type = string
}

variable "repository_names" {
  type    = list(string)
  default = ["frontend", "backend"]
}

variable "tags" {
  type    = map(string)
  default = {}
}
