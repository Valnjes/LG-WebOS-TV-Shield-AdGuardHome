## TV Shield v0.3.2

![TV Shield v0.3.2 screen](https://raw.githubusercontent.com/Valnjes/TV-Shield-WebOS-AdGuardHome/main/screenshots/main.png)

### What's New
- **Allowlisted Domains button & pop-up:** Added an **Allowlisted Domains (N)** button right after **Updates** that opens a scrollable modal—navigate with **Up/Down**, press **OK** on any domain to delete it and start blocking it again, or press **Back** to close. Removed the inline chip strip so the main screen stays clean.
- **Fixed 4K/1080p toolbar wrapping:** Locked all 6 buttons onto a single row with compact labels so `Allowlisted Domains (N)` never wraps underneath.
- **Fixed Up/Down scrolling in Most blocked:** Added explicit Up/Down scroll positioning, capture-phase arrow handling, and avoided rebuilding unchanged list items on background polls so scrolling up works smoothly back to the top.

### Assets
- `org.tvshield.webos_0.3.2_all.ipk` — install on rooted LG webOS TVs (Homebrew Channel / `ares-install`)
- `org.tvshield.webos.manifest.json` — Homebrew Channel manifest with SHA-256 hash
- `TV-Shield-WebOS-AdGuardHome_0.3.2_source.zip` — cleaned source code
- `SHA256SUMS.txt` — checksums for all release assets

### Bundled binary
- AdGuard Home `v1.0.3` (unmodified, GPL-3.0): https://github.com/AdguardTeam/AdGuardHome/tree/v1.0.3
