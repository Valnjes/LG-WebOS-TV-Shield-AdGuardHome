# TV Shield

Block ads, trackers, and optional adult domains on a rooted LG webOS TV, powered by [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome). Unofficial; not affiliated with or endorsed by AdGuard.

![TV Shield screen](screenshots/main.png)

## Features

- Turn protection on and off with the remote
- **Instant 5-minute Pause / Resume** via AdGuard Home's local API (keeps the DNS mount intact)
- **Family filter toggle** — switches upstream DNS between **Quad9** (malware + ads) and **AdGuard Family Protection** (ads + trackers + adult domains)
- **OK to allowlist** — scroll through **Most blocked** with Up/Down and press **OK** to allowlist a domain (`@@||domain^`) if a stream CDN gets blocked; remove allowlisted domains from the top chip bar
- Start on boot
- DNS queries, blocked count, blocked share, and most blocked domains (last 24 hours)
- Optional update check for AdGuard Home with a TV toast notice
- Protects this TV only

## Requirements

- Rooted LG webOS TV with Homebrew Channel

## Install

Download `org.tvshield.webos_0.3.0_all.ipk` from [Releases](https://github.com/Valnjes/TV-Shield-WebOS-AdGuardHome/releases), install it via Homebrew Channel or `ares-install`, then open **TV Shield** and turn protection on.

## How it works

AdGuard Home listens on `127.0.0.2` (HTTP API on `127.0.0.1:3053`) with a 4 MB in-memory DNS cache and `file_enabled: false` to protect TV flash storage. Before bind-mounting `/var/lib/misc/resolv.conf`, TV Shield saves the TV's existing nameservers as a real fallback. Lookups go encrypted over DoH to [Quad9](https://quad9.net) (or [AdGuard Family Protection](https://adguard-dns.io) when **Family** is toggled on).

## Limitations

- DNS blocking does not remove every ad. Ads served from the same domain as video content (like most YouTube video ads) still appear.
- AdGuard Home's full web UI is not exposed directly.
- Tested on rooted webOS TVs with Homebrew Channel; use carefully.

## Uninstall

Turn **Protection** and **Start on boot** off first, or run:

```sh
sh /media/developer/apps/usr/palm/applications/org.tvshield.webos/bin/ctl.sh uninstall
```

Then remove the app from Homebrew Channel. Configuration and allowlist data stay in `/media/developer/tvshield` (delete manually if you want a clean slate).

## Build

Needs `curl`, `tar`, and `ares-package` (from `@webos-tools/cli`):

```sh
sh build.sh
```

To build against a different AdGuard Home release tag:

```sh
sh build.sh v1.0.3
```

## License

GPL-3.0 — see [LICENSE](LICENSE). The release `.ipk` includes unmodified AdGuard Home binaries (GPL-3.0); source: https://github.com/AdguardTeam/AdGuardHome.
