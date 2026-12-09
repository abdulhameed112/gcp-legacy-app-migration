output "backups_bucket_name" {
  value = google_storage_bucket.backups.name
}

output "artifacts_bucket_name" {
  value = google_storage_bucket.artifacts.name
}
