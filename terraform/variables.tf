variable "project_id" {
  description = "GCP Project ID where resources will be deployed."
  type        = string
}

variable "region" {
  description = "Default GCP region for regional resources."
  type        = string
  default     = "us-east1"
}

variable "environment" {
  description = "Deployment environment label (dev, staging, prod)."
  type        = string
  default     = "prod"
}

variable "app_name" {
  description = "Short application name prefix used for naming resources."
  type        = string
  default     = "legacy-orders"
}

variable "subnet_cidr" {
  description = "Primary CIDR block for the private application subnet."
  type        = string
  default     = "10.20.0.0/24"
}

variable "machine_type" {
  description = "Compute Engine machine type for Managed Instance Group VMs."
  type        = string
  default     = "e2-small"
}

variable "min_replicas" {
  description = "Minimum number of instances in the Managed Instance Group."
  type        = number
  default     = 1
}

variable "max_replicas" {
  description = "Maximum number of instances in the Managed Instance Group."
  type        = number
  default     = 3
}

variable "alert_notification_email" {
  description = "Email address for Cloud Monitoring alert notifications."
  type        = string
}
