variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "load_balancer_ip" {
  type = string
}

variable "notification_email" {
  type = string
}

variable "health_check_path" {
  type    = string
  default = "/legacy-orders/health"
}
