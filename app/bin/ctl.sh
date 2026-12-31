#!/bin/sh
# Usage: ctl.sh on|off|status|boot on|off|watch
APP=/media/developer/apps/usr/palm/applications/org.tvshield.webos/bin
D=/media/developer/tvshield; R=/var/lib/misc/resolv.conf; BOOT=/var/lib/webosbrew/init.d/tvshield
export PATH="$PATH:/usr/sbin:/usr/bin:/sbin:/bin"
case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=armv7;; esac
BIN="$APP/agh-$A"; mkdir -p "$D"
running() { pidof "agh-$A" >/dev/null; }
mounted() { grep -q "resolv.conf " /proc/mounts; }
config() { [ -f "$D/agh.yaml" ] || cat > "$D/agh.yaml" <<'Y'
http:
  address: 127.0.0.1:3053
dns:
  bind_hosts:
    - 127.0.0.2
  port: 53
  upstream_dns:
    - https://dns10.quad9.net/dns-query
  bootstrap_dns:
    - 9.9.9.10
querylog:
  enabled: true
  file_enabled: false
  interval: 24h
statistics:
  enabled: true
  interval: 24h
filters:
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt
    name: AdGuard DNS filter
    id: 1
schema_version: 29
Y
}
up() { config
  running || nohup "$BIN" -c "$D/agh.yaml" -w "$D" --no-check-update >"$D/agh.log" 2>&1 &
  i=0; until nslookup example.com 127.0.0.2 >/dev/null 2>&1; do i=$((i+1)); [ $i -ge 30 ] && return 1; sleep 2; done
  mounted && return 0
  printf 'nameserver 127.0.0.2\nnameserver 127.0.0.1\n' > /tmp/tvshield-resolv.conf
  mount --bind /tmp/tvshield-resolv.conf "$R"; }
down() { while mounted; do umount "$R" || break; done; for p in $(pidof "agh-$A"); do kill "$p"; done; }
watcher() { P=/tmp/tvshield.pid; [ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && return; nohup sh "$APP/ctl.sh" watch >/dev/null 2>&1 & }
toast() { luna-send -n 1 luna://com.webos.notification/createToast "{\"sourceId\":\"org.tvshield.webos\",\"message\":\"$1\"}" >/dev/null 2>&1; }
# compare the included AdGuard Home with the newest release
check() { C=$("$BIN" --version 2>/dev/null | sed -n 's/.*version v\([0-9.]*\).*/\1/p')
  V=$(curl -fsSL -m 20 https://api.github.com/repos/AdguardTeam/AdGuardHome/releases/latest | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -1)
  [ -n "$V" ] && [ -n "$C" ] || { echo "Could not check for updates"; return 1; }
  echo "$V $C" | awk '{split($1,a,".");split($2,b,".");for(i=1;i<=3;i++){if(a[i]+0>b[i]+0)exit 0;if(a[i]+0<b[i]+0)exit 1}exit 1}' || { echo "AdGuard Home $C is up to date"; return 0; }
  echo "AdGuard Home $V is available (included: $C)"
  [ "$V" = "$(cat /tmp/tvshield-noticed 2>/dev/null)" ] || { toast "AdGuard Home $V is available" && echo "$V" > /tmp/tvshield-noticed; }; }
updater() { [ -f "$D/updates" ] || return 0; P=/tmp/tvshield-upd.pid; [ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && return 0; nohup sh "$APP/ctl.sh" updloop >/dev/null 2>&1 & }
case "$1" in
  updates) if [ "$2" = on ]; then touch "$D/updates"; check; updater; else rm -f "$D/updates"; echo "Update check is off"; fi ;;
  updloop) echo $$ > /tmp/tvshield-upd.pid; sleep 300; while [ -f "$D/updates" ] && [ -f "$APP/ctl.sh" ]; do check >/dev/null; sleep 21600; done; rm -f /tmp/tvshield-upd.pid ;;
  testnotice) toast "TV Shield test notice" ;;
  on) touch "$D/enabled"; if up; then watcher; updater; echo "Protection is on"; else down; rm -f "$D/enabled"; echo "Could not start, DNS left unchanged"; tail -n 5 "$D/agh.log"; fi ;;
  off) rm -f "$D/enabled"; down; echo "Protection is off" ;;
  watch) echo $$ > /tmp/tvshield.pid
    while [ -f "$D/enabled" ] && [ -f "$APP/ctl.sh" ]; do up || down
      [ "$(wc -c < "$D/agh.log")" -ge 10485760 ] && : > "$D/agh.log"; sleep 60; done ;;
  boot) if [ "$2" = on ]; then mkdir -p "${BOOT%/*}"; printf '#!/bin/sh\n(sleep 20; [ -f %s/enabled ] && sh %s/ctl.sh on) >/dev/null 2>&1 &\n' "$D" "$APP" > "$BOOT"; chmod +x "$BOOT"; else rm -f "$BOOT"; fi ;;
  status) updater; running && mounted && echo ON || echo OFF; [ -x "$BOOT" ] && echo BOOT || echo NOBOOT; [ -f "$D/updates" ] && echo UPD || echo NOUPD
    curl -s -m 5 http://127.0.0.1:3053/control/stats ;;
esac
