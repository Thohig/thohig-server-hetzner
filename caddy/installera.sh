#!/bin/sh
# Lägger caddy/Caddyfile på servern och laddar om Caddy, men bara när ingen spelar. Körs som
# root, med Caddyfile i samma mapp som skriptet, och går att köra igen:
#
#   sh installera.sh                   namnet tas från serverns IPv4-adress
#   sh installera.sh <namn>.sslip.io   namnet anges, till exempel på en testserver
#
# Steg: skriv den nya filen med serverns namn, kontrollera den med caddy validate, och gör
# ingenting om den redan är på plats och inläst. Annars spara den gamla som
# Caddyfile.fore-<tid>, vänta tills reläet, Kille, Ormtornet, Ubåtssim och K-114 alla visar att ingen spelar, och
# ladda om. Går det inte läggs den gamla tillbaka. docs/byta-caddyfile.md.
#
# Miljövariabler: CADDY_VANTA_MIN (120) och CADDY_VANTA_SEK (30) för väntan, CADDY_ADMIN
# (http://127.0.0.1:2019), och RELA_HALSA, KILLE_HALSA, ORMTORNET_HALSA, UBATSSIM_HALSA och K114_HALSA
# för hälsoadresserna.
set -eu
cd "$(dirname "$0")"

[ "$(id -u)" -eq 0 ] || { echo "Kör som root." >&2; exit 1; }
command -v caddy > /dev/null || { echo "Caddy saknas." >&2; exit 1; }
command -v curl > /dev/null || { echo "curl saknas." >&2; exit 1; }
[ -f Caddyfile ] || { echo "Caddyfile saknas bredvid skriptet." >&2; exit 1; }

CF=/etc/caddy/Caddyfile
ADMIN="${CADDY_ADMIN:-http://127.0.0.1:2019}"

# 1. Namnet. Står ett annat sslip.io-namn i den nuvarande filen avbryts skriptet, om inte namnet
#    angavs: då har IP-adressen ändrats, och alla spelens adresshemligheter med den.
NAME="${1:-}"
if [ -z "$NAME" ]; then
  IP=$(curl -fsS -m 3 http://169.254.169.254/hetzner/v1/metadata/public-ipv4 2> /dev/null || hostname -I | cut -d' ' -f1)
  NAME=$(echo "$IP" | tr . -).sslip.io
  NU=$(awk '/^[^#[:space:]][^[:space:]]* \{$/ && $0 !~ /^http:/ { print $1; exit }' "$CF" 2> /dev/null || true)
  if [ -n "$NU" ] && [ "$NU" != "$NAME" ]; then
    echo "Caddyfile har namnet $NU, men serverns adress ger $NAME." >&2
    echo "Ange namnet som argument om det är rätt: sh installera.sh $NAME" >&2
    exit 1
  fi
fi
case "$NAME" in
  *[!a-z0-9.-]* | "" | *SERVERNAMN*) echo "Konstigt namn: $NAME" >&2; exit 1 ;;
esac

# 2. Den nya filen, kontrollerad.
NY=$(mktemp /etc/caddy/Caddyfile.ny.XXXXXX)
trap 'rm -f "$NY"' EXIT
sed "/^[[:space:]]*#/!s/SERVERNAMN/$NAME/g" Caddyfile > "$NY"
chmod 644 "$NY"
if ! caddy validate --config "$NY" --adapter caddyfile > /dev/null 2>&1; then
  echo "Den nya Caddyfile går inte igenom caddy validate. Inget är ändrat:" >&2
  caddy validate --config "$NY" --adapter caddyfile >&2 || true
  exit 1
fi

# 3. Redan på plats och inläst? Inläst betyder att Caddys admin-API har alla portarna.
inlast() {
  C=$(curl -fsS -m 3 "$ADMIN/config/" 2> /dev/null || true)
  for p in 8660 8787 8790 8800 8801 8802 8803 8804; do
    printf '%s' "$C" | grep -q "127.0.0.1:$p" || return 1
  done
  return 0
}
if cmp -s "$NY" "$CF" && inlast; then
  echo "Caddyfile är redan på plats och inläst. Ingen omladdning."
  exit 0
fi

# 4. Vänta tills ingen spelar. Den som inte svarar alls har ingen som spelar.
tyst() {
  R=$(curl -fsS -m 3 "${RELA_HALSA:-http://127.0.0.1:8660/health}" 2> /dev/null || true)
  if [ -n "$R" ] && ! printf '%s' "$R" | grep -q '"connections":0[,}]'; then return 1; fi
  K=$(curl -fsS -m 3 "${KILLE_HALSA:-http://127.0.0.1:8787/kille/halsa}" 2> /dev/null || true)
  if [ -n "$K" ] && ! printf '%s' "$K" | grep -q '"bord":0[,}]'; then return 1; fi
  O=$(curl -fsS -m 3 -H 'Origin: https://thohig.github.io' "${ORMTORNET_HALSA:-http://127.0.0.1:8790/ormtornet/halsa}" 2> /dev/null || true)
  if [ -n "$O" ] && ! printf '%s' "$O" | grep -q '"torn":0[,}]'; then return 1; fi
  # Ubåtssim: "rum" är spelarnas ubåtar (botarna räknas inte).
  U=$(curl -fsS -m 3 "${UBATSSIM_HALSA:-http://127.0.0.1:8801/ubatssim/halsa}" 2> /dev/null || true)
  if [ -n "$U" ] && ! printf '%s' "$U" | grep -q '"rum":0[,}]'; then return 1; fi
  # K-114: "alla_rum" räknar också rum där starpom väntar på en kapten som tappat anslutningen.
  P=$(curl -fsS -m 3 "${K114_HALSA:-http://127.0.0.1:8802/k114/halsa}" 2> /dev/null || true)
  if [ -n "$P" ] && ! printf '%s' "$P" | grep -Eq '"alla_rum": ?0[,}]'; then return 1; fi
  # Tornet: huset lever ändå vidare, men de inne och i kön tappar förbindelsen.
  N=$(curl -fsS -m 3 "${TORNET_HALSA:-http://127.0.0.1:8803/tornet/halsa}" 2> /dev/null || true)
  if [ -n "$N" ] && ! { printf '%s' "$N" | grep -q '"spelare":0[,}]' && printf '%s' "$N" | grep -q '"kö":0[,}]'; }; then return 1; fi
  # Furstbane: partierna sparas, men de anslutna tappar förbindelsen.
  F=$(curl -fsS -m 3 "${FURSTBANE_HALSA:-http://127.0.0.1:8804/furstbane/halsa}" 2> /dev/null || true)
  if [ -n "$F" ] && ! printf '%s' "$F" | grep -Eq '"spelare": ?0[,}]'; then return 1; fi
  return 0
}
MAX_MIN="${CADDY_VANTA_MIN:-120}"
SLUT=$(( $(date +%s) + MAX_MIN * 60 ))
until tyst; do
  if [ "$(date +%s)" -ge "$SLUT" ]; then
    echo "Någon spelar fortfarande efter $MAX_MIN minuter. Inget är ändrat; kör skriptet igen senare." >&2
    exit 2
  fi
  echo "Någon spelar på reläet, hos Kille, i ett torn, i Ubåtssim, i K-114, i Tornet eller i Furstbane; väntar…"
  sleep "${CADDY_VANTA_SEK:-30}"
done

# 5. Byt och ladda om. Misslyckas omladdningen läggs den gamla filen tillbaka.
GAMMAL=""
if [ -f "$CF" ]; then
  GAMMAL="$CF.fore-$(date +%Y%m%d-%H%M%S)"
  cp -p "$CF" "$GAMMAL"
fi
mv "$NY" "$CF"
if ! systemctl reload caddy; then
  echo "Omladdningen misslyckades." >&2
  if [ -n "$GAMMAL" ]; then
    cp -p "$GAMMAL" "$CF"
    systemctl reload caddy || true
    echo "Den gamla Caddyfile är tillbaka ($GAMMAL)." >&2
  fi
  exit 1
fi

# 6. Filerna som spelen förut importerade behövs inte längre.
for f in /etc/caddy/kille.caddy /etc/caddy/ormtornet.caddy; do
  if [ -f "$f" ] && ! grep -q "import $f" "$CF"; then
    mv "$f" "$f.oanvand"
    echo "Flyttade undan $f (inte längre importerad)."
  fi
done

echo "Klart. Caddy har laddats om med $CF${GAMMAL:+; den förra ligger i $GAMMAL}."
