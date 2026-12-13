# 03 — Networking

## Home LAN

| Item | Current value | Notes |
|---|---|---|
| LAN | `192.168.0.0/24` | Caddy's LAN allow rule currently covers this subnet. |
| Gateway | `192.168.0.1` | Declared in Terraform; verify against the router after network changes. |
| TrueNAS management | `192.168.0.174` | HTTPS GUI on TCP `8443`; direct fallback. |
| Service address | `192.168.0.2` | AdGuard DNS on TCP/UDP `53`; Caddy on TCP `80` and `443`; AdGuard admin on TCP `3001`. |
| Interface | `eno1` | Terraform assigns both static IPv4 addresses and retains IPv6 auto configuration. |
| TrueNAS DNS | `1.1.1.1`, `1.0.0.1` | TrueNAS host resolvers, independent of the AdGuard app. |

The router should reserve `.174` and `.2` outside its DHCP allocation. Do not add WAN port forwards for AdGuard, Caddy, the TrueNAS GUI, or application ports.

## DNS and HTTPS names

AdGuard on `192.168.0.2` rewrites the DuckDNS apex and each service prefix to `192.168.0.2`. Caddy routes each host name to the service listed below. A separate DuckDNS updater app refreshes the public IPv4 record every five minutes; Caddy's DuckDNS plugin handles certificate TXT validation, not public A-record updates. The wildcard certificate is obtained with DNS-01 validation, so certificate issuance does not require inbound router ports.

| URL | Destination | LAN DNS answer |
|---|---|---|
| `https://photos.ghellardshomelab.duckdns.org` | Immich, `192.168.0.174:2283` | `192.168.0.2` |
| `https://ha.ghellardshomelab.duckdns.org` | Home Assistant, `192.168.0.174:8123` | `192.168.0.2` |
| `https://torrents.ghellardshomelab.duckdns.org` | qBittorrent via Gluetun, `192.168.0.174:8080` | `192.168.0.2` |
| `https://jellyfin.ghellardshomelab.duckdns.org` | Jellyfin, `192.168.0.174:8096` | `192.168.0.2` |
| `https://dns.ghellardshomelab.duckdns.org` | AdGuard admin, `192.168.0.2:3001` | `192.168.0.2` |
| `https://nas.ghellardshomelab.duckdns.org` | TrueNAS GUI, `192.168.0.174:8443` | `192.168.0.2` |
| `https://stremio.ghellardshomelab.duckdns.org` | Stremio-Jellyfin add-on, `192.168.0.174:7000` | `192.168.0.2` |

The DuckDNS apex remains a Jellyfin alias. The Stremio add-on's earlier `:9443` address also remains configured. The old `*.home.arpa` routes remain available and use Caddy's private CA; prefer the DuckDNS names where client devices need a publicly trusted certificate.

The DuckDNS apex and HA prefix were checked against public DNS and returned the same current WAN address. The updater's first DuckDNS API call succeeded and reported that the record already matched. Caddy still rejects non-LAN clients and there are no router port forwards, so a public DNS answer alone does not provide remote access. At home, clients must query AdGuard (directly or through the router) to receive the local `.2` answer. A client using a VPN resolver such as NordLynx may bypass AdGuard and get the public WAN answer instead. See the [Tailscale setup guide](11-tailscale-remote-access.md) for the planned split-DNS arrangement.

## Reverse proxy boundaries

Caddy listens on `192.168.0.2` and proxies to the existing application ports. Its `home-only` matcher allows only source addresses in `192.168.0.0/24`. It does not expose services directly to the internet. TrueNAS management remains separately available at `https://192.168.0.174:8443` on the LAN.

AdGuard is configured with Cloudflare DNS-over-HTTPS upstreams. The TrueNAS host uses `1.1.1.1` and `1.0.0.1` directly so it does not depend on the DNS app hosted on the same NAS. Keep work-device DNS and proxy settings intact; if a VPN resolver bypasses AdGuard, use a per-domain split-DNS rule rather than redirecting all DNS or traffic.

## Tailscale status

Tailscale is **not installed or connected yet**. The intended setup is a TrueNAS catalog app used for private remote access, with no exit-node setting and no default route for general internet traffic. The proposed routes are limited to the service and management addresses; see the [setup guide](11-tailscale-remote-access.md) for the route approval, DNS, access-control, and test steps.

## Troubleshooting notes

- AdGuard and Caddy run on the NAS. If the NAS is offline, local DNS rewrites and the reverse proxy are unavailable. Public DNS can still answer ordinary internet names, but it does not provide the local `.2` service route.
- `*.home.arpa` uses Caddy's private CA. A client that has not trusted that CA can show `NET::ERR_CERT_AUTHORITY_INVALID`; use the matching DuckDNS prefix for a publicly trusted certificate or install the Caddy root certificate on that client.
- Direct access to Home Assistant at `http://192.168.0.174:8123` bypasses AdGuard and Caddy. If direct access works while the hostname does not, check DNS resolution, Caddy routing, and TLS as separate steps.
- Keeping a device on `1.1.1.1` for general DNS does not make it resolve AdGuard's private rewrites. Use AdGuard for local service names, or use the planned Tailscale split DNS while connected remotely; do not change that device's global DNS or proxy just to test the NAS.

## Observed verification

On 2026-11-25, all seven DuckDNS service names resolved through AdGuard to `192.168.0.2`. HTTPS requests passed Windows certificate validation. Home Assistant, Photos, and Torrents returned HTTP `200`; Jellyfin, DNS admin, NAS, and Stremio returned HTTP `302` redirects, confirming the requests reached their applications. On 2026-12-12, direct and default Windows queries for the HA names returned `192.168.0.2`; the updater's first DuckDNS API call succeeded with the public IP unchanged, and public DNS returned the same WAN address for the DuckDNS apex and HA prefix. This verifies DNS update behavior and local resolution at those times; it does not verify external service access or a Tailscale connection.
