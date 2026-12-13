# 08 — Torrent VPN

## Declared deployment

`terraform/torrenting.tf` declares a dedicated `torrent-vpn` custom app containing Gluetun and qBittorrent. qBittorrent shares Gluetun's network namespace, so it has no independent network route. Gluetun's firewall stays enabled and acts as the egress kill switch if the tunnel is unavailable. Immich, Home Assistant, Stremio, and other NAS services are not attached to this app's network namespace.

The qBittorrent Web UI is published on the TrueNAS LAN address at TCP 8080, and Gluetun allows that port through its default-interface firewall. The TrueNAS address binding and the router's lack of a WAN port-forward are what keep it home-network-only; Gluetun does not provide a source-subnet filter for this published input port. The home subnet is allowed as a limited outbound subnet so LAN clients can reach the Web UI. Do not create a router WAN port-forward for 8080. Verify the LAN address and subnet variables in `.env` before applying. Gluetun's Docker health check allows 90 seconds for its VPN tunnel to connect before qBittorrent is started.

## NordVPN credentials

This configuration uses NordVPN WireGuard through Gluetun. From the downloaded WireGuard configuration, copy only its `PrivateKey` value into the ignored local `.env` file as `TF_VAR_nordvpn_wireguard_private_key`. Do not use your Nord Account email/password, the NordVPN API access token, or OpenVPN service credentials for this setting. Gluetun's NordVPN WireGuard provider uses the private key and selects the NordVPN server itself.

~~~text
TF_VAR_nordvpn_wireguard_private_key=...
TF_VAR_qbittorrent_webui_password=...
~~~

The private key is passed through the provider's write-only Compose field and must not be committed or pasted into chat. `.env.example` contains blank placeholders. The qBittorrent init service writes a PBKDF2 password hash to the persistent qBittorrent configuration, avoiding a first-use password printed in its logs.

## Storage and qBittorrent behavior

- `bulk/torrents` is a new, separate dataset; it leaves `bulk/immich-library` untouched.
- Terraform assigns the new download dataset to UID/GID 568 (the qBittorrent container user) and manages its NFSv4 ACL, including inheritance for new files and directories.
- Downloads are stored at `/mnt/bulk/torrents` on the host and `/downloads` in qBittorrent.
- `apps/qbittorrent-config` stores persistent client settings.
- A one-time init service seeds the qBittorrent configuration with a global share ratio limit of `0` and the action `Stop`, so a torrent pauses as soon as it completes instead of seeding. It only writes the initial file when one is absent.

## Deployment notes

Before applying future changes, confirm the home LAN subnet matches the live router/network settings and that TCP 8080 is not exposed by a router rule. The torrent datasets, ACL, and custom app have been applied to the NAS; review future Terraform plans for unrelated changes. TrueNAS custom apps must support Compose `network_mode: service:gluetun`, `NET_ADMIN`, `/dev/net/tun`, and `service_healthy` dependency ordering. If the installed SCALE release or app service rejects those features, deploy through the TrueNAS Custom App editor with the same Compose definition instead.

After applying, verify the qBittorrent Web UI from a device on the home LAN, confirm the completed download path, confirm Gluetun's VPN health and exit address, and test that qBittorrent loses all internet connectivity when Gluetun is stopped. Do not run this app alongside a separate qBittorrent instance using the same data or config directories.
