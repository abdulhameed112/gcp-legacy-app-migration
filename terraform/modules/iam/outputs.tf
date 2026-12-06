output "app_service_account_email" {
  value = google_service_account.app_vm.email
}

output "custom_role_name" {
  value = google_project_iam_custom_role.app_runtime_role.name
}
