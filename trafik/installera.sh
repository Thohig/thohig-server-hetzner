#!/bin/sh
# Installerar trafikvakten för hela servern (docs/gemensam-server.md, Trafikvakten). Körs som
# root, med servertrafik, servertrafik.service och servertrafik.timer i samma mapp som skriptet,
# och går att köra igen:
#
#   sh installera.sh
#
# Rör inte Caddy, ufw eller spelen, utom en sak första gången: trafikvakten fanns tidigare i
# Ormtornet (ormtornet-trafik). Finns den på servern tar skriptet över månadens summa från den
# och tar bort dess timer, tjänst och skript, så att bara en vakt räknar.
set -eu
cd "$(dirname "$0")"

[ "$(id -u)" -eq 0 ] || { echo "Kör som root." >&2; exit 1; }
for f in servertrafik servertrafik.service servertrafik.timer; do
  [ -f "$f" ] || { echo "$f saknas bredvid skriptet." >&2; exit 1; }
done
sh -n servertrafik

DIR=/var/lib/servertrafik
GAMMAL=/var/lib/ormtornet-trafik

# 1. Månadens summa från den gamla vakten, om den nya inte har räknat något än.
if [ ! -f "$DIR/lage" ] && [ -f "$GAMMAL/lage" ]; then
  install -d -m 755 "$DIR"
  cp "$GAMMAL/lage" "$DIR/lage"
  echo "Tog över månadens summa från ormtornet-trafik: $(cat "$DIR/lage")"
fi

# 2. Den gamla vakten bort.
if [ -f /etc/systemd/system/ormtornet-trafik.timer ] || [ -f /usr/local/bin/ormtornet-trafik ]; then
  systemctl disable --now ormtornet-trafik.timer > /dev/null 2>&1 || true
  rm -f /etc/systemd/system/ormtornet-trafik.timer /etc/systemd/system/ormtornet-trafik.service \
    /usr/local/bin/ormtornet-trafik
  echo "Tog bort ormtornet-trafik. $GAMMAL står kvar och kan tas bort för hand."
fi

# 3. Den nya vakten.
install -m 755 servertrafik /usr/local/bin/servertrafik
install -m 644 servertrafik.service /etc/systemd/system/servertrafik.service
install -m 644 servertrafik.timer /etc/systemd/system/servertrafik.timer
systemctl daemon-reload
systemctl enable --now servertrafik.timer > /dev/null
systemctl start servertrafik.service

# 4. Spelen som inte räknar sin trafik än: de behöver IPAccounting=yes i sin tjänst, från sitt
#    eget repo.
for T in msnt-relay kille-bord ormtornet ubatssim k114 tornet furstbane; do
  if systemctl cat "$T" > /dev/null 2>&1 && [ "$(systemctl show -p IPAccounting --value "$T")" != yes ]; then
    echo "Obs: $T räknar inte sin trafik (IPAccounting=yes saknas). Installera om tjänsten från spelets repo." >&2
  fi
done

echo "Klart. Läget: cat $DIR/spel; varningar: journalctl -t servertrafik"
