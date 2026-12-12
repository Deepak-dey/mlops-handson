output "model_bucket" {
  description = "Bucket that holds mlflow.db and the model files"
  value       = google_storage_bucket.model.name
}

output "vm_public_ip" {
  description = "Ephemeral public IP of the VM (inbound traffic is closed)"
  value       = google_compute_instance.stream.network_interface[0].access_config[0].nat_ip
}

output "upload_model" {
  description = "Run once from the mlops-handson folder on your Mac"
  value       = <<-EOT
    gcloud storage cp experiment/mlflow.db gs://${google_storage_bucket.model.name}/experiment/mlflow.db
    gcloud storage rsync --recursive hands-on1/mlruns gs://${google_storage_bucket.model.name}/mlruns
  EOT
}

output "tunnel" {
  description = "Keep this running, then use http://localhost:9696"
  value       = "gcloud compute ssh ${google_compute_instance.stream.name} --zone ${var.zone} --project ${var.project_id} --tunnel-through-iap -- -N -L 9696:localhost:9696"
}

output "startup_log" {
  description = "See what the startup script did"
  value       = "gcloud compute ssh ${google_compute_instance.stream.name} --zone ${var.zone} --project ${var.project_id} --tunnel-through-iap --command 'sudo journalctl -u google-startup-scripts.service -n 80 --no-pager'"
}

output "redeploy" {
  description = "Pull the repo again and re-apply the manifests without recreating the VM"
  value       = "gcloud compute ssh ${google_compute_instance.stream.name} --zone ${var.zone} --project ${var.project_id} --tunnel-through-iap --command 'sudo google_metadata_script_runner startup'"
}

output "pods" {
  description = "Pods on the VM's cluster"
  value       = "gcloud compute ssh ${google_compute_instance.stream.name} --zone ${var.zone} --project ${var.project_id} --tunnel-through-iap --command 'sudo k3s kubectl get pods -o wide'"
}

output "partitions" {
  description = "Which pod owns which partition of the rides topic"
  value       = "gcloud compute ssh ${google_compute_instance.stream.name} --zone ${var.zone} --project ${var.project_id} --tunnel-through-iap --command 'sudo k3s kubectl exec deploy/redpanda -- rpk group describe duration-scorer'"
}
