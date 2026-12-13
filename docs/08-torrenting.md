# 08 — Torrent VPN

## Deployment status — 2026-12-13

`terraform/torrenting.tf` declares a dedicated `torrent-vpn` custom app containing Gluetun and qBittorrent. qBittorrent shares Gluetun's network namespace, so it has no independent network route. Gluetun's firewall stays enabled and acts as the egress kill switch if the tunnel is unavailable. Immich, Home Assistant, Stremio, and other NAS services are not attached to this app's network namespace.

The app, storage, and ACL resources are applied and tracked in Terraform state. The qBittorrent Web UI is published on the TrueNAS LAN address at TCP 8080, and Gluetun allows that port through its default-interface firewall. The TrueNAS address binding and the router's lack of a WAN port-forward are what keep it home-network-only; Gluetun does not provide a source-subnet filter for this published input port. The home subnet is allowed as a limited outbound subnet so LAN clients can reach the Web UI. Do not create a router WAN port-forward for 8080. Gluetun's Docker health check allows 90 seconds for its VPN tunnel to connect before qBittorrent is started.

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

## Verification still in progress

The 2026-12-13 full read-only refresh reported a change to the sensitive Compose configuration and `upgrade_available = true`; the provider hides the Compose diff. Inspect the live app and desired config before applying an update. The pool/device-name drift is documented in [storage design](04-storage-design.md) and must also be resolved before a full apply.

The Gluetun kill-switch, VPN exit address, Web UI behavior, completed-download path, and router port-forward status still need direct verification. Do not run this app alongside a separate qBittorrent instance using the same data or config directories.
