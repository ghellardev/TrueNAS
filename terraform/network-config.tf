resource "truenas_network_config" "system" {
  hostname = "truenas"
  domain   = "local"

  ipv4gateway = var.truenas_ipv4_gateway
  ipv6gateway = ""

  # Keep TrueNAS itself independent of the AdGuard app hosted on the NAS.
  nameserver1 = "1.1.1.1"
  nameserver2 = "1.0.0.1"
  nameserver3 = ""

  service_announcement = {
    netbios = true
    mdns    = false
    wsd     = true
  }
}
