# TV Shield

Block ads, trackers, and optional adult domains on a rooted LG webOS TV, powered by [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome). Unofficial; not affiliated with or endorsed by AdGuard.

![TV Shield screen](screenshots/main.png)

## Features

- Turn protection on and off with the remote
- **Instant 5-minute Pause / Resume** via AdGuard Home's local API (keeps the DNS mount intact)
- **Family filter toggle** — switches upstream DNS between **Quad9** (malware + ads) and **AdGuard Family Protection** (ads + trackers + adult domains)
- **OK to allowlist & Allowlisted Domains pop-up** — scroll through **Most blocked** with Up/Down and press **OK** to allowlist a domain (`@@||domain^`) if a stream CDN gets blocked; open **Allowlisted Domains** (right after **Updates**) to view and delete allowlisted domains in a pop-up
- Start on boot
- DNS queries, blocked count, blocked share, and most blocked domains (last 24 hours)
- Optional update check for AdGuard Home with a TV toast notice
- Shows the **TV Shield** app version and running **AdGuard Home** engine version right beside the title
- Protects this TV only

## Requirements

- Rooted LG webOS TV with Homebrew Channel

## Tested on

| TV | Model | webOS | Notes |
|----|--------|--------|--------|
| LG B4 | OLED65B49LA | webOS 26 (11.2.0), FW 43.22.72 | Author |
| LG SM8600 | 49SM8600PLA | webOS 4.10.0, FW 05.50.00 | Author |

## Install

Download `org.tvshield.webos_0.3.9_all.ipk` from [Releases](https://github.com/Valnjes/LG-WebOS-TV-Shield-AdGuardHome/releases), install it via Homebrew Channel or `ares-install`, then open **TV Shield** and turn protection on.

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

## Changelog

### 0.3.9
- Shows the TV Shield app version and running AdGuard Home engine version right beside the **TV Shield** title.

### 0.3.8
- Switched button focus highlighting to a crisp white border (`border-color: #fff`) matching NetBird for webOS, and replaced the remaining blue accents with shield green.

### 0.3.7
- Matched all enabled toggle buttons (**Protection**, **Family**, **Boot**, **Updates**), the **Protected** badge, and card accents to the shield icon green palette.

### 0.3.6
- Added **Tested on** compatibility table (LG B4 / webOS 26 and LG SM8600 / webOS 4.10.0) and refreshed the app screenshot.

### 0.3.5
- **webOS 4.x installation fix (`-5: Failed to extract package`):** Repacked `.ipk` with valid non-epoch timestamps and standard gzip headers for older webOS `pkgVerifier`/`tar` (e.g. webOS 4.10.0 / SM8600).
- **webOS 4.x layout fix:** Replaced CSS flexbox `gap` with sibling margins for older Chromium compatibility.

### 0.3.4
- Fixed an overlay visibility issue on initial launch that could block remote input until the app was exited.

### 0.3.3
- Minor UI and remote-navigation polish.

### 0.3.2
- **Allowlisted Domains button & pop-up:** Added an **Allowlisted Domains (N)** button right after **Updates** that opens a scrollable modal—press **OK** on any domain to delete it and block it again (**Back** closes the modal). Removed the inline chip bar so the main screen stays clean.
- **Fixed 4K/1080p toolbar wrapping:** Locked all 6 buttons onto a single row with compact labels so `Allowlisted Domains (N)` never wraps underneath.
- **Fixed Up/Down scrolling in Most blocked:** Added explicit scroll positioning, capture-phase arrow handling, and skipped rebuilding unchanged lists during 10-second polls.

### 0.3.1
- **Fixed reopening from background:** Set `"handlesRelaunch": false` in `appinfo.json` and added a `webOSRelaunch` handler calling `activate()` and refreshing stats so reopening TV Shield from the launcher brings it straight back to the foreground without closing it first.

### 0.3.0
- **Family filter toggle:** Switch encrypted upstream DNS between **Quad9** (`dns10.quad9.net`) and **AdGuard Family Protection** (`family.adguard-dns.com`) to block adult domains alongside ads and trackers.
- **Instant 5-minute Pause / Resume:** Uses AdGuard Home's `/control/protection` API without stopping the daemon or unmounting `resolv.conf`.
- **OK to allowlist:** Scroll **Most blocked** with Up/Down and press **OK** to whitelist a domain (`@@||domain^`) persistently; remove domains from the **Allowlisted domains** strip.
- **Real DNS fallback & cleaner shutdown:** Saves existing nameservers before bind-mounting, adds lazy `umount -l`, guards `agh.log` checks, adds a 4 MB DNS cache, and adds `ctl.sh uninstall`.
- **UI & repo cleanup:** Locks all buttons while busy, pauses background polling when hidden, removes leftover Tailscale files and `_.git/`, and fixes repository URLs.

### 0.2.0
- Added optional AdGuard Home update check with TV toast notification.
- Expanded **Most blocked** list to show all entries with Up/Down scrolling.
- Bundled AdGuard Home `v1.0.3` (GPL-3.0).

### 0.1.0
- Initial release with Protection on/off toggle, Start on boot, DNS statistics, and encrypted Quad9 upstream DNS.

See [CHANGELOG.md](CHANGELOG.md) for the full release history.

## License

GPL-3.0 — see [LICENSE](LICENSE). The release `.ipk` includes unmodified AdGuard Home binaries (GPL-3.0); source: https://github.com/AdguardTeam/AdGuardHome.

## Credits

Built with help from Gemini (Google).
