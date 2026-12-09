#!/bin/bash
# monitorix-dark installer. Usage: ./install.sh [--dry-run] [--uninstall] [-c /etc/monitorix/monitorix.conf]
# Copies the dark page/CSS into Monitorix's base_dir and the theme snippet into its include_dir.
# Needs root to write there; run it with sudo (it does not call sudo itself).
set -euo pipefail

CONF=/etc/monitorix/monitorix.conf
DRY=0
UNINSTALL=0
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -c) CONF="$2"; shift ;;
    -h|--help) sed -n 2,4p "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -r "$CONF" ] || { echo "cannot read $CONF (use -c)" >&2; exit 1; }
# read "key = value" from the main config (first match, trailing slash stripped)
getopt() { sed -n -E "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*([^#[:space:]]+).*/\1/p" "$CONF" | head -1; }

BASE_DIR="$(getopt base_dir)"; BASE_DIR="${BASE_DIR%/}"
INCLUDE_DIR="$(getopt include_dir)"; INCLUDE_DIR="${INCLUDE_DIR%/}"
BASE_URL="$(getopt base_url)"; BASE_URL="${BASE_URL:-/monitorix}"
PORT="$(sed -n '/<httpd_builtin>/,/<\/httpd_builtin>/ s/^[[:space:]]*port[[:space:]]*=[[:space:]]*\([0-9]*\).*/\1/p' "$CONF" | head -1)"

[ -d "$BASE_DIR" ]    || { echo "base_dir '$BASE_DIR' not found" >&2; exit 1; }
[ -d "$INCLUDE_DIR" ] || { echo "include_dir '$INCLUDE_DIR' not found (needed for the theme snippet)" >&2; exit 1; }

FILES=("$BASE_DIR/dark.html" "$BASE_DIR/dark-bar.html" "$BASE_DIR/css/dark.css" "$INCLUDE_DIR/50-dark-theme.conf")

run() { if [ "$DRY" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

if [ "$UNINSTALL" = 1 ]; then
  for f in "${FILES[@]}"; do [ -e "$f" ] && run rm -v "$f"; done
else
  run install -v -m 0644 "$SRC/www/dark.html"          "$BASE_DIR/dark.html"
  run install -v -m 0644 "$SRC/www/dark-bar.html"      "$BASE_DIR/dark-bar.html"
  run install -v -m 0644 "$SRC/www/css/dark.css"       "$BASE_DIR/css/dark.css"
  run install -v -m 0644 "$SRC/conf.d/50-dark-theme.conf" "$INCLUDE_DIR/50-dark-theme.conf"
fi

# The theme snippet is only read at daemon start.
if command -v systemctl >/dev/null && systemctl cat monitorix >/dev/null 2>&1; then
  run systemctl restart monitorix
else
  echo "Restart Monitorix yourself so it re-reads $INCLUDE_DIR."
fi

if [ "$UNINSTALL" = 0 ]; then
  echo
  echo "Done. Open: http://localhost:${PORT:-8080}${BASE_URL}/dark.html"
fi
