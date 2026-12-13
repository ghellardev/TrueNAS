# 11 — Tailscale remote access

## Status and goal

**Prepared, not installed.** No Tailscale app, device key, subnet route, tailnet DNS rule, or access-control rule has been created yet. This guide records the proposed setup for remotely reaching the home services without opening router ports or sending general laptop traffic through the NAS.

The first setup should use a personal phone or laptop. Do not install or enable Tailscale on a managed work device unless your employer allows it. Do not configure an exit node or a global tailnet DNS override; the work laptop and other devices should keep their existing internet route and public DNS behavior.

## Planned traffic path

```text
Personal Tailscale device
        |
        | encrypted tailnet connection
        v
TrueNAS Tailscale app / subnet router
        |
        +--> 192.168.0.2:443  Caddy and all prefixed service URLs
        +--> 192.168.0.2:53   AdGuard DNS
        +--> 192.168.0.174:8443  TrueNAS GUI fallback
```

The DuckDNS service names already have a publicly trusted certificate, but their Caddy routes only allow the home LAN. Tailscale is intended to provide the private path from an authorized remote device. There are no router port forwards. The public DNS answer alone does not make the services reachable from the internet.

## Before installing

1. Confirm the live TrueNAS edition and version, then confirm the Tailscale app is present in its Apps catalog. TrueNAS documents catalog installation for SCALE 24.10 and later; the exact live release has not yet been recorded.
2. Confirm access to the intended personal Tailscale account and its admin console. Do not put an auth key in `.env`, Terraform, Git, a terminal command, or this document.
3. Decide whether the personal devices that need access are already in this tailnet. For a managed work laptop, get employer approval before installing a client.
4. Keep a local path to the NAS available while setting this up. Do not change TrueNAS's default route, host DNS servers, Caddy's `home-only` rule, or router port forwards as part of the initial install.

## Install the TrueNAS app

The current TrueNAS and Tailscale integration guides use the Apps catalog and an authentication key. In TrueNAS, open **Apps**, find **Tailscale**, and install it. Use the app's **Userspace** mode and set a clear device name such as `truenas-home`. The official integration guide uses this mode for the initial connection. Do not enable **Exit node** or **Host Network** for this service-access setup.

In the Tailscale admin console, create a one-time auth key for the NAS. Keep it non-reusable and non-ephemeral so the persistent NAS app can join once and remain a stable device. If device approval is enabled, pre-approve this NAS key or approve the device after install. Enter the key only in the Tailscale app form. After the app appears online in the **Machines** list, revoke any still-valid unused key. Revoke/deauthorize a lost NAS device from **Machines**; revoking the one-time auth key alone does not remove a node already enrolled.

Keep node-key expiry enabled at first. If the NAS is later designated as an unattended subnet router, decide in the admin console whether disabling key expiry is an acceptable availability tradeoff; record who owns periodic reauthentication if it remains enabled.

## Limit the routes and permissions

The first route proposal is only to the two NAS addresses:

- `192.168.0.2/32` for Caddy and AdGuard.
- `192.168.0.174/32` for the TrueNAS GUI fallback.

Add these in the Tailscale app's **Route** field if the installed chart accepts host routes. Then approve only these routes in the Tailscale admin console. Do not advertise the whole `192.168.0.0/24` unless the host routes are not supported and you have first restricted access with tailnet grants/ACLs. Do not advertise `0.0.0.0/0` or `::/0`.

Create or review tailnet grants before connecting remote clients. Limit access to the intended users/devices and service ports. A starting service set is Caddy HTTPS `192.168.0.2:443`, AdGuard DNS `192.168.0.2:53` (TCP and UDP), and the TrueNAS UI `192.168.0.174:8443`. Add other ports only if a documented use case requires them. Tailscale route approval makes a path available; the tailnet access policy separately decides who may use it.

The existing Caddy allow rule trusts only source addresses in `192.168.0.0/24`. A subnet router normally source-NATs forwarded traffic, but verify how the installed TrueNAS app presents the client source to Caddy. If Caddy returns `403`, inspect the actual source address and the Tailscale route behavior first. Do not remove the LAN restriction. If remote tailnet source addresses must be allowed, make a separate narrow Caddy change only after the tailnet access policy is in place and tested.

## Preserve workstation DNS behavior

On the Tailscale admin console's **DNS** page, add `192.168.0.2` as a **restricted (split DNS) nameserver** for these suffixes:

- `home.arpa`
- `ghellardshomelab.duckdns.org`

Do not add AdGuard as a global nameserver and leave **Override DNS servers** disabled. Split DNS sends only matching home-name queries to AdGuard; unrelated DNS queries continue using each device's existing resolver. This is important for the work laptop that must continue using its existing DNS/proxy configuration.

The `192.168.0.2/32` route is required for remote clients to reach AdGuard. If tailnet clients do not use the configured DNS settings, first confirm their Tailscale client accepts tailnet DNS settings and that its policy permits DNS to `192.168.0.2:53`.

## Verification checklist

Test with Tailscale enabled on a personal client while it is off the home Wi-Fi (for example, on cellular):

- [ ] The `truenas-home` machine is online in the Tailscale admin console.
- [ ] Only the approved `.2/32` and `.174/32` routes appear on the client.
- [ ] A query for `ha.ghellardshomelab.duckdns.org` uses AdGuard and returns `192.168.0.2`.
- [ ] `https://ha.ghellardshomelab.duckdns.org` opens with a valid certificate.
- [ ] The other documented DuckDNS prefixes open the expected service.
- [ ] `https://192.168.0.174:8443` is reachable only to the authorized tailnet devices and home LAN.
- [ ] The client's normal internet route and unrelated DNS lookups remain unchanged.
- [ ] No router WAN port forwards were added.

If a service is inaccessible, check in order: app online state, route approval, client route acceptance, tailnet grant, DNS split rule, reachability to `.2`, and the Caddy `home-only` response. Test both DNS and HTTPS separately; a public certificate can validate even when the requested LAN route or DNS path is wrong.

## Rollback

Disable the Tailscale client on the remote device, then disable the advertised routes in the admin console. If removing the NAS app, first remove/disable its advertised routes and confirm local LAN access to AdGuard, Caddy, and the TrueNAS GUI still works. Tailscale setup must not be the only remaining recovery path to the NAS.

## Official references

- [Tailscale: Access TrueNAS SCALE from anywhere](https://tailscale.com/docs/integrations/truenas)
- [TrueNAS: Accessing TrueNAS remotely](https://www.truenas.com/docs/solutions/remoteaccess/)
- [Tailscale: Subnet routers](https://tailscale.com/docs/features/subnet-routers)
- [Tailscale: DNS and split DNS](https://tailscale.com/docs/reference/dns-in-tailscale)
- [Tailscale: Auth keys](https://tailscale.com/docs/features/access-control/auth-keys)
