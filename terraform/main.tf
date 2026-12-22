locals {
  name_prefix = "${var.app_name}-${var.environment}"
  common_labels = {
    app         = var.app_name
    environment = var.environment
    managed_by  = "terraform"
  }
}

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

module "vpc" {
  source = "./modules/vpc"

  project_id  = var.project_id
  region      = var.region
  name_prefix = local.name_prefix
  subnet_cidr = var.subnet_cidr
}

module "storage" {
  source = "./modules/storage"

  project_id    = var.project_id
  region        = var.region
  name_prefix   = local.name_prefix
  bucket_suffix = random_id.bucket_suffix.hex
  labels        = local.common_labels
}

module "bigquery" {
  source = "./modules/bigquery"

  project_id = var.project_id
  location   = "US"
  dataset_id = replace("${var.app_name}_analytics_${var.environment}", "-", "_")
  labels     = local.common_labels
}

module "iam" {
  source = "./modules/iam"

  project_id            = var.project_id
  name_prefix           = local.name_prefix
  backups_bucket_name   = module.storage.backups_bucket_name
  artifacts_bucket_name = module.storage.artifacts_bucket_name
  bigquery_dataset_id   = module.bigquery.dataset_id
}

module "compute" {
  source = "./modules/compute"

  project_id            = var.project_id
  region                = var.region
  name_prefix           = local.name_prefix
  subnet_id             = module.vpc.subnet_id
  service_account_email = module.iam.app_service_account_email
  machine_type          = var.machine_type
  min_replicas          = var.min_replicas
  max_replicas          = var.max_replicas
  backups_bucket_name   = module.storage.backups_bucket_name
  labels                = local.common_labels
}

module "load_balancer" {
  source = "./modules/load-balancer"

  project_id       = var.project_id
  name_prefix      = local.name_prefix
  instance_group   = module.compute.instance_group
  health_check_url = "/legacy-orders/health"
}

module "monitoring" {
  source = "./modules/monitoring"

  project_id         = var.project_id
  name_prefix        = local.name_prefix
  load_balancer_ip   = module.load_balancer.load_balancer_ip
  notification_email = var.alert_notification_email
  health_check_path  = "/legacy-orders/health"
}
