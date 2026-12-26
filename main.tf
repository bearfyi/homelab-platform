locals {
  control_plane_nodes_list = [ for node in var.talos_nodes : node if node.role == "control-plane" ]
  worker_nodes_list        = [ for node in var.talos_nodes : node if node.role == "worker" ]

  control_plane_nodes = { for i, node in local.control_plane_nodes_list :
    "${var.site_name}-${var.environment}-cp${i + 1}" => merge(node, {
      ip = cidrhost(module.subnets.network_cidr_blocks["control-plane"], i)
    })
  }

  worker_nodes = { for i, node in local.worker_nodes_list :
    "${var.site_name}-${var.environment}-w${i + 1}" => merge(node, {
      ip = cidrhost(module.subnets.network_cidr_blocks["workers"], i)
    })
  }

  all_nodes = merge(local.control_plane_nodes, local.worker_nodes)

  network_gateway = split("/", var.network.subnet)[0]
  network_mask_bits = split("/", var.network.subnet)[1]

}

module "subnets" {
  source = "hashicorp/subnets/cidr"
  base_cidr_block = var.network.subnet
  networks = [
    { name = null, new_bits = var.network.reserved_mask_bits - local.network_mask_bits },
    { name = "kube-vip", new_bits = var.network.kube_vip_mask_bits - local.network_mask_bits },
    { name = "control-plane", new_bits = var.network.control_plane_mask_bits - local.network_mask_bits },
    { name = "workers", new_bits = var.network.worker_mask_bits - local.network_mask_bits }
  ]
}

resource "unifi_dns_record" "node_dns_a_records" {
  for_each = local.all_nodes

  name   = "${each.key}.${var.network.dns_domain}"
  record = each.value.ip
  type   = "A"
}

data "unifi_firewall_zone" "this" {
  name = var.network.firewall_zone
}

resource "unifi_network" "this" {
  name             = "${title(var.site_name)} ${title(var.environment)} Nodes"
  subnet           = var.network.subnet
  vlan_id          = var.network.vlan_tag
  domain_name      = var.network.dns_domain
  dhcp_enabled     = false
  purpose          = "corporate"
  firewall_zone_id = data.unifi_firewall_zone.this.id
}

module "talos_vms" {
  depends_on = [ unifi_network.this ]
  source = "./modules/proxmox_vm"
  for_each = local.all_nodes

  name = each.key
  tags = [var.environment, each.value.role]

  ip_addr = each.value.ip
  gateway_addr = local.network_gateway
  vlan_tag = var.network.vlan_tag
  mask_bits = local.network_mask_bits

  vcores = each.value.vcores
  ram_mb = each.value.ram_mb
  disk_gb = each.value.disk_gb

  pve_node = each.value.pve_node != null ? each.value.pve_node : keys(var.pve_nodes)[0]
  pve_storage = {
    disk = "data"
    iso = "local"
    init = "local"
  }

  iso_filename = var.talos_iso_filename
}

module "talos_cluster" {
  depends_on = [ module.talos_vms ]
  source = "./modules/talos_cluster"

  cluster_name = "${title(var.site_name)} ${title(var.environment)}"
  talos_version = var.talos_version

  dns_servers = var.network.dns_servers
  dns_domains = [ var.network.dns_domain ]
  kube_vip = cidrhost(module.subnets.network_cidr_blocks["kube-vip"], 0)

  control_plane_nodes = local.control_plane_nodes
  worker_nodes = local.worker_nodes
}

resource "azurerm_key_vault_secret" "talosconfig" {
  name         = "talosconfig"
  value        = module.talos_cluster.talosconfig
  content_type = "application/yaml"
  key_vault_id = data.azurerm_key_vault.this.id
}

resource "azurerm_key_vault_secret" "kubeconfig" {
  name         = "kubeconfig"
  value        = module.talos_cluster.kubeconfig
  content_type = "application/yaml"
  key_vault_id = data.azurerm_key_vault.this.id
}

resource "azurerm_key_vault_secret" "clientcreds" {
  name         = "clientcreds"
  value        = replace(jsonencode(module.talos_cluster.client_credentials), "\n", "")
  content_type = "application/json"
  key_vault_id = data.azurerm_key_vault.this.id
}
