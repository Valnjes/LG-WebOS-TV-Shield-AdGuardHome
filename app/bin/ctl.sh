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

# Remove domains previously added by streaming mode
clear_streaming_allowlist() {
  STREAM_MARK="$D/streaming_domains.txt"
  if [ -f "$STREAM_MARK" ] && [ -f "$ALLOW" ]; then
    TMP_ALLOW=$(mktemp)
    while IFS= read -r line || [ -n "$line" ]; do
      line=$(printf '%s' "$line" | tr -d '\r')
      [ -z "$line" ] && continue
      if grep -qx "$line" "$STREAM_MARK" 2>/dev/null; then
        continue
      fi
      printf '%s\n' "$line" >> "$TMP_ALLOW"
    done < "$ALLOW"
    mv "$TMP_ALLOW" "$ALLOW"
  fi
  rm -f "$STREAM_MARK" "$D/streaming"
  sync_rules
}

running() { pidof "agh-$A" >/dev/null 2>&1; }
mounted() { grep -q " $R " /proc/mounts 2>/dev/null || grep -q "resolv.conf " /proc/mounts 2>/dev/null; }

valid_domain() {
  case "$1" in
    ''|*[![:alnum:]._-]*|.*|*.) return 1 ;;
    *.*) return 0 ;;
    *) return 1 ;;
  esac
}

dns_profile() {
  if [ -f "$D/dns_profile" ]; then
    head -n 1 "$D/dns_profile" | tr -d '\r\n '
  elif [ -f "$D/family" ]; then
    echo family
  elif [ -f "$D/upstream" ]; then
    U=$(head -n 1 "$D/upstream" | tr -d '\r\n ')
    case "$U" in
      *cloudflare*) echo cloudflare ;;
      *family.adguard*) echo family ;;
      *adguard*) echo adguard ;;
      *) echo custom ;;
    esac
  else
    echo quad9
  fi
}

upstream_json() {
  case "$(dns_profile)" in
    family)
      printf '{"upstream_dns":["https://family.adguard-dns.com/dns-query"],"bootstrap_dns":["94.140.14.15","94.140.15.16"],"fallback_dns":["94.140.15.16"]}'
      ;;
    adguard)
      printf '{"upstream_dns":["https://dns.adguard-dns.com/dns-query"],"bootstrap_dns":["94.140.14.14","94.140.15.15"],"fallback_dns":["94.140.15.15"]}'
      ;;
    cloudflare)
      printf '{"upstream_dns":["https://cloudflare-dns.com/dns-query"],"bootstrap_dns":["1.1.1.1","1.0.0.1"],"fallback_dns":["1.1.1.1"]}'
      ;;
    custom)
      U=$(head -n 1 "$D/upstream" | tr -d '\r\n ')
      printf '{"upstream_dns":["%s"],"bootstrap_dns":["9.9.9.10","1.1.1.1"],"fallback_dns":["9.9.9.10"]}' "$U"
      ;;
    *)
      printf '{"upstream_dns":["https://dns10.quad9.net/dns-query"],"bootstrap_dns":["9.9.9.10","149.112.112.10"],"fallback_dns":["9.9.9.10"]}'
      ;;
  esac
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
  # avoid bind races: clear stale daemon if pidfile/process is half-dead
  if running; then
    if ! curl -fsS -m 2 "$API/control/status" >/dev/null 2>&1; then
      for p in $(pidof "agh-$A" 2>/dev/null); do kill "$p" 2>/dev/null; done
      sleep 1
      for p in $(pidof "agh-$A" 2>/dev/null); do kill -9 "$p" 2>/dev/null; done
      sleep 1
    fi
  fi
  if ! running; then
    nohup "$BIN" -c "$D/agh.yaml" -w "$D" --no-check-update >"$D/agh.log" 2>&1 &
  fi
  i=0
  until curl -fsS -m 2 "$API/control/status" >/dev/null 2>&1; do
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
      echo "Protection is on"; echo "$(date +%Y-%m-%dT%H:%M:%S) started ok" >> "$D/boot.log"; tail -n 20 "$D/boot.log" > "$D/boot.log.tmp" 2>/dev/null; mv "$D/boot.log.tmp" "$D/boot.log" 2>/dev/null || true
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
    # $2 = minutes (5,15,60) or 0 = until manual resume (24h max for AGH)
    MINS=${2:-5}
    case "$MINS" in
      5|15|60|0) ;;
      *) MINS=5 ;;
    esac
    if [ "$MINS" = "0" ]; then
      MS=86400000
      LABEL="until you resume"
    else
      MS=$((MINS * 60000))
      LABEL="$MINS minutes"
    fi
    if running && mounted; then
      BODY=$(printf '{"enabled":false,"duration":%s}' "$MS")
      if curl -fsS -m 5 -X POST "$API/control/protection" \
        -H "Content-Type: application/json" \
        -d "$BODY" >/dev/null 2>&1; then
        END=$(( $(date +%s) + (MS/1000) ))
        echo "$END" > "$D/pause_until"
        echo "$MINS" > "$D/pause_mins"
        echo "Protection paused for $LABEL"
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
        clear_streaming_allowlist
        rm -f "$D/pause_until" "$D/pause_mins"
        echo "Protection resumed"
      else
        echo "Could not resume protection"
      fi
    else
      echo "Protection is not running"
    fi
    ;;
  family)
    # Legacy: map to dns profile family / quad9
    if [ "$2" = "on" ]; then
      echo family > "$D/dns_profile"
      touch "$D/family"
      rm -f "$D/upstream"
      apply_upstream
      echo "DNS: AdGuard Family (ads + adult)"
    else
      echo quad9 > "$D/dns_profile"
      rm -f "$D/family" "$D/upstream"
      apply_upstream
      echo "DNS: Quad9"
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

  health)
    OK=1
    MSG=""
    if running; then MSG="$MSG daemon=ok"; else MSG="$MSG daemon=down"; OK=0; fi
    if mounted; then MSG="$MSG dns_mount=ok"; else MSG="$MSG dns_mount=missing"; OK=0; fi
    if curl -fsS -m 3 "$API/control/status" >/dev/null 2>&1; then
      MSG="$MSG api=ok"
    else
      MSG="$MSG api=down"; OK=0
    fi
    # quick DNS check via AGH if up
    if curl -fsS -m 3 "$API/control/status" >/dev/null 2>&1; then
      MSG="$MSG flash=ram_cache_logs_off"
    fi
    if [ -f "$D/boot.log" ]; then
      LAST=$(tail -n 1 "$D/boot.log" 2>/dev/null)
      MSG="$MSG boot_log=$LAST"
    fi
    if [ "$OK" = 1 ]; then echo "HEALTH=OK $MSG"; else echo "HEALTH=FAIL $MSG"; fi
    ;;
  queries)
    # last querylog entries (JSON array or empty)
    curl -fsS -m 4 "$API/control/querylog?limit=10&offset=0" 2>/dev/null || echo '{"data":[]}'
    ;;
  streaming)
    # Temporary streaming mode: pause protection 30m + seed common CDN allowlist
    STREAM_DOMS="akamaiedge.net akamaihd.net cloudfront.net nflxvideo.net googlevideo.com ytimg.com amazonaws.com media-amazon.com hulu.com disney-plus.net t-cdn.net"
    STREAM_MARK="$D/streaming_domains.txt"
    if [ "$2" = "on" ]; then
      touch "$D/streaming"
      : > "$STREAM_MARK"
      touch "$ALLOW"
      for d in $STREAM_DOMS; do
        if grep -qx "$d" "$ALLOW" 2>/dev/null; then
          continue
        fi
        printf '%s\n' "$d" >> "$ALLOW"
        printf '%s\n' "$d" >> "$STREAM_MARK"
      done
      sync_rules
      # pause 30 minutes (inline, avoid recursive shell path issues)
      BODY=$(printf '{"enabled":false,"duration":%s}' 1800000)
      if running && mounted; then
        curl -fsS -m 5 -X POST "$API/control/protection" \
          -H "Content-Type: application/json" \
          -d "$BODY" >/dev/null 2>&1 || true
        END=$(( $(date +%s) + 1800 ))
        echo "$END" > "$D/pause_until"
        echo "30" > "$D/pause_mins"
      fi
      echo "Streaming mode on (30m pause + CDN allowlist)"
    else
      clear_streaming_allowlist
      if running && mounted; then
        curl -fsS -m 5 -X POST "$API/control/protection" \
          -H "Content-Type: application/json" \
          -d '{"enabled":true}' >/dev/null 2>&1 || true
      fi
      rm -f "$D/pause_until" "$D/pause_mins"
      echo "Streaming mode off (CDN allowlist removed, protection resumed)"
    fi
    ;;
  upstream)
    # $2 = quad9|cloudflare|adguard|family|custom  $3 = custom DoH URL if custom
    case "$2" in
      family)
        echo family > "$D/dns_profile"
        touch "$D/family"
        rm -f "$D/upstream"
        LABEL="AdGuard Family (ads + adult)"
        ;;
      adguard)
        echo adguard > "$D/dns_profile"
        rm -f "$D/family"
        echo "https://dns.adguard-dns.com/dns-query" > "$D/upstream"
        LABEL="AdGuard DNS (ads + trackers)"
        ;;
      cloudflare)
        echo cloudflare > "$D/dns_profile"
        rm -f "$D/family"
        echo "https://cloudflare-dns.com/dns-query" > "$D/upstream"
        LABEL="Cloudflare"
        ;;
      custom)
        if [ -z "$3" ]; then echo "Need URL"; exit 1; fi
        echo custom > "$D/dns_profile"
        rm -f "$D/family"
        echo "$3" > "$D/upstream"
        LABEL="Custom"
        ;;
      *)
        echo quad9 > "$D/dns_profile"
        rm -f "$D/family" "$D/upstream"
        LABEL="Quad9"
        ;;
    esac
    apply_upstream
    echo "DNS: $LABEL"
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
    # FAMILY kept for older UI; mirrors dns profile
    PROF=$(dns_profile)
    if [ "$PROF" = "family" ]; then printf 'FAMILY=ON\n'; else printf 'FAMILY=OFF\n'; fi
    if [ -f "$D/streaming" ]; then printf 'STREAM=ON\n'; else printf 'STREAM=OFF\n'; fi
    if [ -f "$D/pause_until" ]; then printf 'PAUSE_UNTIL=%s\n' "$(cat "$D/pause_until")"; else printf 'PAUSE_UNTIL=\n'; fi
    if [ -f "$D/pause_mins" ]; then printf 'PAUSE_MINS=%s\n' "$(cat "$D/pause_mins")"; else printf 'PAUSE_MINS=\n'; fi
    printf 'UPSTREAM=%s\n' "$PROF"
    if [ -f "$D/boot.log" ]; then printf 'LASTBOOT=%s\n' "$(tail -n 1 "$D/boot.log" | tr '\n' ' ')"; else printf 'LASTBOOT=\n'; fi
    # flash safety note always
    printf 'FLASH=RAM cache · query log not written to disk\n'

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
    echo "Usage: ctl.sh on|off|pause [mins]|resume|family on|off|allow <domain>|unallow <domain>|allowlist|boot on|off|updates on|off|status|health|queries|streaming on|off|upstream <name> [url]|uninstall"
    exit 1
    ;;
esac
