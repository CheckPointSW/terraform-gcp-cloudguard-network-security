# Use additive memberships: never replace other principals in the project's IAM policy.
resource "google_project_iam_member" "consumer_intercept_user" {
  for_each = toset(var.consumer_service_account_emails)

  project = var.project
  role    = "roles/networksecurity.interceptDeploymentExternalUser"
  member  = "serviceAccount:${each.value}"
}
