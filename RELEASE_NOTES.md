# TV Shield v0.6.2

![TV Shield screen](https://raw.githubusercontent.com/Valnjes/LG-WebOS-TV-Shield-AdGuardHome/main/screenshots/main.png)

### What's new in 0.6.2
- **Health button focus fix:** Pressing **Health** no longer drops focus — the highlight returns cleanly to the **Health** button once the check completes.
- **New dropdown arrow design:** Replaced the plain ASCII `>` / `v` markers with a crisp vector chevron inside a rounded badge that rotates smoothly right → down when opened.

### Carried over from 0.6.1
- webOS 4.x installation fix (`2025-01-01` timestamps, GNU tar, `gzip -n -6`, `ar rcU`, `webOS-Package-Format-Version: 2`, auto-generated `packageinfo.json` with no `pkg/` folder in source).
- Startup focus-jump fix (`Auto-update` → `Boot`), `webOSRelaunch` crash & main-screen **BACK** exit fix, cached binary version checks in `ctl.sh`, consistent `#3e7d4e` green dropdown styling, and hardened **Auto-update** (watch lock, exact verified tag download, immediate re-check on toggle).

### Release files
- `org.tvshield.webos_0.6.2_all.ipk` — webOS package (webOS 4.x through webOS 26; AdGuard Home v1.0.3 arm64 + armv7)
- `org.tvshield.webos.manifest.json` — Homebrew Channel manifest
- `LG-WebOS-TV-Shield-AdGuardHome_0.6.2_source.zip` — clean source archive (no prebuilt binaries, no `pkg/`, no `package-lock.json`)

### Tested on
- LG B4 (webOS 26) · LG SM8600 (webOS 4.10.0)

### Credits
Valnjes (author) · Grok (xAI, contributor) · Gemini (Google, contributor)
