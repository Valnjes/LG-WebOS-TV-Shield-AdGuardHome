## TV Shield v0.3.1

![TV Shield v0.3.1 screen](https://raw.githubusercontent.com/Valnjes/TV-Shield-WebOS-AdGuardHome/main/screenshots/main.png)

### Fixed
- **Reopening from the background:** Fixed a bug where TV Shield could not be reopened from the LG launcher while already running in the background without force-closing it first. Set `"handlesRelaunch": false` so webOS brings the window straight to the foreground, and added a `webOSRelaunch` handler calling `activate()` to refresh stats cleanly.

### Assets
- `org.tvshield.webos_0.3.1_all.ipk` — install on rooted LG webOS TVs (Homebrew Channel / `ares-install`)
- `org.tvshield.webos.manifest.json` — Homebrew Channel manifest with SHA-256 hash
- `TV-Shield-WebOS-AdGuardHome_0.3.1_source.zip` — cleaned source code
- `SHA256SUMS.txt` — checksums for all release assets

### Bundled binary
- AdGuard Home `v1.0.3` (unmodified, GPL-3.0): https://github.com/AdguardTeam/AdGuardHome/tree/v1.0.3
