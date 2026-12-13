resource "google_compute_instance_template" "app" {
  name_prefix  = "${var.name_prefix}-tpl-"
  project      = var.project_id
  region       = var.region
  machine_type = var.machine_type
  tags         = ["legacy-app-vm"]
  labels       = var.labels

  disk {
    source_image = "debian-cloud/debian-12"
    auto_delete  = true
    boot         = true
    disk_size_gb = 20
    disk_type    = "pd-balanced"
  }

  network_interface {
    subnetwork = var.subnet_id
    # No external IP: egress uses Cloud NAT, SSH uses IAP
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  service_account {
    email  = var.service_account_email
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  metadata = {
    enable-oslogin = "TRUE"
    startup-script = templatefile("${path.module}/startup.sh.tftpl", {
      backups_bucket_name = var.backups_bucket_name
    })
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_compute_health_check" "autohealing" {
  name                = "${var.name_prefix}-autoheal-hc"
  project             = var.project_id
  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = 8080
    request_path = "/legacy-orders/health"
  }
}

resource "google_compute_region_instance_group_manager" "app_mig" {
  name               = "${var.name_prefix}-mig"
  project            = var.project_id
  region             = var.region
  base_instance_name = "${var.name_prefix}-vm"

  version {
    instance_template = google_compute_instance_template.app.id
  }

  named_port {
    name = "http"
    port = 8080
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.autohealing.id
    initial_delay_sec = 180
  }
}

resource "google_compute_region_autoscaler" "app_autoscaler" {
  name    = "${var.name_prefix}-autoscaler"
  project = var.project_id
  region  = var.region
  target  = google_compute_region_instance_group_manager.app_mig.id

  autoscaling_policy {
    min_replicas    = var.min_replicas
    max_replicas    = var.max_replicas
    cooldown_period = 60

    cpu_utilization {
      target = 0.65
    }
  }
}
