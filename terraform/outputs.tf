output "vpc_name" {
  description = "Name of the custom VPC network."
  value       = module.vpc.vpc_name
}

output "app_service_account_email" {
  description = "Least-privilege service account attached to Compute Engine VMs."
  value       = module.iam.app_service_account_email
}

output "load_balancer_ip" {
  description = "External IP address of the Global HTTP Load Balancer."
  value       = module.load_balancer.load_balancer_ip
}

output "backups_bucket_name" {
  description = "Cloud Storage bucket for legacy database/file backups."
  value       = module.storage.backups_bucket_name
}

output "artifacts_bucket_name" {
  description = "Cloud Storage bucket for build artifacts and configs."
  value       = module.storage.artifacts_bucket_name
}

output "bigquery_dataset_id" {
  description = "BigQuery dataset ID for application and migration audit logs."
  value       = module.bigquery.dataset_id
}

output "monitoring_dashboard_id" {
  description = "Cloud Monitoring dashboard resource ID."
  value       = module.monitoring.dashboard_id
}
