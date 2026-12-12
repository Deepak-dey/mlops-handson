# CD: GitHub Actions rolls a new image out to the cluster on the VM. There is no stored key:
# GitHub proves who it is with a short-lived token (Workload Identity Federation), and that token
# may only act as the `github-deployer` account, only for this repository, only from the main branch.
# The job then opens an SSH session through Identity-Aware Proxy (OS Login) and runs kubectl.

variable "github_repo" {
  description = "owner/name of the repository that may deploy (case as on GitHub)"
  type        = string
  default     = "Deepak-dey/mlops-handson"
}

resource "google_project_service" "deploy_apis" {
  for_each = toset(["iam.googleapis.com", "iamcredentials.googleapis.com", "sts.googleapis.com", "oslogin.googleapis.com"])

  service            = each.value
  disable_on_destroy = false
}

resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "github-pool"
  display_name              = "GitHub Actions"

  depends_on = [google_project_service.deploy_apis]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"
  display_name                       = "GitHub OIDC"



  # Only this repository, and only runs on the main branch.
  attribute_condition = "assertion.repository == \"${var.github_repo}\" && assertion.ref == \"refs/heads/main\""

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "deployer" {
  account_id   = "github-deployer"
  display_name = "GitHub Actions deployer"
}

# GitHub may act as the deployer account, and nothing else.
resource "google_service_account_iam_member" "github_acts_as_deployer" {
  service_account_id = google_service_account.deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_repo}"
}

# What the deployer needs to run `gcloud compute ssh --tunnel-through-iap` on the VM and use sudo there.
# Granted on the project, because OS Login also reads project metadata; this project holds one VM.
resource "google_project_iam_member" "deployer_iap_tunnel" {
  project = var.project_id
  role    = "roles/iap.tunnelResourceAccessor"
  member  = "serviceAccount:${google_service_account.deployer.email}"
}

resource "google_project_iam_member" "deployer_os_admin_login" {
  project = var.project_id
  role    = "roles/compute.osAdminLogin"
  member  = "serviceAccount:${google_service_account.deployer.email}"
}

# The VM runs as the `duration-vm` account, so whoever logs in to it must be allowed to act as that account.
resource "google_service_account_iam_member" "deployer_acts_as_vm" {
  service_account_id = google_service_account.vm.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.deployer.email}"
}

output "github_variables" {
  description = "Add these three as Variables in GitHub: Settings, Secrets and variables, Actions, Variables"
  value       = <<-EOT
    GCP_WIF_PROVIDER = ${google_iam_workload_identity_pool_provider.github.name}
    GCP_DEPLOYER_SA  = ${google_service_account.deployer.email}
    GCP_PROJECT_ID   = ${var.project_id}
  EOT
}
