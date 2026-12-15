output "dataset_id" {
  value = google_bigquery_dataset.analytics.dataset_id
}

output "app_logs_table_id" {
  value = google_bigquery_table.app_logs.table_id
}

output "migration_audit_table_id" {
  value = google_bigquery_table.migration_audit.table_id
}
