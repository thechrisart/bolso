#!/bin/bash
# Copia o site para ios/Bolso/www, com as bibliotecas locais da pasta vendor/.
set -euo pipefail
ios="$(cd "$(dirname "$0")/.." && pwd)"
repo="$(dirname "$ios")"
www="$ios/Bolso/www"

rm -rf "$www"
mkdir -p "$www/vendor"
cp "$repo/index.html" "$repo/config.js" "$repo/i18n.js" "$repo/icon.svg" "$repo/manifest.json" \
   "$repo/icon-192.png" "$repo/icon-512.png" "$repo/apple-touch-icon.png" "$www/"

cp "$repo"/vendor/*.js "$www/vendor/"

if grep -qE 'cdn\.jsdelivr\.net|cdnjs\.cloudflare\.com' "$www/index.html"; then
  echo "Ainda há referências a CDN em www/index.html" >&2
  exit 1
fi
