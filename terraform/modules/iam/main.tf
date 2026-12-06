resource "google_service_account" "app_vm" {
  account_id   = substr("${replace(var.name_prefix, "_", "-")}-vm-sa", 0, 28)
  display_name = "Legacy App Compute Engine Service Account"
  project      = var.project_id
}

resource "google_project_iam_custom_role" "app_runtime_role" {
  role_id     = replace("${var.name_prefix}_runtime_role", "-", "_")
  project     = var.project_id
  title       = "Legacy App Runtime Minimal Role"
  description = "Least-privilege permissions for logging, metrics, and read-only metadata."
  permissions = [
    "logging.logEntries.create",
    "monitoring.timeSeries.create",
    "monitoring.metricDescriptors.get",
  ]
}

resource "google_project_iam_member" "vm_runtime_role" {
  project = var.project_id
  role    = google_project_iam_custom_role.app_runtime_role.name
  member  = "serviceAccount:${google_service_account.app_vm.email}"
}

resource "google_storage_bucket_iam_member" "backups_writer" {
  bucket = var.backups_bucket_name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.app_vm.email}"
}

resource "google_storage_bucket_iam_member" "artifacts_reader" {
  bucket = var.artifacts_bucket_name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.app_vm.email}"
}

resource "google_bigquery_dataset_iam_member" "bq_data_editor" {
  project    = var.project_id
  dataset_id = var.bigquery_dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.app_vm.email}"
}
