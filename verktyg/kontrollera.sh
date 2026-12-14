#!/bin/sh
# Kontrollerar repot innan något läggs på en server. Körs på den egna datorn:
#
#   sh verktyg/kontrollera.sh
#
# 1. Caddyfile i cloud-init.yaml (Caddyfile.mall) är likadan som caddy/Caddyfile.
# 2. cloud-init.yaml är giltig YAML, om ruby eller python3 med yaml finns.
# 3. Skripten går att läsa för sh, och trafikvakten klarar sitt test (verktyg/testa-trafikvakt.sh).
# 4. caddy/Caddyfile går igenom caddy validate, om caddy finns.
# 5. Inget som ser ut som en IP-adress, en privat nyckel eller ett sslip.io-namn med siffror
#    står i repot.
set -eu
cd "$(dirname "$0")/.."
FEL=0
fel() { echo "FEL: $*" >&2; FEL=1; }
ok() { echo "ok: $*"; }

# 1. Kopian i cloud-init.yaml: raderna efter "content: |" under Caddyfile.mall, så länge de är
#    tomma eller indragna sex steg.
KOPIA=$(mktemp)
trap 'rm -f "$KOPIA" "$KOPIA.namn"' EXIT
awk '
  /^  - path: \/etc\/caddy\/Caddyfile\.mall$/ { hittad = 1; next }
  hittad == 1 && /^    content: \|$/ { inne = 1; hittad = 2; next }
  inne && /^$/ { tomma++; next }
  inne && /^      / { while (tomma > 0) { print ""; tomma-- } print substr($0, 7); next }
  inne { exit }
' cloud-init.yaml > "$KOPIA"
if cmp -s "$KOPIA" caddy/Caddyfile; then
  ok "Caddyfile i cloud-init.yaml är likadan som caddy/Caddyfile"
else
  fel "Caddyfile i cloud-init.yaml skiljer sig från caddy/Caddyfile:"
  diff caddy/Caddyfile "$KOPIA" >&2 || true
fi

# 2. YAML.
if command -v ruby > /dev/null 2>&1; then
  if ruby -ryaml -e 'YAML.load_file("cloud-init.yaml")' > /dev/null 2>&1; then
    ok "cloud-init.yaml är giltig YAML (ruby)"
  else
    fel "cloud-init.yaml är inte giltig YAML"
  fi
elif command -v python3 > /dev/null 2>&1 && python3 -c 'import yaml' > /dev/null 2>&1; then
  if python3 -c 'import yaml; yaml.safe_load(open("cloud-init.yaml"))' > /dev/null 2>&1; then
    ok "cloud-init.yaml är giltig YAML (python3)"
  else
    fel "cloud-init.yaml är inte giltig YAML"
  fi
else
  echo "hoppar över: ingen ruby eller python3 med yaml för att läsa cloud-init.yaml"
fi
head -n 1 cloud-init.yaml | grep -qx '#cloud-config' || fel "cloud-init.yaml börjar inte med #cloud-config"

# 3. Skripten.
for f in caddy/installera.sh trafik/servertrafik trafik/installera.sh verktyg/kontrollera.sh \
  verktyg/testa-trafikvakt.sh; do
  if sh -n "$f"; then ok "sh -n $f"; else fel "sh -n $f"; fi
done
sh verktyg/testa-trafikvakt.sh || fel "verktyg/testa-trafikvakt.sh"

# 4. Caddy, med ett påhittat namn i stället för SERVERNAMN.
if command -v caddy > /dev/null 2>&1; then
  sed '/^[[:space:]]*#/!s/SERVERNAMN/192-0-2-1.sslip.io/g' caddy/Caddyfile > "$KOPIA.namn"
  if caddy validate --config "$KOPIA.namn" --adapter caddyfile > /dev/null 2>&1; then
    ok "caddy validate"
  else
    fel "caddy validate"
    caddy validate --config "$KOPIA.namn" --adapter caddyfile >&2 || true
  fi
else
  echo "hoppar över: caddy finns inte här (kontrolleras på servern av caddy/installera.sh)"
fi

# 5. Hemligheter och adresser. Exempeladressen 192.0.2.x (RFC 5737) och 127.0.0.1 är tillåtna.
if git ls-files > /dev/null 2>&1; then FILER=$(git ls-files); else FILER=$(find . -type f -not -path './.git/*'); fi
TRAFF=$(printf '%s\n' $FILER | grep -v '^verktyg/kontrollera.sh$' | xargs grep -nE \
  -e '([0-9]{1,3}\.){3}[0-9]{1,3}' \
  -e '[0-9]{1,3}(-[0-9]{1,3}){3}\.sslip\.io' \
  -e 'PRIVATE KEY' \
  -e 'ssh-(ed25519|rsa) AAAA' 2> /dev/null \
  | grep -vE '127\.0\.0\.1|169\.254\.169\.254|192[.-]0[.-]2[.-][0-9]+|0\.0\.0\.0' || true)
if [ -n "$TRAFF" ]; then
  fel "något som ser ut som en adress eller en nyckel:"
  printf '%s\n' "$TRAFF" >&2
else
  ok "inga adresser eller nycklar i repot"
fi

[ "$FEL" -eq 0 ] && echo "Allt i ordning." || { echo "Något är fel; se ovan." >&2; exit 1; }
