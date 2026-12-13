output "instance_group" {
  value = google_compute_region_instance_group_manager.app_mig.instance_group
}

output "mig_name" {
  value = google_compute_region_instance_group_manager.app_mig.name
}
