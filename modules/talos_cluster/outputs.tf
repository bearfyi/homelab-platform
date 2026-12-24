output "kubeconfig" {
  value = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive = true
}

output "talosconfig" {
  value = data.talos_client_configuration.this.talos_config
  sensitive = true
}

output "client_credentials" {
  value = {
    host = "https://${var.kube_vip}:6443"
    ca_certificate = base64decode(talos_machine_secrets.this.client_configuration.ca_certificate)
    client_key = base64decode(talos_machine_secrets.this.client_configuration.client_key)
    client_certificate = base64decode(talos_machine_secrets.this.client_configuration.client_certificate)
  }
  sensitive = true
}
