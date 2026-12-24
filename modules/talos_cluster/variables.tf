variable "cluster_name" {
  type = string
}

variable "talos_version" {
  type = string
}

variable "dns_servers" {
  type = list(string)
}

variable "dns_domains" {
  type = list(string)
}

variable "kube_vip" {
  type = string
}

variable "control_plane_nodes" {
  type = map(object({
    ip = string
  }))
}

variable "worker_nodes" {
  type = map(object({
    ip = string
  }))
}
