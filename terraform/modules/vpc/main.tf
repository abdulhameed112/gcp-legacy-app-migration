resource "google_compute_network" "vpc" {
  name                    = "${var.name_prefix}-vpc"
  project                 = var.project_id
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "app_subnet" {
  name                     = "${var.name_prefix}-app-subnet"
  project                  = var.project_id
  region                   = var.region
  network                  = google_compute_network.vpc.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_router" "nat_router" {
  name    = "${var.name_prefix}-router"
  project = var.project_id
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "cloud_nat" {
  name                               = "${var.name_prefix}-nat"
  project                            = var.project_id
  region                             = var.region
  router                             = google_compute_router.nat_router.name
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# Allow traffic only from Google Cloud Load Balancer & Health Check ranges
resource "google_compute_firewall" "allow_lb_health_checks" {
  name      = "${var.name_prefix}-allow-lb-hc"
  project   = var.project_id
  network   = google_compute_network.vpc.id
  direction = "INGRESS"

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["legacy-app-vm"]

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }
}

# Allow SSH only via Identity-Aware Proxy (never expose port 22 to 0.0.0.0/0)
resource "google_compute_firewall" "allow_iap_ssh" {
  name      = "${var.name_prefix}-allow-iap-ssh"
  project   = var.project_id
  network   = google_compute_network.vpc.id
  direction = "INGRESS"

  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["legacy-app-vm"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
