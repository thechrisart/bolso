#!/bin/bash
# Publica o site do Bolso no VPS: https://kbtlab.net/bolso/ (Nginx em /var/www/kbtlab/bolso)
# O GitHub Pages continua publicando a branch main em https://thechrisart.github.io/bolso/
set -euo pipefail
cd "$(dirname "$0")"
VPS="root@135.148.49.15"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
cp index.html config.js i18n.js sw.js manifest.json icon.svg icon.png icon-192.png icon-512.png apple-touch-icon.png "$OUT/"
cp -R vendor "$OUT/vendor"
cp -R email "$OUT/email" # modelo do e-mail com o código de entrada (lido pelo servidor de login)
chmod 755 "$OUT" "$OUT/vendor" "$OUT/email" # a pasta temporária nasce privada; o Nginx precisa ler
chmod 644 "$OUT"/*.* "$OUT"/vendor/* "$OUT"/email/*
rsync -az --delete -e "ssh -o BatchMode=yes -o ConnectTimeout=10" "$OUT/" "$VPS:/var/www/kbtlab/bolso/"
echo "✓ Publicado: https://kbtlab.net/bolso/"
