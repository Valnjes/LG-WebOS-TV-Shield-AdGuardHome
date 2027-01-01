#!/bin/sh
# Usage:
#   ctl.sh on|off|pause|resume|status|watch|uninstall
#   ctl.sh boot on|off
#   ctl.sh updates on|off
#   ctl.sh family on|off
#   ctl.sh allow <domain> | unallow <domain> | allowlist
#   ctl.sh testnotice

APP=/media/developer/apps/usr/palm/applications/org.tvshield.webos/bin
D=/media/developer/tvshield
R=/var/lib/misc/resolv.conf
ORIG=/tmp/tvshield-resolv.orig
TMP_RESOLV=/tmp/tvshield-resolv.conf
BOOT=/var/lib/webosbrew/init.d/tvshield
API=http://127.0.0.1:3053
ALLOW="$D/allowlist.txt"
export PATH="$PATH:/usr/sbin:/usr/bin:/sbin:/bin"

case "$(uname -m)" in
  aarch64|arm64) A=arm64 ;;
  *) A=armv7 ;;
esac

BIN="$APP/agh-$A"
mkdir -p "$D"

running() { pidof "agh-$A" >/dev/null 2>&1; }
mounted() { grep -q " $R " /proc/mounts 2>/dev/null || grep -q "resolv.conf " /proc/mounts 2>/dev/null; }

valid_domain() {
  case "$1" in
    ''|*[![:alnum:]._-]*|.*|*.) return 1 ;;
    *.*) return 0 ;;
    *) return 1 ;;
  esac
}

upstream_json() {
  if [ -f "$D/family" ]; then
    printf '{"upstream_dns":["https://family.adguard-dns.com/dns-query"],"bootstrap_dns":["94.140.14.15","94.140.15.16"],"fallback_dns":["94.140.15.16"]}'
  else
    printf '{"upstream_dns":["https://dns10.quad9.net/dns-query"],"bootstrap_dns":["9.9.9.10"],"fallback_dns":["9.9.9.10"]}'
  fi
}

write_default_config() {
  [ -f "$D/agh.yaml" ] && return 0
  if [ -f "$D/family" ]; then
    UP="https://family.adguard-dns.com/dns-query"
    BS1="94.140.14.15"
    BS2="94.140.15.16"
  else
    UP="https://dns10.quad9.net/dns-query"
    BS1="9.9.9.10"
    BS2="149.112.112.10"
  fi
  cat > "$D/agh.yaml" <<Y
http:
  address: 127.0.0.1:3053
dns:
  bind_hosts:
    - 127.0.0.2
  port: 53
  cache_size: 4194304
  upstream_dns:
    - $UP
  bootstrap_dns:
    - $BS1
    - $BS2
  fallback_dns:
    - $BS2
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

sync_rules() {
  running || return 0
  JSON_RULES=""
  if [ -f "$ALLOW" ]; then
    while IFS= read -r dom || [ -n "$dom" ]; do
      dom=$(printf '%s' "$dom" | tr -d '\r\n ')
      valid_domain "$dom" || continue
      if [ -n "$JSON_RULES" ]; then
        JSON_RULES="$JSON_RULES,\"@@||$dom^\""
      else
        JSON_RULES="\"@@||$dom^\""
      fi
    done < "$ALLOW"
  fi
  curl -fsS -m 5 -X POST "$API/control/filtering/set_rules" \
    -H "Content-Type: application/json" \
    -d "{\"rules\":[$JSON_RULES]}" >/dev/null 2>&1 || true
}

apply_upstream() {
  running || return 0
  curl -fsS -m 5 -X POST "$API/control/dns_config" \
    -H "Content-Type: application/json" \
    -d "$(upstream_json)" >/dev/null 2>&1 || true
}

write_resolv_conf() {
  if ! mounted && [ -r "$R" ]; then
    grep '^nameserver ' "$R" 2>/dev/null | grep -v '127\.0\.0\.2' > "$ORIG" || true
  fi
  {
    printf 'nameserver 127.0.0.2\n'
    if [ -s "$ORIG" ]; then
      cat "$ORIG"
    else
      printf 'nameserver 127.0.0.1\n'
    fi
  } > "$TMP_RESOLV"
}

up() {
  write_default_config
  if ! running; then
    nohup "$BIN" -c "$D/agh.yaml" -w "$D" --no-check-update >"$D/agh.log" 2>&1 &
  fi
  i=0
  until nslookup example.com 127.0.0.2 >/dev/null 2>&1; do
    i=$((i + 1))
    [ "$i" -ge 30 ] && return 1
    sleep 2
  done
  apply_upstream
  sync_rules
  mounted && return 0
  write_resolv_conf
  mount --bind "$TMP_RESOLV" "$R"
}

down() {
  c=0
  while mounted && [ "$c" -lt 5 ]; do
    umount "$R" 2>/dev/null || umount -l "$R" 2>/dev/null || break
    c=$((c + 1))
  done
  for p in $(pidof "agh-$A" 2>/dev/null); do
    kill "$p" 2>/dev/null || true
  done
  sleep 1
  for p in $(pidof "agh-$A" 2>/dev/null); do
    kill -9 "$p" 2>/dev/null || true
  done
}

kill_pidfile() {
  P="$1"
  if [ -f "$P" ]; then
    PID=$(cat "$P" 2>/dev/null)
    [ -n "$PID" ] && kill "$PID" 2>/dev/null || true
    rm -f "$P"
  fi
}

watcher() {
  P=/tmp/tvshield.pid
  [ -f "$P" ] && kill -0 "$(cat "$P" 2>/dev/null)" 2>/dev/null && return 0
  nohup sh "$APP/ctl.sh" watch >/dev/null 2>&1 &
}

toast() {
  luna-send -n 1 luna://com.webos.notification/createToast \
    "{\"sourceId\":\"org.tvshield.webos\",\"message\":\"$1\"}" >/dev/null 2>&1 || true
}

check_update() {
  C=$("$BIN" --version 2>/dev/null | sed -n 's/.*version v\([0-9.]*\).*/\1/p')
  V=$(curl -fsSL -m 20 https://api.github.com/repos/AdguardTeam/AdGuardHome/releases/latest \
    | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -n 1)
  if [ -z "$V" ] || [ -z "$C" ]; then
    echo "Could not check for updates"
    return 1
  fi
  if echo "$V $C" | awk '{split($1,a,".");split($2,b,".");for(i=1;i<=3;i++){if(a[i]+0>b[i]+0)exit 0;if(a[i]+0<b[i]+0)exit 1}exit 1}'; then
    echo "AdGuard Home $V is available (included: $C)"
    if [ "$V" != "$(cat /tmp/tvshield-noticed 2>/dev/null)" ]; then
      toast "AdGuard Home $V is available"
      echo "$V" > /tmp/tvshield-noticed
    fi
  else
    echo "AdGuard Home $C is up to date"
  fi
}

updater() {
  [ -f "$D/updates" ] || return 0
  P=/tmp/tvshield-upd.pid
  [ -f "$P" ] && kill -0 "$(cat "$P" 2>/dev/null)" 2>/dev/null && return 0
  nohup sh "$APP/ctl.sh" updloop >/dev/null 2>&1 &
}

get_state() {
  if ! running || ! mounted; then
    echo "OFF"
    return
  fi
  ST=$(curl -fsS -m 3 "$API/control/status" 2>/dev/null || true)
  if printf '%s' "$ST" | grep -q '"protection_enabled":false'; then
    echo "PAUSED"
  else
    echo "ON"
  fi
}

case "$1" in
  on)
    touch "$D/enabled"
    if up; then
      watcher
      updater
      echo "Protection is on"
    else
      down
      rm -f "$D/enabled"
      echo "Could not start, DNS left unchanged"
      [ -f "$D/agh.log" ] && tail -n 5 "$D/agh.log"
    fi
    ;;
  off)
    rm -f "$D/enabled"
    kill_pidfile /tmp/tvshield.pid
    down
    echo "Protection is off"
    ;;
  pause)
    if running && mounted; then
      if curl -fsS -m 5 -X POST "$API/control/protection" \
        -H "Content-Type: application/json" \
        -d '{"enabled":false,"duration":300000}' >/dev/null 2>&1; then
        echo "Protection paused for 5 minutes"
      else
        echo "Could not pause protection"
      fi
    else
      echo "Protection is not running"
    fi
    ;;
  resume)
    if running && mounted; then
      if curl -fsS -m 5 -X POST "$API/control/protection" \
        -H "Content-Type: application/json" \
        -d '{"enabled":true}' >/dev/null 2>&1; then
        echo "Protection resumed"
      else
        echo "Could not resume protection"
      fi
    else
      echo "Protection is not running"
    fi
    ;;
  family)
    if [ "$2" = "on" ]; then
      touch "$D/family"
      apply_upstream
      echo "Family filter is on (ads + adult sites blocked)"
    else
      rm -f "$D/family"
      apply_upstream
      echo "Family filter is off (Quad9 + ads blocked)"
    fi
    ;;
  allow)
    DOM=$(printf '%s' "$2" | tr '[:upper:]' '[:lower:]' | tr -d '\r\n ')
    if ! valid_domain "$DOM"; then
      echo "Invalid domain"
      exit 1
    fi
    touch "$ALLOW"
    grep -qx "$DOM" "$ALLOW" 2>/dev/null || printf '%s\n' "$DOM" >> "$ALLOW"
    sync_rules
    echo "Allowlisted $DOM"
    ;;
  unallow)
    DOM=$(printf '%s' "$2" | tr '[:upper:]' '[:lower:]' | tr -d '\r\n ')
    if ! valid_domain "$DOM"; then
      echo "Invalid domain"
      exit 1
    fi
    if [ -f "$ALLOW" ]; then
      grep -vx "$DOM" "$ALLOW" > "$ALLOW.tmp" 2>/dev/null || true
      mv "$ALLOW.tmp" "$ALLOW"
    fi
    sync_rules
    echo "Removed $DOM from allowlist"
    ;;
  allowlist)
    [ -f "$ALLOW" ] && cat "$ALLOW"
    ;;
  updates)
    if [ "$2" = "on" ]; then
      touch "$D/updates"
      check_update
      updater
    else
      rm -f "$D/updates"
      kill_pidfile /tmp/tvshield-upd.pid
      echo "Update check is off"
    fi
    ;;
  updloop)
    echo $$ > /tmp/tvshield-upd.pid
    sleep 300
    while [ -f "$D/updates" ] && [ -f "$APP/ctl.sh" ]; do
      check_update >/dev/null
      sleep 21600
    done
    rm -f /tmp/tvshield-upd.pid
    ;;
  testnotice)
    toast "TV Shield test notice"
    ;;
  watch)
    echo $$ > /tmp/tvshield.pid
    while [ -f "$D/enabled" ] && [ -f "$APP/ctl.sh" ]; do
      up || down
      if [ -f "$D/agh.log" ]; then
        SZ=$(wc -c < "$D/agh.log" 2>/dev/null || echo 0)
        [ "$SZ" -ge 10485760 ] && : > "$D/agh.log"
      fi
      sleep 60
    done
    rm -f /tmp/tvshield.pid
    ;;
  boot)
    if [ "$2" = "on" ]; then
      mkdir -p "${BOOT%/*}"
      printf '#!/bin/sh\n(sleep 20; [ -f %s/enabled ] && sh %s/ctl.sh on) >/dev/null 2>&1 &\n' "$D" "$APP" > "$BOOT"
      chmod +x "$BOOT"
      echo "Start on boot is on"
    else
      rm -f "$BOOT"
      echo "Start on boot is off"
    fi
    ;;
  uninstall)
    rm -f "$D/enabled" "$D/updates" "$BOOT"
    kill_pidfile /tmp/tvshield.pid
    kill_pidfile /tmp/tvshield-upd.pid
    down
    rm -f "$ORIG" "$TMP_RESOLV" /tmp/tvshield-noticed
    echo "Cleaned up TV Shield runtime files"
    ;;
  status)
    updater
    ST_JSON=""
    if running && mounted; then
      ST_JSON=$(curl -fsS -m 3 "$API/control/status" 2>/dev/null || true)
      if printf '%s' "$ST_JSON" | grep -q '"protection_enabled":false'; then
        CUR_STATE="PAUSED"
      else
        CUR_STATE="ON"
      fi
    else
      CUR_STATE="OFF"
    fi
    printf 'STATE=%s\n' "$CUR_STATE"
    APP_VER=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$APP/../appinfo.json" 2>/dev/null | head -n 1)
    printf 'APP_VER=%s\n' "$APP_VER"
    AGH_VER=""
    if [ -n "$ST_JSON" ]; then
      AGH_VER=$(printf '%s' "$ST_JSON" | sed -n 's/.*"version": *"v\{0,1\}\([0-9A-Za-z._-]*\)".*/\1/p' | head -n 1)
    fi
    if [ -z "$AGH_VER" ]; then
      AGH_VER=$("$BIN" --version 2>/dev/null | sed -n 's/.*version v\{0,1\}\([0-9][0-9A-Za-z._-]*\).*/\1/p' | head -n 1)
    fi
    printf 'AGH_VER=%s\n' "$AGH_VER"
    if [ -x "$BOOT" ]; then printf 'BOOT=ON\n'; else printf 'BOOT=OFF\n'; fi
    if [ -f "$D/updates" ]; then printf 'UPD=ON\n'; else printf 'UPD=OFF\n'; fi
    if [ -f "$D/family" ]; then printf 'FAMILY=ON\n'; else printf 'FAMILY=OFF\n'; fi
    RULES_LINE=""
    if [ -f "$ALLOW" ]; then
      RULES_LINE=$(tr '\n' ',' < "$ALLOW" | sed 's/,$//')
    fi
    printf 'RULES=%s\n' "$RULES_LINE"
    printf 'STATS='
    curl -s -m 5 "$API/control/stats" 2>/dev/null || true
    printf '\n'
    ;;
  *)
    echo "Usage: ctl.sh on|off|pause|resume|family on|off|allow <domain>|unallow <domain>|allowlist|boot on|off|updates on|off|status|uninstall"
    exit 1
    ;;
esac
