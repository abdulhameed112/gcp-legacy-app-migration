resource "google_monitoring_notification_channel" "email" {
  display_name = "${var.name_prefix} Ops Email"
  project      = var.project_id
  type         = "email"

  labels = {
    email_address = var.notification_email
  }
}

resource "google_monitoring_uptime_check_config" "app_uptime" {
  display_name = "${var.name_prefix}-uptime-check"
  project      = var.project_id
  timeout      = "10s"
  period       = "60s"

  http_check {
    path           = var.health_check_path
    port           = 80
    use_ssl        = false
    request_method = "GET"
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = var.load_balancer_ip
    }
  }
}

resource "google_monitoring_alert_policy" "uptime_failure" {
  display_name = "${var.name_prefix} Uptime Check Failing"
  project      = var.project_id
  combiner     = "OR"

  conditions {
    display_name = "Uptime check failed"
    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND resource.type=\"uptime_url\" AND metric.label.check_id=\"${google_monitoring_uptime_check_config.app_uptime.uptime_check_id}\""
      duration        = "120s"
      comparison      = "COMPARISON_LT"
      threshold_value = 1

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.label.host"]
      }
    }
  }

  notification_channels = [google_monitoring_notification_channel.email.id]

  documentation {
    content   = "Legacy Orders uptime check failed on Load Balancer IP ${var.load_balancer_ip}. Check MIG health and docs/cutover-runbook.md."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_dashboard" "app_dashboard" {
  project = var.project_id
  dashboard_json = jsonencode({
    displayName = "${var.name_prefix} Migration Overview"
    gridLayout = {
      columns = "2"
      widgets = [
        {
          title = "Compute Engine CPU Utilization"
          xyChart = {
            dataSets = [{
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" resource.type=\"gce_instance\""
                }
              }
            }]
          }
        },
        {
          title = "HTTP Load Balancer Request Count"
          xyChart = {
            dataSets = [{
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "metric.type=\"loadbalancing.googleapis.com/https/request_count\" resource.type=\"https_lb_rule\""
                }
              }
            }]
          }
        }
      ]
    }
  })
}
