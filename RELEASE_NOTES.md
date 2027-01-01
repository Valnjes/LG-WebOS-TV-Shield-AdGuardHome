## TV Shield v0.5.6

![TV Shield screen](https://raw.githubusercontent.com/Valnjes/LG-WebOS-TV-Shield-AdGuardHome/main/screenshots/main.png)

### What's new
- Recent DNS labels: **ok**, **ok · no upstream record**, **blocked · filter**
- Optional time on each query row when AdGuard Home sends a timestamp
- Collapsible **Most blocked** and **Recent DNS queries** (OK opens; header stays highlighted)
- ASCII section markers (`>` / `v`) that render on webOS 4 and webOS 26
- Health and action messages are 3-second toasts
- Streaming button label is fixed; countdown stays on the status badge
- One **DNS** control: Quad9, Cloudflare, AdGuard, AdGuard Family (color-coded)

### Remote
- **BACK** closes dialogs. It exits the app only from the main screen.
- Up/Down moves toolbar → section headers → open lists.

### Release files
- `org.tvshield.webos_0.5.6_all.ipk` — webOS package (webOS 4.x through webOS 26; AdGuard Home v1.0.3 arm64 + armv7)
- `org.tvshield.webos.manifest.json` — Homebrew Channel manifest

### Tested on
- LG B4 (webOS 26) · LG SM8600 (webOS 4.10.0)

### Credits
Valnjes (author) · Grok (xAI, contributor) · Gemini (Google, earlier help)
