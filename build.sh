#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
APP_ID="org.tvshield.webos"
OUT_DIR="${OUT_DIR:-$ROOT/out}"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/tvshield-build.XXXXXX")
trap 'rm -rf "$WORK"' EXIT HUP INT TERM

command -v ares-package >/dev/null 2>&1 || {
  echo "ERROR: ares-package not found. Install @webos-tools/cli first." >&2
  exit 127
}
command -v curl >/dev/null 2>&1 || { echo "ERROR: curl is required to fetch AdGuard Home binaries." >&2; exit 127; }
command -v tar >/dev/null 2>&1 || { echo "ERROR: tar is required." >&2; exit 127; }
[ -f "$ROOT/app/appinfo.json" ] || { echo "ERROR: app/appinfo.json missing" >&2; exit 1; }
[ -x "$ROOT/app/bin/ctl.sh" ] || chmod +x "$ROOT/app/bin/ctl.sh"

VER=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$ROOT/app/appinfo.json" | head -n 1)
[ -n "$VER" ] || { echo "ERROR: Could not read version from app/appinfo.json" >&2; exit 1; }

STAGE="$WORK/package"
mkdir -p "$STAGE/pkg" "$OUT_DIR"
cp -R "$ROOT/app" "$STAGE/app"

# Generate packageinfo.json in temporary staging so no pkg/ folder is needed in source.
cat > "$STAGE/pkg/packageinfo.json" <<PKGINFO
{
  "id": "$APP_ID",
  "version": "$VER",
  "app": "$APP_ID"
}
PKGINFO

# Keep large third-party executables out of the source tree and source ZIP.
# The IPK still contains both supported architectures for offline first start.
for arch in arm64 armv7; do
  archive="$WORK/AdGuardHome_linux_$arch.tar.gz"
  extract="$WORK/$arch"
  mkdir -p "$extract"
  url="https://github.com/AdguardTeam/AdGuardHome/releases/latest/download/AdGuardHome_linux_$arch.tar.gz"
  echo "Downloading latest AdGuard Home binary for $arch..."
  curl -fL --retry 3 --connect-timeout 20 --max-time 600 "$url" -o "$archive"
  if ! tar -tzf "$archive" 2>/dev/null | grep -Eq '^(\./)?AdGuardHome/AdGuardHome$'; then
    echo "ERROR: AdGuard Home $arch archive layout is unexpected" >&2
    exit 1
  fi
  tar -xzf "$archive" -C "$extract"
  binary="$extract/AdGuardHome/AdGuardHome"
  [ -s "$binary" ] || { echo "ERROR: AdGuard Home $arch executable missing from release archive" >&2; exit 1; }
  chmod 755 "$binary"
  install -m 755 "$binary" "$STAGE/app/bin/agh-$arch"
done

# Pass generated PKG_DIR explicitly so packageinfo.json is emitted at
# usr/palm/packages/$APP_ID/packageinfo.json in the IPK data archive.
ares-package --no-minify "$STAGE/app" "$STAGE/pkg" -o "$OUT_DIR"

# Normalize IPK timestamps, GNU tar format, gzip header, and ar flags for webOS 4.x compatibility.
if command -v python3 >/dev/null 2>&1 && command -v ar >/dev/null 2>&1 && command -v gzip >/dev/null 2>&1; then
  IPK_PATH="$OUT_DIR/${APP_ID}_${VER}_all.ipk"
  if [ -f "$IPK_PATH" ]; then
    python3 - "$IPK_PATH" "$APP_ID" "$VER" <<'PY'
import io, os, subprocess, sys, tarfile, tempfile

ipk_path, app_id, ver = sys.argv[1], sys.argv[2], sys.argv[3]
SAFE_MTIME = 1735689600  # 2025-01-01 00:00:00 UTC

with tempfile.TemporaryDirectory() as td:
    src_dir = os.path.join(td, "src")
    out_dir = os.path.join(td, "out")
    os.makedirs(src_dir); os.makedirs(out_dir)
    subprocess.check_call(["ar", "x", os.path.abspath(ipk_path)], cwd=src_dir)

    with open(os.path.join(out_dir, "debian-binary"), "wb") as f:
        f.write(b"2.0\n")
    os.utime(os.path.join(out_dir, "debian-binary"), (SAFE_MTIME, SAFE_MTIME))

    for name in ("control.tar.gz", "data.tar.gz"):
        in_gz = os.path.join(src_dir, name)
        tmp_tar = os.path.join(td, name.replace(".gz", ""))
        out_gz = os.path.join(out_dir, name)
        with tarfile.open(in_gz, "r:gz") as rtf, tarfile.open(tmp_tar, "w", format=tarfile.GNU_FORMAT) as wtf:
            for m in rtf.getmembers():
                nm = m.name.lstrip("./")
                if not nm:
                    continue
                if name == "data.tar.gz" and nm.startswith("media/developer/apps/usr/palm/"):
                    nm = nm[len("media/developer/apps/"):]
                data = rtf.extractfile(m).read() if m.isfile() else None
                if name == "control.tar.gz" and nm == "control" and data is not None:
                    txt = data.decode("utf-8", "replace").replace("WebOS-Package-Format-Version:", "webOS-Package-Format-Version:")
                    if "webOS-Package-Format-Version:" not in txt:
                        txt = txt.rstrip() + "\nwebOS-Package-Format-Version: 2\n"
                    if "webOS-Packager-Version:" not in txt:
                        txt = txt.rstrip() + "\nwebOS-Packager-Version: 1.0.0\n"
                    data = (txt.rstrip() + "\n").encode("utf-8")
                ti = tarfile.TarInfo(name=nm)
                ti.uid = 0; ti.gid = 0; ti.uname = ""; ti.gname = ""; ti.mtime = SAFE_MTIME
                if m.isdir():
                    ti.type = tarfile.DIRTYPE; ti.mode = 0o755
                    wtf.addfile(ti)
                elif m.issym():
                    ti.type = tarfile.SYMTYPE; ti.linkname = m.linkname; ti.mode = 0o777
                    wtf.addfile(ti)
                elif m.isfile() and data is not None:
                    ti.type = tarfile.REGTYPE
                    ti.size = len(data)
                    ti.mode = 0o755 if (m.mode & 0o111 or nm.endswith(("/ctl.sh", "/agh-arm64", "/agh-armv7"))) else 0o644
                    wtf.addfile(ti, io.BytesIO(data))
        with open(tmp_tar, "rb") as tf, open(out_gz, "wb") as gz:
            subprocess.check_call(["gzip", "-n", "-6", "-c"], stdin=tf, stdout=gz)
        os.utime(out_gz, (SAFE_MTIME, SAFE_MTIME))

    rebuilt = os.path.join(td, "rebuilt.ipk")
    subprocess.check_call(["ar", "rcU", rebuilt, "debian-binary", "control.tar.gz", "data.tar.gz"], cwd=out_dir)
    os.replace(rebuilt, ipk_path)
PY
  fi
fi

echo "Built package in $OUT_DIR"
