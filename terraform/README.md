# Terraform Configuration

This directory contains the TrueNAS provider configuration, inventory data sources, outputs, and managed resource declarations. The repository currently mixes read-only inventory with resources that can modify the host; review resource blocks and data blocks separately.

## Workflow

~~~powershell
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
# Edit .env with your local TrueNAS and application credentials.
.\scripts\terraform.ps1 init
.\scripts\terraform.ps1 fmt -recursive
.\scripts\terraform.ps1 validate
.\scripts\terraform.ps1 plan
~~~

Run these commands from the repository root. The launcher loads TF_VAR_* entries from the ignored root .env file and runs Terraform from the terraform directory. The GitHub Actions workflow checks formatting, initializes without a backend, and validates; it does not connect to TrueNAS.

SMB file access uses the dedicated `nasfiles` TrueNAS account. Set `TF_VAR_smb_user_password` in the ignored `.env` before planning or applying. The `files` share is writable by this account; the `downloads` share is read-only and points at the qBittorrent dataset. Windows workstation mappings and access paths are documented in [SMB file access](../docs/12-smb-file-access.md).

For the torrent app, set `TF_VAR_nordvpn_wireguard_private_key` in `.env` to the `PrivateKey` from a NordVPN manual WireGuard configuration. Do not use the Nord account password, API token, or OpenVPN service credentials. Also set a strong local qBittorrent Web UI password as `TF_VAR_qbittorrent_webui_password`. Keep `.env` local and ignored by Git. Terraform passes both values through the TrueNAS provider's write-only Compose field.

The qBittorrent Web UI is published only on `TF_VAR_truenas_lan_ip` (the currently observed NAS address is `192.168.0.174`). Confirm `TF_VAR_home_lan_subnet` matches the actual home subnet before applying. Do not add a WAN port-forward for TCP 8080.

AdGuard Home deployment is staged in a separate Terraform state so the main TrueNAS plan does not contact AdGuard before its first-run setup. First apply the main configuration, complete the AdGuard wizard at `http://192.168.0.2:3000`, and create its admin login. Trust Caddy's root certificate on the workstation, put the login in `.env` as `TF_VAR_adguard_admin_username` and `TF_VAR_adguard_admin_password`, then run `.\scripts\terraform.ps1 -ConfigDirectory terraform\adguard init`, `plan`, and `apply`. This configuration manages Cloudflare DoH upstreams, the AdGuard DNS filter, and local service rewrites. Keep `.env` and both Terraform states private.

## Before managing the host

Tailscale is not part of this Terraform state. It is planned as a TrueNAS Apps catalog deployment; use the [Tailscale remote-access guide](../docs/11-tailscale-remote-access.md) for its auth-key handling, limited routes, split DNS, and validation steps. Do not add the Tailscale auth key to Terraform variables or `.env`.

1. Verify the endpoint, API permissions, TLS settings, provider version, and credential source.
2. Capture the live host inventory and compare pools, datasets, services, network settings, Docker configuration, and applications with these declarations.
3. Confirm which resources already exist and import them into the intended Terraform state before managing them.
4. Inspect the full plan. Do not apply a plan that proposes recreating existing storage or changing unverified host settings.
5. Protect state and state backups as sensitive data.

Pool and dataset declarations use prevent-destroy lifecycle rules, but those rules do not make an unreviewed plan safe and do not replace verified imports and backups.

## Versions and provider

The root module requires Terraform CLI 1.11.0 or newer. The required provider is truenas/truenas with a ~> 1.9 version constraint; the lock file records the selected provider package. See the [provider documentation](https://registry.terraform.io/providers/truenas/truenas/latest/docs).

## Configuration notes

- Endpoint and API key are input variables marked sensitive. Supply them outside version control.
- TLS certificate verification is currently configured through a variable whose default disables verification. Review and set it deliberately.
- Terraform manages TrueNAS networking in the main state; the AdGuard API configuration is isolated in `terraform/adguard` and has its own state.
- `duckdns.tf` runs the DuckDNS updater on the NAS to refresh the public IPv4 A record every five minutes. It shares the sensitive DuckDNS token through the provider's write-only Compose field; this is separate from Caddy's TXT-based certificate validation.
- The UPS monitor password variable has a committed non-empty default. Replace this with a securely supplied value before use.
- The Immich database password is required and marked sensitive; handle Terraform state as if it may contain secrets.

Caddy needs host ports 80 and 443, but the TrueNAS web UI currently binds port 80 on all addresses. Before applying, set the TrueNAS GUI IPv4 address to 192.168.0.174, HTTP port to 8081, and HTTPS port to 8443 in System Settings > General > GUI. Then update TF_VAR_truenas_endpoint in the ignored .env to wss://192.168.0.174:8443/api/current. Terraform declares these settings in system.tf.
