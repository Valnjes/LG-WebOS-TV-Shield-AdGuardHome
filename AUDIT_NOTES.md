# TV Shield source audit carried into release 0.5.9

Audit basis: uploaded source archive `LG-WebOS-TV-Shield-AdGuardHome-main.zip`.

## Fixes applied

1. **Streaming allowlist tracking:** enabling Streaming no longer truncates `streaming_domains.txt`. Domains previously added by Streaming remain tracked across repeated enables, so disabling Streaming can remove the correct entries.
2. **Streaming protection state:** Streaming now records whether AdGuard protection was enabled before the first enable. Leaving Streaming resumes protection only if it was enabled beforehand. Legacy Streaming sessions without the new state marker retain the previous resume behavior.
3. **Status accuracy:** a running daemon with an unavailable or unrecognizable status API response is now reported as `STATE=ERROR`, rather than being incorrectly reported as ON.
4. **UI status handling:** the UI displays “Status unavailable” and prevents the main protection toggle from making a potentially incorrect state change when status cannot be verified.
5. **Custom upstream input:** custom upstream URLs are checked for supported schemes and unsafe characters before being stored or embedded in JSON. Invalid values are rejected; an invalid stored value falls back to Quad9 when constructing the API payload.
6. **Mount detection:** the mount check now compares the exact `/proc/mounts` mountpoint field rather than matching any line containing `resolv.conf`.
7. **Query-log rendering:** DNS query names and metadata are now inserted with `textContent` and DOM nodes rather than concatenated into `innerHTML`.
8. **Health report:** removed a duplicate API status request that was incorrectly labelled as a DNS check. The report now describes the query-log disk setting accurately and does not claim that DNS resolution was tested.

## Validation performed

- `sh -n app/bin/ctl.sh` — passed.
- `sh -n build.sh` — passed.
- `node --check` on the inline application JavaScript — passed.
- `npm ci --ignore-scripts --no-audit --no-fund` — passed; the package has no npm dependencies.

## Remaining limitations / recommended follow-up

- A live webOS device test was not possible in this environment. In particular, verify bind-mount and unmount behavior, DNS fallback, boot startup, pause expiry, and remote-control focus on the target TV.
- The 0.5.9 IPK is assembled from the audited application source and supplied AdGuard Home ARM binaries; archive structure and package metadata are checked. A live webOS installation test remains outstanding.
- ShellCheck is not installed, so no ShellCheck report is claimed.
- The health command still does not perform an independent DNS resolution test. It checks daemon, mount and API availability, and reports the query-log storage setting.
- `build.sh` downloads AdGuard Home binaries at build time. For reproducible releases, pin and verify the downloaded release artifacts with published checksums before packaging.


## 0.5.9 package metadata hotfix
- Added webOS `packageinfo.json` metadata under `usr/palm/packages/org.tvshield.webos/` in the installed package tree.
- Added `WebOS-Package-Format-Version: 2` to the IPK control file.
- This addresses the reported Luna installer error `-5 Cannot find packageinfo.json`; installation on physical hardware is still required to confirm compatibility.


## 0.5.9 packaging correction
- Corrected archive data paths from the erroneous `media/developer/apps/usr/palm/...` prefix to standard `usr/palm/...` paths.
- Package metadata is now emitted at `usr/palm/packages/org.tvshield.webos/packageinfo.json`.
- Build script passes `pkg/` explicitly to `ares-package`.


## 0.6.0 update workflow

- Source archives intentionally omit `app/bin/agh-arm64` and `app/bin/agh-armv7`.
- `build.sh` downloads both official latest-release archives and places the executable files only in a temporary packaging copy.
- Runtime updates select ARM64 for `aarch64`/`arm64`, otherwise ARMv7; the downloaded executable must report the exact GitHub latest-release version before installation.
- The updated executable is stored under `/media/developer/tvshield`, preserving it across app package reinstalls. The current executable is saved temporarily and restored if the new executable cannot restart the service.
- The update loop checks immediately when enabled and then every six hours. Turning updates off prevents future checks; an already-running update is allowed to finish safely.
- Physical-device installation and restart behavior still require validation on target TVs.


## 0.6.1 webOS 4.x, focus-jump, and relaunch fixes

- **Follow-up (dropdown & updater):** Matched `.section-toggle.open` / `:focus` to `#3e7d4e` and crisp `#fff` focus border with no box-shadow, toggled hint text to `OK to close`, guarded `watch` with `/tmp/tvshield-updating` (10-minute stale cutoff), pinned `install_update` downloads to `releases/download/v$TARGET/`, and changed `updloop` to sleep in 60s steps (and killed on `updates off` when idle) so re-enabling triggers an immediate check.

1. **webOS 4.x IPK installation:** Rebuilt the IPK with `SAFE_MTIME = 1735689600` (`2025-01-01`), `tarfile.GNU_FORMAT`, `gzip -n -6` (`1f8b0800000000000003`), `ar rcU`, lowercase `webOS-Package-Format-Version: 2`, and `usr/palm/packages/org.tvshield.webos/packageinfo.json`. Added automatic IPK normalization to `build.sh` when `python3`, `ar`, and `gzip` are available.
2. **Startup focus jump (`Auto-update` → `Boot`):** `load()` previously captured `document.activeElement` *before* calling `ctl.sh status` asynchronously, and startup/`webOSRelaunch` passed `'btn-protect'` explicitly. When the slow initial poll finished after the user moved right, `restoreFocus()` snapped focus back left. `load()` now samples `document.activeElement` right before mutating the DOM and leaves focus alone unless an action requested a target or focus was lost/disabled.
3. **`webOSRelaunch` & BACK exit:** Moved the misplaced `if (k === 461 || k === 27)` exit block out of `webOSRelaunch` (where `k` and `e` were undefined) and back into the `keydown` handler.
4. **Per-poll binary execution:** Cached the `app/bin` vs `/media/developer/tvshield` binary comparison by file size and mtime in `/media/developer/tvshield/.bin-choice-$A` so `ctl.sh` does not execute two ~34 MB Go binaries on every poll or button click. Cache is cleared on update and rollback.
5. **Updater archive regex & `mktemp`:** Relaxed the tarball check in both `ctl.sh` and `build.sh` to `^(\./)?AdGuardHome/AdGuardHome$` and added safe `mktemp` fallbacks for older BusyBox builds.
6. **HTML/CSS/UI cleanup:** Removed stray closing `</div>`, scoped `.domain-btn:focus .domain-meta`, removed duplicate `.q-ok`, added `.modal-title`, locked all 7 toolbar buttons in `setBusy()`, removed unused 3rd arg in `btnHealth.onclick`, fixed the Auto-update off toast message, restored confirm-modal focus to the originating domain, tightened toolbar spacing slightly for 7 buttons on 1080p/webOS 4, dropped unused `package-lock.json`, and removed `pkg/` (`build.sh` generates `packageinfo.json` dynamically in temp staging from `app/appinfo.json`).

### Validation performed (0.6.1)
- `sh -n app/bin/ctl.sh` — passed.
- `sh -n build.sh` — passed.
- `node --check` on inline application JavaScript — passed.
- CSS check for `gap:`, `inset:`, `aspect-ratio:` — clean.
- IPK verification: `debian-binary` = `2.0\n`, gzip header `1f8b0800000000000003`, `mtime=1735689600`, `0755` exec bits on `ctl.sh`/`agh-arm64`/`agh-armv7`, `packageinfo.json` present at `usr/palm/packages/org.tvshield.webos/packageinfo.json`, `webOS-Package-Format-Version: 2`.


## 0.6.2 UI & focus follow-up

1. **Health button focus loss:** `btnHealth.onclick` disabled the button via `setBusy(true)` and cleared `busy` without refocusing `btnHealth` (unlike `runAction()`-based buttons). Focus now returns to `btnHealth` after `setBusy(false)` whenever no modal/overlay is open.
2. **Dropdown chevron indicator:** Replaced ASCII `>` / `v` glyphs with an inline vector SVG chevron inside a subtle rounded badge (`.chev`) that rotates smoothly via CSS `transform: rotate(90deg)` (with `-webkit-` prefix for Chromium 53) when `.open` is applied.
3. **Version bump:** Updated all source metadata, release docs, manifest, and packages from `0.6.1` to `0.6.2`.
