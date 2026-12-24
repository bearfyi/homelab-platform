variable "tags" {
  type = list(string)
  default = []
}

variable "name" {
  type = string
}

variable "ip_addr" {
  type = string
}

variable "gateway_addr" {
  type = string
}

variable "vlan_tag" {
  type = number
}

variable "mask_bits" {
  type = number
}

variable "iface_model" {
  type = string
  default = "virtio"
}

variable "bridge_iface" {
  type = string
  default = "vmbr0"
}

variable "pve_storage" {
  type = object({
    disk = string
    iso = string
    init = string
  })
}

variable "vcores" {
  type = number
}

variable "ram_mb" {
  type = number
}

variable "disk_gb" {
  type = number
}

variable "pve_node" {
  type = string
}

variable "iso_filename" {
  type = string
}
