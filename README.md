# TV Shield

Block ads, trackers, and optional adult domains on a rooted LG webOS TV, powered by [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome).

Unofficial; not affiliated with or endorsed by AdGuard.

![TV Shield screen](screenshots/main.png)

## Features

- Turn protection on and off with the remote
- **Streaming mode** — temporary 30-minute relaxed filtering (CDN allowlist + protection pause); turning it **off** always removes those CDN domains and fully resumes protection
- **DNS upstream** (one control) — cycles **Quad9** (blue) · **Cloudflare** (orange `#fd4601`) · **AdGuard** (yellow `#ffe135`) · **AdGuard Family** (green)
- **OK to allowlist** — open **Most blocked**, scroll with Up/Down; **OK** confirms, then adds `@@||domain^`
- **Allowlisted Domains** pop-up — view and delete allowlisted domains (**Back** closes dialogs, not the app)
- **Recent DNS queries** — collapsible list (`ok`, `ok · no upstream record`, `blocked · filter`), with a time when AdGuard Home sends one
- **Health check** — daemon, DNS mount, and API status shown as a **3-second** status toast
- **Streaming** button stays `Streaming: ON` / `Streaming: off` (no resize); live MM:SS countdown is on the status badge only
- **BACK** closes dialogs. It exits the app only from the main screen. Expanded section headers stay highlighted.
- Start on boot
- DNS queries, blocked count, blocked share (last 24 hours)
- **Auto-update** — checks the latest stable AdGuard Home GitHub release immediately and every six hours; downloads the matching architecture, verifies the version, restarts the service, and rolls back if restart fails
- App version and running AdGuard Home version beside the title
- Flash-friendly setup: in-memory DNS cache, query log not written to disk
- Protects this TV only

## Requirements

- Rooted LG webOS TV with Homebrew Channel

## Tested on

| TV | Model | webOS | Notes |
|----|--------|--------|--------|
| LG B4 | OLED65B49LA | webOS 26 (11.2.0), FW 43.22.72 | Author |
| LG SM8600 | 49SM8600PLA | webOS 4.10.0, FW 05.50.00 | Author |

## Install

Download `org.tvshield.webos_0.6.2_all.ipk` from [Releases](https://github.com/Valnjes/LG-WebOS-TV-Shield-AdGuardHome/releases/tag/0.6.2), install it via Homebrew Channel or `ares-install`, then open **TV Shield** and turn protection on.

Direct IPK: https://github.com/Valnjes/LG-WebOS-TV-Shield-AdGuardHome/releases/download/0.6.2/org.tvshield.webos_0.6.2_all.ipk

## How it works

AdGuard Home listens on `127.0.0.2` (HTTP API on `127.0.0.1:3053`) with a 4 MB in-memory DNS cache and query logs kept in RAM (`file_enabled: false`) to protect TV flash storage. Before bind-mounting `/var/lib/misc/resolv.conf`, TV Shield saves the TV's existing nameservers as a real fallback. Lookups go encrypted over DoH. The **DNS** button picks one upstream:

| Profile | DoH | Typical blocking |
|---------|-----|------------------|
| Quad9 | `https://dns10.quad9.net/dns-query` | Malware / some ads |
| Cloudflare | `https://cloudflare-dns.com/dns-query` | Privacy DoH |
| AdGuard | `https://dns.adguard-dns.com/dns-query` | Ads + trackers |
| AdGuard Family | `https://family.adguard-dns.com/dns-query` | Ads + trackers + adult |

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

Needs `ares-package` (from `@webos-tools/cli`), `curl`, and `tar`:

```sh
sh build.sh
```

The source archive does **not** contain the AdGuard Home executables. The build downloads the latest official ARM64 and ARMv7 release archives into a temporary staging directory and bundles both executables in the IPK. Nothing is left in `app/bin` after the build.

When **Updates** is enabled, TV Shield checks immediately and every six hours. If a newer stable release is available, it downloads the matching TV architecture, verifies the extracted executable version, installs it outside the app bundle, and restarts AdGuard Home. If the updated binary fails to restart, the previous executable is restored. Your configuration and data remain in `/media/developer/tvshield`.

## Changelog

### 0.6.2
- **Health button focus fix:** Keeps focus on the **Health** button after running a health check.
- **New dropdown arrow design:** Crisp vector chevron inside a rounded badge that rotates smoothly right → down when expanded.

### 0.6.1
- **Dropdown color & updater reliability:** Open section headers now match the app green (`#3e7d4e`) with crisp white focus borders (no glow) and show **OK to close**; `ctl.sh` guards binary swaps against `watch`, downloads the exact verified `v$TARGET` tag, and lets **Auto-update** re-check immediately when toggled off and back on.
- **webOS 4.x install fix:** Rebuilt `.ipk` with `2025-01-01` timestamps, GNU tar, `gzip -n -6`, `ar rcU`, `webOS-Package-Format-Version: 2`, and `usr/palm/packages/org.tvshield.webos/packageinfo.json`.
- **Startup focus-jump fix:** Async startup and background status polls no longer snap focus back to an earlier toolbar button (e.g. **Auto-update** → **Boot**).
- **Relaunch & BACK exit fix:** Fixed misplaced Back-exit handler in `webOSRelaunch` so relaunch no longer errors and **BACK** exits cleanly from the main screen.
- **Faster polls & updater fix:** Cached AdGuard Home binary comparison in `ctl.sh` (avoids spawning two ~34 MB binaries on every poll) and accepted update tarballs with or without a leading `./`.
- **UI & cleanup:** Fixed stray `</div>`, scoped `.domain-btn:focus .domain-meta`, added `.modal-title`, locked all toolbar buttons while busy, fixed **Auto-update** off toast text, tightened 7-button toolbar spacing, and removed unused `package-lock.json`.

### 0.6.0
- Removed bundled AdGuard Home executables from the source archive; build downloads ARM64 and ARMv7 binaries into temporary IPK staging.
- **Updates** now enables automatic updates from the latest stable AdGuard Home GitHub release, with architecture selection, executable version verification, persistent binary storage, restart, and rollback on failure.


### 0.5.9
- Maintenance release: synchronized application, package, and manifest version metadata.
- Includes the source-audit fixes documented in `AUDIT_NOTES.md`: safer Streaming allowlist tracking, more accurate protection status, custom upstream validation, exact DNS mount detection, safer query rendering, and clearer health reporting.

### 0.5.6
- Recent DNS labels: **ok · no upstream record** (was "not found"), **blocked · filter**, plain **ok**
- Show `HH:MM:SS` on a query row when AdGuard Home includes a timestamp

### 0.5.5
- Section headers stay focused and highlighted after **OK** expands them

### 0.5.4
- Hide health-check noise (`example.com`) from Recent DNS; do not label `NotFiltered*` as blocked
- Startup readiness uses the AdGuard Home API instead of `nslookup example.com`

### 0.5.3
- Recent DNS rows are focusable; Up/Down walks them when the section is open

### 0.5.2
- Section chevrons use ASCII `>` / `v` (webOS fonts do not draw the old Unicode arrows)

### 0.5.1
- Most blocked & Recent queries are collapsible sections; Up/Down moves between them; OK expands/collapses

### 0.5.0
- Status/health messages show for 3 seconds then clear (no permanent expanding detail line)

### 0.4.9
- Streaming button stays **Streaming: ON** (countdown only on the status badge) so focus does not jump

### 0.4.8
- Performance: stop hung service bridges, prevent overlapping status polls, throttle query log, run streaming countdown only when active

### 0.4.7
- Modal focus/remote fix: allowlist confirm and Allowlisted Domains navigate with the remote; BACK closes dialogs, only exits app on the main screen

### 0.4.6
- DNS colors: Cloudflare = NetBird orange `#fd4601`, AdGuard = `#ffe135`
- Streaming shows a live MM:SS countdown on the badge and button

### 0.4.5
- DNS button colors by profile: Quad9 blue, Cloudflare orange, AdGuard yellow, AdGuard Family green

### 0.4.4
- Streaming ON uses orange (NetBird-style) highlight

### 0.4.3
- Removed the **Pause** button; **Streaming** is the only temporary relax mode
- Ending streaming (or any resume) always strips the streaming CDN allowlist

### 0.4.2
- Single **DNS** control with four profiles: Quad9, Cloudflare, AdGuard, AdGuard Family (removed separate Family button)

### 0.4.1
- Fixed **Pause** (broken JSON body sent to AdGuard Home protection API)
- **Streaming mode off** now removes only the CDN domains it added, then resumes protection

### 0.4.0
- Richer most-blocked list (top 10) with confirmation before allowlisting
- Pause durations (5m / 15m / 60m / until resume) with live countdown
- Streaming mode; DNS upstream picker (Quad9 · Cloudflare · Family)
- Recent query log, health check, boot/status detail, flash-safety note
- BACK closes confirmation dialog; toolbar includes new controls
- Safer AdGuard Home start if a previous process was half-dead
- `app/js/app.js` stubbed (UI lives in `index.html`)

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
- **Allowlisted Domains button & pop-up:** Added an **Allowlisted Domains (N)** button right after **Updates** that opens a scrollable modal. Press **OK** on any domain to delete it and block it again (**Back** closes the modal). Removed the inline chip bar so the main screen stays clean.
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

- **Valnjes** — author
- **Grok (xAI)** — contributor (DNS profiles, streaming mode, remote navigation, query log, stability, and release docs through 0.5.9)
- **Gemini (Google)** — contributor (webOS 4.x packaging, focus-jump/relaunch/updater fixes, and UI polish)


## Packaging

The IPK uses standard webOS paths and includes `usr/palm/packages/org.tvshield.webos/packageinfo.json` (package format 2), generated automatically by `build.sh` in a temporary staging folder from `app/appinfo.json` (no `pkg/` folder is needed in the source tree). Release IPKs are normalized with `2025-01-01` timestamps, GNU tar format, `gzip -n -6`, and `ar rcU` for webOS 4.x compatibility. The source ZIP contains no AdGuard Home executable binaries, no `pkg/` folder, and no `package-lock.json`; `build.sh` downloads the binaries into a temporary staging copy when building the IPK.
