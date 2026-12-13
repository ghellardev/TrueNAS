# AdGuard Home and Caddy

Terraform prepares AdGuard Home and Caddy on a separate TrueNAS LAN address, `192.168.0.2`. TrueNAS management remains at `.174`, with its GUI moved to ports 8081 and 8443. AdGuard handles LAN DNS on `.2:53`; Caddy listens on `.2:80` and `.2:443`. qBittorrent, Immich, and Home Assistant continue to run outside the VPN. The proxy routes to their existing `.174` ports.

Caddy also serves the configured DuckDNS hostname and its service prefixes with a publicly trusted wildcard certificate using a DNS-01 challenge. The DuckDNS API token is supplied from the ignored `.env` through write-only Compose fields. A separate DuckDNS updater app refreshes the public IPv4 A record every five minutes; Caddy's DNS plugin only updates the TXT value used for certificate validation. AdGuard rewrites the DuckDNS hostname and service prefixes to `.2` for clients on the home LAN. The Caddy routes still reject non-LAN clients; DNS-01 certificate issuance and DDNS updates do not require router port forwards.

## Before applying

1. Exclude `192.168.0.174` and `192.168.0.2` from the router's DHCP pool so they cannot be assigned to another device. The workstation's current default gateway is `192.168.0.1`, now declared for TrueNAS.
2. Review the plan, especially the `truenas_network_interface.lan` change. TrueNAS does not accept extra static addresses while that interface is configured for DHCP. The Terraform declaration now disables IPv4 DHCP and assigns both the current management address `.174/24` and service address `.2/24`, while retaining IPv6 auto configuration. Keep the TrueNAS UI reachable at `.174` during the change.
3. Before applying, change the TrueNAS GUI settings in System Settings > General > GUI to HTTP port 8081, HTTPS port 8443, and IPv4 address `.174`. TrueNAS currently binds port 80 on all addresses, which prevents Caddy from using it. Confirm that `https://192.168.0.174:8443` opens the GUI.
4. Update `TF_VAR_truenas_endpoint` in the ignored root `.env` to `wss://192.168.0.174:8443/api/current` so Terraform can reconnect to the GUI.
5. Apply Terraform. The same network configuration resource sets TrueNAS system DNS directly to Cloudflare's public resolvers (`1.1.1.1`, `1.0.0.1`), independent of AdGuard. Do not change the router's DNS setting yet.

## First AdGuard Home setup

Open `http://192.168.0.2:3000` on the home LAN. In the setup wizard, set the web interface to listen on port `80` in the container and the DNS server on port `53`. Create a unique admin username and password directly in the wizard. The compose mapping exposes container port 80 as `.2:3001`, so the admin UI can be reached after setup at `http://192.168.0.2:3001`.

After the wizard, put the AdGuard username and password in the ignored root `.env` file, then run the separate AdGuard Terraform configuration. Terraform connects to the AdGuard API directly at `http://192.168.0.2:3001`; this does not require Caddy or its certificate to be available:

```powershell
.\scripts\terraform.ps1 -ConfigDirectory terraform\adguard init
.\scripts\terraform.ps1 -ConfigDirectory terraform\adguard plan
.\scripts\terraform.ps1 -ConfigDirectory terraform\adguard apply
```

This separate configuration avoids contacting AdGuard during the initial TrueNAS deployment plan. It manages Cloudflare DoH upstreams, the official AdGuard DNS filter, and these local DNS rewrites:

- `photos.home.arpa`
- `ha.home.arpa`
- `torrents.home.arpa`
- `jellyfin.home.arpa`
- `dns.home.arpa`
- `nas.home.arpa` (points to Caddy at `.2` and proxies to the TrueNAS GUI at `.174:8443`)
- The DuckDNS apex and its `ha`, `photos`, `torrents`, `jellyfin`, `dns`, `nas`, and `stremio` service prefixes (all point to Caddy at `.2` on the home LAN).

Open the TrueNAS web interface at `https://nas.home.arpa`. The direct fallback remains `https://192.168.0.174:8443`.

Test lookups from one client before changing the router. Once confirmed, set the router's DHCP DNS server to `192.168.0.2` so LAN clients receive AdGuard automatically. TrueNAS itself continues to use public Cloudflare DNS and does not depend on its own AdGuard app to resolve names.

## Caddy and application access

Terraform embeds the project Caddyfile into Caddy's startup configuration. Caddy uses its own local certificate authority for `*.home.arpa`; those names require that root certificate to be trusted on each client device. It is stored under the Caddy dataset at `data/caddy/pki/authorities/local/root.crt`. The DuckDNS apex and wildcard prefixes use a publicly trusted certificate obtained with DNS-01 validation, so those names do not require installing Caddy's local root certificate.

The routes target the existing services:

| Name | Upstream |
|---|---|
| `photos.home.arpa` | Immich at `.174:2283` |
| `ha.home.arpa` | Home Assistant at `.174:8123` |
| `torrents.home.arpa` | qBittorrent through Gluetun at `.174:8080` |
| `dns.home.arpa` | AdGuard Home web UI at `.2:3001` |
| `nas.home.arpa` | TrueNAS web UI at `.174:8443` |

The same services are available with publicly trusted HTTPS names; on the LAN, AdGuard points these names to Caddy at `.2`:

| Name | Upstream |
|---|---|
| `photos.<duckdns-hostname>` | Immich at `.174:2283` |
| `ha.<duckdns-hostname>` | Home Assistant at `.174:8123` |
| `torrents.<duckdns-hostname>` | qBittorrent through Gluetun at `.174:8080` |
| `jellyfin.<duckdns-hostname>` | Jellyfin at `.174:8096` |
| `dns.<duckdns-hostname>` | AdGuard Home web UI at `.2:3001` |
| `nas.<duckdns-hostname>` | TrueNAS web UI at `.174:8443` |
| `stremio.<duckdns-hostname>` | Stremio-Jellyfin add-on at `.174:7000` |

Replace `<duckdns-hostname>` with the full hostname from `.env`, for example `photos.ghellardshomelab.duckdns.org`. The DuckDNS apex remains a Jellyfin alias, and the add-on's older `:9443` URL remains available. These names use a publicly trusted certificate, while the `home.arpa` names continue to use Caddy's local certificate authority.

The NAS route uses Caddy's locally trusted certificate on the client side. Caddy encrypts its connection to the TrueNAS GUI, but skips verification of TrueNAS's current backend certificate; the backend uses the system's existing certificate.

Home Assistant requires Caddy's proxy address to be trusted before it accepts forwarded requests. The Home Assistant log identified Caddy as `172.16.4.2`. This project runs Home Assistant `2026.11.2`; configure this in Home Assistant under **Settings > System > Network > HTTP server** by enabling **Trust X-Forwarded-For** and adding `172.16.4.2` under **Trusted proxies**. Saving restarts Home Assistant; confirm the new settings when prompted. Since Home Assistant 2026.8, these settings are managed in the UI and the `http:` block in `configuration.yaml` is ignored after migration. Remove that YAML block from `/mnt/apps/home-assistant/configuration.yaml` after confirming the UI settings, then restart Home Assistant. The TrueNAS Terraform provider manages the Home Assistant app and dataset but does not provide a resource for safely editing a field in this existing YAML file. If qBittorrent's WebUI server-domain allow-list is enabled, include both `torrents.home.arpa` and `torrents.<duckdns-hostname>`. Continue to keep TCP 8080 un-forwarded from the internet.

Only the NAS LAN address is bound, and Caddy rejects clients outside `192.168.0.0/24`. Do not create router port forwards for ports 80, 443, 53, 3000, or 3001.

## TrueNAS-specific notes

- `eno1` is the declared physical LAN interface. Terraform assigns static `.174` and `.2` addresses and retains `ipv6_auto = true`; verify the router does not lease either address to another device.
- AdGuard's initial wizard is on `.2:3000`. It is intended for initial configuration; after setup, use its port 3001 mapping or the `dns.home.arpa` proxy route.
- The AdGuard admin account is created in the first-run wizard. The separate `terraform/adguard` configuration manages DNS upstreams, the AdGuard filter, and local DNS rewrites through the AdGuard API. Its provider credentials come from the ignored `.env` file; protect Terraform state and local credentials.
- Caddy's internal CA is appropriate for private `home.arpa` names but must be trusted on each client. The DuckDNS prefixes use a public certificate instead.
