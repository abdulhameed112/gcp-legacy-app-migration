variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "bucket_suffix" {
  type = string
}

variable "labels" {
  type    = map(string)
  default = {}
}
