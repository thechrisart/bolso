#!/bin/bash
# Liga o "Entrar com Google" no servidor de login do VPS.
# Pede o ID do cliente e a chave secreta do Google sem mostrar a chave na tela nem guardar no histórico.
set -euo pipefail
VPS="root@135.148.49.15"

# Jeito 1: ./configurar-google.sh caminho/do/client_secret.json   Jeito 2: sem argumento, pergunta.
JSON="${1:-}"
if [ -n "$JSON" ] && [ -f "$JSON" ]; then
  ID="$(python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print((d.get("web") or d.get("installed"))["client_id"])' "$JSON")"
  SECRET="$(python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print((d.get("web") or d.get("installed")).get("client_secret",""))' "$JSON")"
  echo "Usando $(basename "$JSON")"
  python3 -c 'import json,sys;w=json.load(open(sys.argv[1])).get("web",{});sys.exit(0 if "https://kbtlab.net/supabase/auth/v1/callback" in w.get("redirect_uris",[]) else 1)' "$JSON" \
    || { echo "Este arquivo não é do cliente do Bolso: falta o redirecionamento https://kbtlab.net/supabase/auth/v1/callback" >&2; exit 1; }
else
  read -r -p "ID do cliente do Google (termina em .apps.googleusercontent.com): " ID
  read -r -s -p "Chave secreta do cliente (não aparece enquanto digita): " SECRET; echo
fi
[[ "$ID" == *.apps.googleusercontent.com ]] || { echo "O ID precisa terminar em .apps.googleusercontent.com" >&2; exit 1; }
[ -n "$SECRET" ] || { echo "Faltou a chave secreta." >&2; exit 1; }

# Os valores vão pela entrada padrão do ssh, antes do script remoto: não aparecem na linha de comando.
{ printf '%s\n%s\n' "$ID" "$SECRET"; cat <<'REMOTO'
set -euo pipefail
cd /opt/supabase
python3 - <<'PY'
import os, re
vals = {"GOOGLE_ENABLED": "true", "GOOGLE_CLIENT_ID": os.environ["ID"], "GOOGLE_SECRET": os.environ["SECRET"]}
p = ".env"; s = open(p).read()
for k, v in vals.items():
    line = f"{k}={v}"
    if re.search(rf"^{k}=", s, re.M): s = re.sub(rf"^{k}=.*$", lambda m: line, s, flags=re.M)
    else: s = s.rstrip("\n") + "\n" + line + "\n"
open(p, "w").write(s)
PY
docker compose -f docker-compose.yml -f docker-compose.timocrew.yml up -d auth >/dev/null 2>&1
sleep 8
curl -s https://kbtlab.net/supabase/auth/v1/settings -H "apikey: $(grep ^ANON_KEY= .env | cut -d= -f2)" | grep -o '"google":[a-z]*'
REMOTO
} | ssh -o BatchMode=yes "$VPS" 'read -r ID; read -r SECRET; export ID SECRET; bash -s'
echo "Pronto. Se apareceu \"google\":true, o botão Entrar com Google já funciona."
