resource "adguard_config" "home" {
  rewrites = true

  dns = {
    upstream_dns = [
      "https://1.1.1.1/dns-query",
      "https://1.0.0.1/dns-query"
    ]
    bootstrap_dns = ["1.1.1.1", "1.0.0.1"]
    upstream_mode = "load_balance"
  }

  filtering = {
    enabled         = true
    update_interval = 24
  }
}

resource "adguard_list_filter" "adguard_dns_filter" {
  name = "AdGuard DNS filter"
  url  = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt"
}

resource "adguard_rewrite" "local_services" {
  for_each = toset([
    "nas.home.arpa",
    "photos.home.arpa",
    "ha.home.arpa",
    "torrents.home.arpa",
    "jellyfin.home.arpa",
    var.duckdns_domain,
    "ha.${var.duckdns_domain}",
    "photos.${var.duckdns_domain}",
    "torrents.${var.duckdns_domain}",
    "jellyfin.${var.duckdns_domain}",
    "dns.${var.duckdns_domain}",
    "nas.${var.duckdns_domain}",
    "stremio.${var.duckdns_domain}",
    "dns.home.arpa"
  ])

  domain  = each.value
  answer  = var.service_lan_ip
  enabled = true
}
