output "dashboard_id" {
  value = google_monitoring_dashboard.app_dashboard.id
}

output "uptime_check_id" {
  value = google_monitoring_uptime_check_config.app_uptime.uptime_check_id
}
