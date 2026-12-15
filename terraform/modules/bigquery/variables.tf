variable "project_id" {
  type = string
}

variable "location" {
  type    = string
  default = "US"
}

variable "dataset_id" {
  type = string
}

variable "labels" {
  type    = map(string)
  default = {}
}
