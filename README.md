# TV Shield

Block ads and trackers on a rooted LG webOS TV, powered by [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome). Unofficial; not affiliated with or endorsed by AdGuard.

![TV Shield screen](screenshots/main.png)

## Features
- Turn protection on and off with the remote
- Start on boot
- DNS queries, blocked count and most blocked addresses (last 24 hours)
- Optional update check for AdGuard Home, with a notice on the TV
- Scrollable list of the most blocked addresses (up to 100)
- Protects this TV only

## Requirements
- Rooted LG webOS TV with Homebrew Channel

## Install
Download the .ipk from [Releases](https://github.com/Valnjes/TV-Shield-WebOS/releases) and install it, then open TV Shield and turn protection on.

## How it works
AdGuard Home listens on 127.0.0.2. The app temporarily lays its own resolv.conf over the TV's, keeping the TV's DNS as a fallback. Lookups go encrypted to [Quad9](https://quad9.net).

## Limitations
- DNS blocking does not remove every ad. Ads inside YouTube videos mostly still appear.
- AdGuard Home's settings page is not part of the app.
- Early version: test carefully.

## Uninstall
Turn **protection** and **Start on boot** off first, then remove the app. Data stays in /media/developer/tvshield.

## Build
Needs curl and the webOS CLI (ares-package): run `sh build.sh`.

## Changelog

### 0.2.0
- Update check for AdGuard Home with a TV notice
- The "Most blocked" list grows to show all entries; scroll with Up and Down

## License
GPL-3.0, see [LICENSE](LICENSE). The package includes unmodified AdGuard Home binaries (GPL-3.0); source: https://github.com/AdguardTeam/AdGuardHome

Built with help from Claude (Anthropic).
