# Changelog

## 0.6.2

### Fixed
- **Health button focus:** Restored focus back to the **Health** button after the check finishes so the highlight no longer disappears when `setBusy()` re-enables the button.

### Changed
- **Dropdown arrow design:** Replaced the plain ASCII `>` / `v` section arrows with a clean vector chevron inside a rounded badge that rotates smoothly from right (closed) to down (open) on both webOS 4 and webOS 26.

## 0.6.1

### Fixed
- **Consistent dropdown green & focus style:** Matched expanded **Most blocked** / **Recent DNS queries** headers to the app green (`#3e7d4e` fill, white text, light green `#d8f3dc` hint/chevron, crisp `#fff` focus border with no glow) and switched the hint to **OK to close · arrows to move** when open.
- **Auto-update reliability:** Added a `/tmp/tvshield-updating` lock so `ctl.sh watch` cannot race an in-progress binary swap, switched update downloads to the exact verified `v$TARGET` tag URL, and made turning **Auto-update** off stop the sleeping loop so toggling back on checks immediately.
- **webOS 4.x installation fix:** Rebuilt the `.ipk` with `2025-01-01` timestamps (instead of epoch `1970-01-01`), GNU tar format, standard `gzip -n -6` headers, `ar rcU` packaging, lowercase `webOS-Package-Format-Version: 2`, and `usr/palm/packages/org.tvshield.webos/packageinfo.json` so webOS 4.10.0 installs cleanly. `build.sh` now normalizes IPK archives automatically when `python3`, `ar`, and `gzip` are available.
- **Startup focus-jump bug (`Auto-update` → `Boot`):** Fixed `load()` capturing `document.activeElement` *before* the asynchronous `ctl.sh status` call ran, and stopped startup/`webOSRelaunch` calls from forcing focus back to `Protection`. Focus is now checked right before DOM updates and left untouched if the user has already moved to another enabled button.
- **`webOSRelaunch` crash & main-screen BACK exit:** Moved the misplaced `if (k === 461 || k === 27)` exit block out of `webOSRelaunch` (where `k` and `e` were undefined) and back into the `keydown` handler.
- **Faster status polls on webOS 4 ARMv7:** Cached the chosen AdGuard Home binary comparison (`app/bin` vs `/media/developer/tvshield`) by file size and mtime in `/media/developer/tvshield/.bin-choice-$A` so `ctl.sh` no longer spawns two ~34 MB Go binaries on every poll or button click. Cache is invalidated on update/rollback.
- **Update archive validation & BusyBox `mktemp`:** Updated archive check in both `ctl.sh` and `build.sh` to accept `AdGuardHome/AdGuardHome` with or without a leading `./`, and added safe `mktemp` fallbacks for older BusyBox builds.
- **UI & CSS cleanup:** Removed stray extra `</div>` after Recent DNS queries; scoped `.domain-btn:focus .domain-meta` properly (fixing bright-white unfocused metadata); removed duplicate `.q-ok`; added missing `.modal-title` style for the confirmation dialog; tightened toolbar spacing slightly for 7 buttons on 1080p/webOS 4.
- **Controls & copy fixes:** `setBusy()` now locks all 7 toolbar buttons (including `Streaming`, `DNS`, and `Health`); removed unused 3rd argument in `btnHealth.onclick`; **Auto-update** toast now says *"Disabling…"* when turned off; canceling the allowlist confirmation dialog returns focus to the domain that opened it.
- Removed unused `package-lock.json` (no npm dependencies) and removed the `pkg/` folder (`build.sh` now generates `packageinfo.json` automatically in temporary staging from `app/appinfo.json`).

## 0.6.0

- Removed ARM64 and ARMv7 AdGuard Home executables from source archives; `build.sh` downloads them into temporary IPK staging.
- Implemented automatic AdGuard Home updates from the latest stable GitHub release, including architecture-aware download, version verification, persistent installation, service restart, and rollback if restart fails.


## 0.5.9

- Fixed IPK data archive paths: application files now install under `usr/palm/applications/org.tvshield.webos/` and package metadata under `usr/palm/packages/org.tvshield.webos/packageinfo.json`.
- Build script now passes the package metadata directory explicitly to `ares-package`.
- Bundled ARM64 and ARMv7 AdGuard Home executables in the source archive for reproducible packaging without downloading binaries.


## 0.5.8

- Fixed webOS package metadata: include the required `packageinfo.json` in the installed package metadata directory.
- Added `webOS-Package-Format-Version: 2` to the IPK control metadata.
- Rebuilt the IPK with the standard webOS package layout to address Luna installer error `-5: Cannot find packageinfo.json`.


## 0.5.7

- Maintenance release with synchronized version metadata across app, package, manifest, README, and release files.
- Carries the source-audit fixes: Streaming allowlist preservation and state restoration, accurate API error state, custom upstream validation, exact mount detection, safe query-log DOM rendering, and corrected health reporting.

## 0.5.6

### Changed
- Recent DNS result text is **ok**, **ok · no upstream record**, or **blocked · filter**.
- Query rows show a local `HH:MM:SS` prefix when the AdGuard Home query log includes a time.

## 0.5.5

### Fixed
- Expanding **Most blocked** or **Recent DNS queries** keeps focus on that header, with a stronger open+focus style so the cursor stays visible.

## 0.5.4

### Fixed
- Recent DNS no longer lists health-check `example.com` lookups or marks `NotFiltered*` answers as blocked.
- Startup waits on the AdGuard Home HTTP API instead of `nslookup example.com` (that lookup was filling the query log).

## 0.5.3

### Fixed
- With **Recent DNS queries** open, Up/Down highlights each row (they are focusable buttons).

## 0.5.2

### Fixed
- Section open/close markers are ASCII `>` and `v`. The previous Unicode arrows rendered as missing glyphs on webOS.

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
- Displayed the **TV Shield** app version and running **AdGuard Home** engine version right beside the title in the header.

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
- **Allowlisted Domains** button and pop-up. **OK** deletes a domain and blocks it again. **Back** closes the modal.

### Fixed
- Toolbar stays on one row on 1080p and 4K.
- Up/Down scrolling in **Most blocked** no longer loses the list during polls.

## 0.3.1

### Fixed
- Reopening from the background brings the app forward (`handlesRelaunch: false` plus an activate handler).

## 0.3.0

### Added
- Family filter toggle between Quad9 and AdGuard Family Protection.
- Instant 5-minute pause / resume.
- OK to allowlist from **Most blocked**.
- 4 MB in-memory DNS cache and `ctl.sh uninstall`.

### Fixed
- Real DNS fallback, safer unmount, background polling pause, and action locking.

### Bundled binary
- AdGuard Home `v1.0.3` (`linux_arm64` and `linux_armv7`, unmodified, GPL-3.0).

## 0.2.0

- Added optional AdGuard Home update check with TV toast notification.
- Expanded **Most blocked** list to show all entries with Up/Down scrolling.
- Bundled AdGuard Home `v1.0.3` (GPL-3.0).

## 0.1.0

- Initial release with Protection on/off toggle, Start on boot, DNS statistics, and encrypted Quad9 upstream DNS.
