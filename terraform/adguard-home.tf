# AdGuard Home DNS filtering and local DNS rewrites.
# Its DNS and initial setup ports bind only to the dedicated .2 address.

import {
  to = truenas_network_interface.lan
  id = "eno1"
}

resource "truenas_network_interface" "lan" {
  name      = "eno1"
  type      = "PHYSICAL"
  ipv4_dhcp = false
  ipv6_auto = true
  aliases = [
    {
      address = var.truenas_lan_ip
      netmask = 24
      type    = "INET"
    },
    {
      address = var.service_lan_ip
      netmask = 24
      type    = "INET"
    }
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_dataset" "adguard_home" {
  name          = "apps/adguard-home"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_app" "adguard_home" {
  name       = "adguard-home"
  custom_app = true
  running    = true

  depends_on = [
    truenas_network_interface.lan,
    truenas_dataset.adguard_home
  ]

  custom_compose_config_string = <<-YAML
    name: adguard-home

    services:
      adguard-home:
        image: adguard/adguardhome:v0.107.79
        container_name: adguard-home
        ports:
          - "${var.service_lan_ip}:53:53/tcp"
          - "${var.service_lan_ip}:53:53/udp"
          - "${var.service_lan_ip}:3000:3000/tcp"
          - "${var.service_lan_ip}:3001:80/tcp"
        volumes:
          - /mnt/apps/adguard-home/work:/opt/adguardhome/work
          - /mnt/apps/adguard-home/conf:/opt/adguardhome/conf
        environment:
          TZ: Europe/Bucharest
        restart: unless-stopped
  YAML
}
