resource "google_bigquery_dataset" "analytics" {
  dataset_id                  = var.dataset_id
  project                     = var.project_id
  location                    = var.location
  friendly_name               = "Legacy App Migration Analytics"
  description                 = "Stores application request logs and migration audit checksums."
  default_table_expiration_ms = null
  labels                      = var.labels
}

resource "google_bigquery_table" "app_logs" {
  dataset_id = google_bigquery_dataset.analytics.dataset_id
  project    = var.project_id
  table_id   = "app_logs"
  labels     = var.labels

  time_partitioning {
    type  = "DAY"
    field = "timestamp"
  }

  clustering = ["service", "severity"]
  schema     = file("${path.module}/schemas/app_logs.json")
}

resource "google_bigquery_table" "migration_audit" {
  dataset_id = google_bigquery_dataset.analytics.dataset_id
  project    = var.project_id
  table_id   = "migration_audit"
  labels     = var.labels

  time_partitioning {
    type  = "DAY"
    field = "migrated_at"
  }

  clustering = ["table_name", "status"]
  schema     = file("${path.module}/schemas/migration_audit.json")
}
