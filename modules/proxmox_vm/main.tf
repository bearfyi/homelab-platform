resource "proxmox_vm_qemu" "vms" {
  name    = var.name
  vmid    = tonumber(join("", slice(split(".", var.ip_addr), 2, 4)))
  os_type = "cloud_init"

  tags        = join(",", var.tags)

  target_node        = var.pve_node
  agent              = 1
  start_at_node_boot = true

  cpu {
    cores = var.vcores
  }
  memory = var.ram_mb

  network {
    id     = 0
    model  = var.iface_model
    bridge = var.bridge_iface
    tag    = var.vlan_tag
  }

  disk {
    type = "cdrom"
    iso  = "${var.pve_storage.iso}:iso/${var.iso_filename}"
    slot = "ide0"
  }

  disk {
    type    = "cloudinit"
    storage = var.pve_storage.init
    slot    = "ide2"
  }

  disk {
    type    = "disk"
    storage = var.pve_storage.disk
    slot    = "virtio0"
    format  = "raw"
    size    = "${var.disk_gb}G"
  }

  boot      = "order=virtio0;ide0"
  ipconfig0 = "ip=${var.ip_addr}/${var.mask_bits},gw=${var.gateway_addr}"

  startup_shutdown {
    order            = null
    shutdown_timeout = null
    startup_delay    = null
  }
}
