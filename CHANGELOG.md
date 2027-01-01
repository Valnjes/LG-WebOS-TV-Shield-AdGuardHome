# Changelog

## 0.5.6

### Fixed
- Labels

## 0.5.5

### Fixes
- After you press OK to expand a section:
Focus stays on that header (white focus ring)
Open sections also get a slightly stronger green-tinted background so the active one is easy to see

## 0.5.4

### Changes

- Hide example.com / localhost from Recent DNS
Only mark true filter hits as blocked (NotFiltered* → ok / “not found”)
If nothing real is left → “No recent DNS queries yet.”
Startup check uses the API instead of nslookup, so it won’t keep polluting the log

## 0.5.3

### Fixed
- Recent DNS queries rows are real focusable buttons now. With that section open:
Down on the header → first query row
Up/Down moves through the list
Up from the first row → back to the header

## 0.5.2

### Changed
- The TV font couldn’t draw ▸ / ▾ (that’s why you saw □). They’re now plain ASCII:
Collapsed: >
Expanded: v

## 0.5.1

### Changed
- **Most blocked** and **Recent DNS queries** are collapsed by default. Focus section headers with Up/Down; press **OK** to expand/collapse. You can always reach Recent queries from the toolbar.

## 0.5.0

### Fixed
- Health / status text is a 3-second toast on the main status line, then returns to the default message. The detail line no longer grows and stays filled after polls.

## 0.4.9

### Fixed
- Streaming button label is fixed (`Streaming: ON` / `Streaming: off`); live countdown remains only on the status badge so the toolbar does not resize and steal focus.

## 0.4.8

### Fixed
- **Stability / memory pressure:** PalmServiceBridge calls time out after 20s and are cancelled so hung execs cannot pile up.
- Status `load()` ignores overlapping polls; background poll interval 15s.
- Query log refresh at most once per 60s (was every status poll).
- Streaming countdown timer only runs while streaming is active; stopped when the app is hidden.

## 0.4.7

### Fixed
- Allowlist **confirm** dialog: remote Left/Right between Allow and Cancel; focus stays in the dialog; BACK closes it.
- **Allowlisted Domains** modal: focus stays in the list; BACK closes the modal instead of leaving the app.
- BACK only exits the app from the **main** screen (`disableBackHistoryAPI: true`).

## 0.4.6

### Changed
- Cloudflare DNS button uses NetBird orange (`#fd4601` / `#4a1c08`).
- AdGuard DNS button uses yellow `#ffe135`.
- Streaming mode shows a live countdown (MM:SS) on the status badge and Streaming button.

## 0.4.5

### Changed
- **DNS** button color matches the active profile: Quad9 (blue), Cloudflare (orange), AdGuard (yellow), AdGuard Family (green).

## 0.4.4

### Changed
- **Streaming: ON** uses orange button styling (same amber as the paused/NetBird accent).

## 0.4.3

### Changed
- Removed the **Pause** toolbar button. **Streaming** is the single temporary mode (30m pause + CDN allowlist).
- Any resume path (Streaming off or `resume`) clears the streaming CDN allowlist so domains do not stay allowed by accident.

## 0.4.2

### Changed
- Replaced separate **Family** + **DNS** controls with one **DNS** button that cycles four upstream profiles:
  - **Quad9** — malware / ads
  - **Cloudflare** — privacy DoH
  - **AdGuard** — AdGuard DNS (ads + trackers)
  - **AdGuard Family** — ads + trackers + adult domains

## 0.4.1

### Fixed
- **Pause:** corrected the JSON body sent to AdGuard Home `/control/protection` (shell quoting broke the API call in 0.4.0).
- **Streaming mode off:** track CDN domains added while streaming was on and remove only those from the allowlist; resume protection afterward.

## 0.4.0

### Added
- Pause durations: 5m / 15m / 60m / until resume, with live countdown on the status badge.
- Streaming mode (30m pause + common CDN allowlist); domains are tracked for clean removal.
- DNS upstream toolbar cycle: Quad9 · Cloudflare · Family.
- Recent DNS query log panel; Health check button; allowlist confirmation dialog.
- Boot start log and on-screen status detail; flash-safety note (RAM cache, no disk query log).
- Most-blocked list limited to top 10 with truncated long domain names.

### Changed
- `app/js/app.js` replaced with a stub; UI remains in `app/index.html`.
- Safer AdGuard Home start when a previous process was half-dead.

## 0.3.9


### Added
- Displayed the **TV Shield** app version and running **AdGuard Home** engine version right beside the title in the header (`v0.3.9 · AdGuard Home v...`).

## 0.3.8

### Changed
- Switched button focus highlighting to a crisp white border (`border-color: #fff`), matching NetBird for webOS and removing the blue focus glow/fill.
- Updated modal accent border and busy status text to shield green so the palette stays consistent.

## 0.3.7

### Changed
- Matched all enabled toggle buttons (**Protection**, **Family**, **Boot**, **Updates**), the **Protected** badge, and card top borders to the shield icon's green palette (`#3e7d4e` fill, `#61b472` border, `#87ce91` focused highlight).

## 0.3.6

### Changed
- Added **Tested on** compatibility table (LG B4 / webOS 26 and LG SM8600 / webOS 4.10.0) to `README.md`.
- Updated main app screenshot in `README.md` and release notes.

## 0.3.5

### Fixed
- **webOS 4.x installation (`-5: Failed to extract package`):** Repacked `.ipk` tarballs and `ar` container with valid non-epoch timestamps and standard gzip headers so older `pkgVerifier`/`tar` on webOS 4.10.0 extracts cleanly.
- **webOS 4.x layout compatibility:** Replaced CSS flexbox `gap` with sibling margins so spacing renders properly on older Chromium engines (e.g. webOS 4.10.0 / SM8600).

## 0.3.4

### Fixed
- Fixed an overlay visibility issue on initial launch that could block remote input until the app was exited.

## 0.3.3

### Changed
- Minor UI and remote-navigation polish.

## 0.3.2

### Added
- **Allowlisted Domains button & pop-up:** Added an **Allowlisted Domains (N)** button right after **Update check** that opens a D-pad-friendly modal listing every allowlisted domain so you can press **OK** to delete it and block it again (pressing **Back** closes the modal). Removed the inline chip strip to keep the main screen clean.

### Fixed
- **4K/1080p single-row toolbar:** Locked controls to a single row (`flex-wrap: nowrap` with compact labels `Protection: ON/OFF`, `Pause 5m`, `Family`, `Boot`, `Updates`, `Allowlisted Domains (N)`) so the new button never wraps underneath.
- **Most blocked Up/Down scrolling:** Added explicit viewport/modal scroll handling (`ensureVisible()`), `window.scrollTo(0, 0)` when returning to the toolbar, capture-phase arrow key handling with `e.key` fallback, and skipped rebuilding list DOM during 10-second polls when data hasn't changed.

## 0.3.1

### Fixed
- **Reopening from background:** Set `"handlesRelaunch": false` in `appinfo.json` (previously `true` without an `activate()` handler caused webOS to withhold bringing the app window to the foreground) and added a `webOSRelaunch` listener that calls `webOSSystem.activate()` / `PalmSystem.activate()`, refreshes stats, and resumes polling.

## 0.3.0

### Added
- **Family filter toggle:** Switch encrypted upstream DNS directly from the TV between **Quad9** (`dns10.quad9.net`) and **AdGuard Family Protection** (`family.adguard-dns.com`) to block adult domains alongside ads and trackers.
- **Instant 5-minute Pause / Resume:** Uses AdGuard Home's `/control/protection` API (`duration: 300000`) to pause filtering immediately without killing the process or unmounting `resolv.conf`.
- **OK-to-allowlist:** Entries in **Most blocked** are now focusable buttons—press **OK** to add `@@||domain^` persistently in `/media/developer/tvshield/allowlist.txt` and sync via `/control/filtering/set_rules`. Allowlisted domains appear in a chip bar where pressing **OK** removes them.
- **4 MB in-memory DNS cache** (`cache_size: 4194304`) in default `agh.yaml` for snappier lookups.
- **`ctl.sh uninstall` helper** to stop protection, remove the boot script, clean watcher/updater PIDs, and remove temporary runtime files cleanly.

### Fixed
- **Real DNS fallback:** Reads existing `nameserver` entries from `/var/lib/misc/resolv.conf` before bind-mounting instead of assuming `127.0.0.1` always runs a local resolver.
- **Safer unmount & log check:** Falls back to `umount -l` on busy mounts and checks `[ -f "$D/agh.log" ]` before checking file size in `watch`.
- **Proper background pause:** Stops the 10-second `setInterval` status poll on `visibilitychange` when the app is hidden and refreshes immediately on return.
- **Action locking:** Guards all toolbar controls (**Protection**, **Pause**, **Family**, **Start on boot**, **Update check**) with `busy` so rapid remote presses cannot race.
- **Repository cleanup:** Removed the accidentally committed `_.git/` directory and leftover unused Tailscale fork files (`app/js/*`, `app/css/*`, `service/*`, unused screenshots) so both the repo and `.ipk` are clean and minimal.
- **Corrected repository URLs** in `README.md`, `org.tvshield.webos.yml`, and `org.tvshield.webos.manifest.json`.

### Bundled binary
- AdGuard Home `v1.0.3` (`linux_arm64` and `linux_armv7`, unmodified, GPL-3.0).

## 0.2.0

- Added optional AdGuard Home update check with TV toast notification.
- Expanded **Most blocked** list to show all entries with Up/Down scrolling.
- Bundled AdGuard Home `v1.0.3` (GPL-3.0).

## 0.1.0

- Initial release with Protection on/off toggle, Start on boot, DNS statistics, and encrypted Quad9 upstream DNS.
