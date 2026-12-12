variable "project_id" {
  description = "GCP project ID (the ID, not the display name)"
  type        = string
}

variable "run_id" {
  description = "MLflow run that holds the model (RUN_ID in .env)"
  type        = string
}

variable "region" {
  description = "Region for the bucket and the VM"
  type        = string
  default     = "asia-south1"
}

variable "zone" {
  description = "Zone for the VM"
  type        = string
  default     = "asia-south1-a"
}

variable "machine_type" {
  description = "e2-standard-2 (8 GB): k3s (about 0.6 GB), Redpanda (up to 1.5 GB) and 3 service pods fit, with room for a rolling update. e2-medium (4 GB) is too tight."
  type        = string
  default     = "e2-standard-2"
}

variable "disk_gb" {
  description = "Boot disk size in GB"
  type        = number
  default     = 30
}

variable "repo_url" {
  description = "Repository the VM clones for the k8s/ manifests (must be public)"
  type        = string
  default     = "https://github.com/Deepak-dey/mlops-handson.git"
}

variable "repo_ref" {
  description = "Branch to deploy (a branch name, not a tag)"
  type        = string
  default     = "main"
}

variable "image" {
  description = "Image built by CI and pushed to GHCR (the package must be public)"
  type        = string
  default     = "ghcr.io/deepak-dey/duration-service:latest"
}

variable "model_artifact" {
  description = "Name the model was logged under in the run (MODEL_ARTIFACT in .env)"
  type        = string
  default     = "model-rf"
}

variable "sklearn_version" {
  description = "scikit-learn version that trained the model"
  type        = string
  default     = "1.5.1"
}

variable "mlflow_version" {
  description = "MLflow version that wrote mlflow.db"
  type        = string
  default     = "3.17.2"
}

variable "mlflow_dir" {
  description = "Absolute path of mlflow.db's folder. Must equal the path on your Mac: MLflow stores absolute paths."
  type        = string
  default     = "/Users/deepak/mlops/mlops-handson/experiment"
}

variable "mlflow_artifacts_dir" {
  description = "Absolute path of the model files (MLFLOW_ARTIFACTS_DIR). Must equal the path on your Mac."
  type        = string
  default     = "/Users/deepak/mlops/mlops-handson/hands-on1/mlruns"
}