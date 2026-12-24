locals {
  shared_config_template_paths = [ for filename in fileset("${path.module}/resources/config/shared", "*.{yml,yaml,yml.tftpl,yaml.tftpl}") : "${path.module}/resources/config/shared/${filename}" ]
  control_plane_config_template_paths = concat(
    [ for filename in fileset("${path.module}/resources/config/control-plane", "*.{yml,yaml,yml.tftpl,yaml.tftpl}") : "${path.module}/resources/config/control-plane/${filename}" ],
    local.shared_config_template_paths
  )
  worker_config_template_paths = concat(
    [ for filename in fileset("${path.module}/resources/config/worker", "*.{yml,yaml,yml.tftpl,yaml.tftpl}") : "${path.module}/resources/config/worker/${filename}" ],
    local.shared_config_template_paths
  )
}

resource "talos_machine_secrets" "this" {}

data "talos_image_factory_extensions_versions" "this" {
  talos_version = var.talos_version
  filters = {
    names = [
      "qemu-guest-agent",
      "iscsi-tools",
      "util-linux-tools",
      "nfs-utils",
      "nfsd"
    ]
  }
}

resource "talos_image_factory_schematic" "this" {
  schematic = yamlencode(
    {
      customization = {
        systemExtensions = {
          officialExtensions = data.talos_image_factory_extensions_versions.this.extensions_info.*.name
        }
      }
    }
  )
}

data "talos_image_factory_urls" "this" {
  talos_version = var.talos_version
  schematic_id  = talos_image_factory_schematic.this.id
  platform      = "nocloud"
  architecture  = "amd64"
}

data "talos_machine_configuration" "controlplanes_config" {
  cluster_name     = var.cluster_name
  cluster_endpoint = "https://${var.kube_vip}:6443"
  machine_type     = "controlplane"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
}

data "talos_machine_configuration" "workers_config" {
  cluster_name     = var.cluster_name
  cluster_endpoint = "https://${var.kube_vip}:6443"
  machine_type     = "worker"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = [for k, v in var.control_plane_nodes : v.ip]
}

resource "talos_machine_configuration_apply" "controlplanes_config_apply" {
  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.controlplanes_config.machine_configuration
  for_each                    = var.control_plane_nodes
  node                        = each.value.ip
  apply_mode                  = "auto"

  config_patches = [for filepath in local.control_plane_config_template_paths : templatefile(filepath, {
    install_image = data.talos_image_factory_urls.this.urls.installer
    ip_addr = each.value.ip
    hostnames = concat([each.key], [for domain in var.dns_domains : "${each.key}.${domain}" ])
    nameservers = var.dns_servers
    dns_domains = var.dns_domains

    kube_vip = var.kube_vip
  })]
}

resource "talos_machine_configuration_apply" "workers_config_apply" {
  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.workers_config.machine_configuration
  for_each                    = var.worker_nodes
  node                        = each.value.ip
  apply_mode                  = "auto"
  config_patches = [for filepath in local.worker_config_template_paths : templatefile(filepath, {
    install_image = data.talos_image_factory_urls.this.urls.installer
    ip_addr = each.value.ip
    hostnames = concat([each.key], [for domain in var.dns_domains : "${each.key}.${domain}" ])
    nameservers = var.dns_servers
    dns_domains = var.dns_domains
  })]
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [talos_machine_configuration_apply.controlplanes_config_apply]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = [for k, v in var.control_plane_nodes : v.ip][0]
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on = [talos_machine_bootstrap.this]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = [for k, v in var.control_plane_nodes : v.ip][0]
}

data "talos_cluster_health" "this" {
  depends_on = [talos_machine_bootstrap.this, talos_cluster_kubeconfig.this]

  client_configuration = talos_machine_secrets.this.client_configuration
  control_plane_nodes  = [for k, v in var.control_plane_nodes : v.ip]
  endpoints            = [for k, v in var.control_plane_nodes : v.ip]
  worker_nodes         = [for k, v in var.worker_nodes : v.ip]
}
