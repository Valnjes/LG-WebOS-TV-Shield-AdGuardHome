#!/bin/sh
set -e
V="${1:-v1.0.3}"
for a in arm64 armv7; do
  curl -fsSL "https://github.com/AdguardTeam/AdGuardHome/releases/download/$V/AdGuardHome_linux_$a.tar.gz" | tar xzO ./AdGuardHome/AdGuardHome > app/bin/agh-$a
  chmod +x app/bin/agh-$a
done
ares-package --no-minify app -o out
