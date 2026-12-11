variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "instance_group" {
  type = string
}

variable "health_check_url" {
  type    = string
  default = "/legacy-orders/health"
}
