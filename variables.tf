variable "environment" {
  type = string
  description = "The environment slug (prod/staging/dev)"
}

variable "site_name" {
  type = string
  description = "Prefix value for VM and cluster name(s)"
  sensitive = true
}

variable "akv_name" {
  type = string
  description = "Azure Key Vault name"
  sensitive = true
}

variable "akv_resource_group" {
  type = string
  description = "Azure Key Vault resource group name"
  sensitive = true
}

variable "network" {
  type = object({
    subnet = string
    vlan_tag = number
    dns_servers = list(string)
    dns_domain = string
    firewall_zone = string
    reserved_mask_bits = optional(number, 29)
    kube_vip_mask_bits = optional(number, 31)
    control_plane_mask_bits = optional(number, 29)
    worker_mask_bits = optional(number, 27)
  })
  sensitive = true
}

variable "pve_nodes" {
  type = map(object({
    vm_network = optional(object({
      bridge_iface = optional(string)
      iface_model = optional(string)
    }))
    vm_storage = object({
      disk = string
      iso = string
      init = string
    })
  }))
  sensitive = true
}

variable "talos_nodes" {
  type = list(object({
    pve_node = optional(string)
    vcores = number
    ram_mb = number
    disk_gb = optional(number, 64)
    role = string
  }))
  sensitive = true

  validation {
    condition     = alltrue([for node in var.talos_nodes : node.role == "worker" || node.role == "control-plane"])
    error_message = "Node role must be set to either 'worker' or 'control-plane'"
  }
}

variable "talos_version" {
  type = string
  sensitive = true
}

variable "talos_iso_filename" {
  type = string
  sensitive = true
}
