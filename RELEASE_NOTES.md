## TV Shield v0.3.0

![TV Shield v0.3.0 screen](https://raw.githubusercontent.com/Valnjes/TV-Shield-WebOS-AdGuardHome/main/screenshots/main.png)

### Highlights
- **Family filter toggle:** Switch between **Quad9** (ads + trackers + malware) and **AdGuard Family Protection** (also blocks adult domains) right on the TV.
- **Instant 5-minute Pause / Resume:** Pauses filtering via AdGuard Home's local API without stopping the daemon or unmounting `resolv.conf`.
- **OK to allowlist:** Scroll **Most blocked** with Up/Down and press **OK** to whitelist a domain (`@@||domain^`) if a stream CDN gets blocked; remove entries from the **Allowlisted domains** strip.
- **Real DNS fallback & cleaner shutdown:** Saves the TV's actual nameservers before bind-mounting, adds lazy `umount` fallback, guards `agh.log` checks, and adds `ctl.sh uninstall`.
- **Smarter TV UI:** Locks all controls while busy, pauses background polling when hidden, keeps D-pad focus stable across refreshes, and strips all leftover Tailscale files & `_.git/` bloat.

### Assets
- `org.tvshield.webos_0.3.0_all.ipk` — install on rooted LG webOS TVs (Homebrew Channel / `ares-install`)
- `org.tvshield.webos.manifest.json` — Homebrew Channel manifest with SHA-256 hash
- `TV-Shield-WebOS-AdGuardHome_0.3.0_source.zip` — cleaned source code
- `SHA256SUMS.txt` — checksums for all release assets

### Bundled binary
- AdGuard Home `v1.0.3` (unmodified, GPL-3.0): https://github.com/AdguardTeam/AdGuardHome/tree/v1.0.3
