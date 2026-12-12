locals {
  apis = ["compute.googleapis.com", "iap.googleapis.com", "storage.googleapis.com"]
}


resource "google_project_service" "apis" {
  for_each = toset(local.apis)

  service            = each.value
  disable_on_destroy = false
}

# The model travels Mac -> bucket -> VM. This is the cloud version of the hostPath/volume shortcut.
resource "google_storage_bucket" "model" {
  name                        = "${var.project_id}-duration-model"
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = true

  depends_on = [google_project_service.apis]
}


resource "google_service_account" "vm" {
  account_id   = "duration-vm"
  display_name = "duration-stream VM"
}

resource "google_storage_bucket_iam_member" "vm_reads_model" {
  bucket = google_storage_bucket.model.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.vm.email}"
}

# SSH only through Identity-Aware Proxy (Google's own range). Port 9696 is not opened at all:
# the cluster publishes the Service on the VM itself, and you reach it through an SSH tunnel.
resource "google_compute_firewall" "iap_ssh" {
  name          = "duration-allow-iap-ssh"
  network       = "default"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["duration-vm"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  depends_on = [google_project_service.apis]
}

# Changing metadata_startup_script replaces the VM, which runs the script again from scratch.
resource "google_compute_instance" "stream" {
  name         = "duration-stream"
  machine_type = var.machine_type
  tags         = ["duration-vm"]

  allow_stopping_for_update = true

  # OS Login: SSH access follows IAM roles, which is how the CD job gets in (see deploy.tf)
  metadata = {
    enable-oslogin = "TRUE"
  }

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = var.disk_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = "default"

    # Ephemeral public IP, needed to reach GitHub, GHCR and Docker Hub. Inbound stays closed.
    access_config {}
  }

  service_account {
    email  = google_service_account.vm.email
    scopes = ["cloud-platform"]
  }

  metadata_startup_script = templatefile("${path.module}/startup.sh.tftpl", {
    bucket               = google_storage_bucket.model.name
    repo_url             = var.repo_url
    repo_ref             = var.repo_ref
    image                = var.image
    run_id               = var.run_id
    model_artifact       = var.model_artifact
    sklearn_version      = var.sklearn_version
    mlflow_version       = var.mlflow_version
    mlflow_dir           = var.mlflow_dir
    mlflow_artifacts_dir = var.mlflow_artifacts_dir
  })

  depends_on = [
    google_project_service.apis,
    google_storage_bucket_iam_member.vm_reads_model,
  ]
}
