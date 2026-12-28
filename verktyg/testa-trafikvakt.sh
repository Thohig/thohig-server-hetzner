#!/bin/sh
# Provar trafik/servertrafik på den egna datorn, med en låtsad systemctl och låtsade räknare.
# Körs av verktyg/kontrollera.sh, eller för sig:
#
#   sh verktyg/testa-trafikvakt.sh
set -eu
cd "$(dirname "$0")/.."
VAKT="$PWD/trafik/servertrafik"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
FEL=0
fel() { echo "FEL: $*" >&2; FEL=1; }

# Låtsad systemctl: "show -p IPEgressBytes --value X" läser $T/r/X, stop och start skrivs i
# $T/logg.
cat > "$T/systemctl" << 'EOF'
#!/bin/sh
case "$1" in
  show) f="$TEST_DIR/r/$5"; if [ -f "$f" ]; then cat "$f"; else echo "[no data]"; fi ;;
  stop | start) echo "$1 $2" >> "$TEST_DIR/logg" ;;
esac
EOF
chmod +x "$T/systemctl"
mkdir -p "$T/r"
export TEST_DIR="$T" TRAFIK_DIR="$T/vakt" TRAFIK_SYSTEMCTL="$T/systemctl" TRAFIK_LOGGER=true \
  TRAFIK_FIL="$T/tx" VARNA_GB=5 STOPPA_GB=15 ALLA_GB=18
G=1000000000

kor() { # månad, serverns räknare i GB, reläets, Killes och Ormtornets räknare i GB
  echo $(($2 * G)) > "$T/tx"
  echo $(($3 * G)) > "$T/r/msnt-relay"
  echo $(($4 * G)) > "$T/r/kille-bord"
  echo $(($5 * G)) > "$T/r/ormtornet"
  : > "$T/logg"
  faketime_manad="$1" sh -c 'date() { echo "$faketime_manad"; }; . "$0"' "$VAKT"
}
summa() { awk -v t="$1" '$1 == t { print int($4 / 1000000000) }' "$T/vakt/spel"; }
stoppade() { tr '\n' ' ' < "$T/vakt/stoppade" 2> /dev/null || true; }

# 1. Första gången räknas från nu.
kor 2026-12 100 10 10 10
[ "$(cut -d' ' -f3 "$T/vakt/lage")" = 0 ] || fel "första gången ska summan vara 0"
[ ! -f "$T/vakt/varning" ] || fel "ingen varning första gången"

# 2. Under gränsen: inget händer.
kor 2026-12 104 11 12 13
[ ! -f "$T/vakt/varning" ] || fel "4 GB ska inte ge varning"
[ "$(summa ormtornet)" = 3 ] || fel "Ormtornet ska ha 3 GB, har $(summa ormtornet)"

# 3. Över varningen.
kor 2026-12 107 12 13 14
grep -q 'över 5 GB' "$T/vakt/varning" || fel "7 GB ska ge varning"
[ ! -s "$T/logg" ] || fel "ingen ska stoppas vid varning"

# 4. Över stoppgränsen: den som skickat mest (Kille) stoppas, inte de andra. Kille har startat
#    om (räknaren lägre) och har ändå mest.
kor 2026-12 116 13 8 15
[ "$(stoppade)" = "kille-bord " ] || fel "bara Kille ska vara stoppad, är: $(stoppade)"
grep -qx 'stop kille-bord' "$T/logg" || fel "Kille ska stoppas"
[ "$(summa kille-bord)" = 11 ] || fel "Kille ska ha 3 + 8 = 11 GB efter omstarten, har $(summa kille-bord)"

# 5. Nästa timme stoppas Kille igen, fortfarande bara Kille.
kor 2026-12 117 14 0 16
grep -qx 'stop kille-bord' "$T/logg" || fel "Kille ska stoppas igen"
grep -q 'stop ormtornet' "$T/logg" && fel "Ormtornet ska inte stoppas än"

# 6. Över gränsen för alla.
kor 2026-12 119 15 0 17
for S in msnt-relay kille-bord ormtornet ubatssim k114 tornet furstbane; do
  grep -qx "stop $S" "$T/logg" || fel "$S ska stoppas över ALLA_GB"
done

# 7. Ny månad: allt startas igen, summorna nollas.
kor 2027-01 120 16 0 18
for S in msnt-relay kille-bord ormtornet ubatssim k114 tornet furstbane; do
  grep -qx "start $S" "$T/logg" || fel "$S ska startas vid ny månad"
done
[ ! -f "$T/vakt/stoppade" ] || fel "stoppade ska tas bort vid ny månad"
[ "$(cut -d' ' -f3 "$T/vakt/lage")" = $((1 * G)) ] || fel "ny månad ska räkna bara det nya"

# 8. Inget spel räknar sin trafik: över stoppgränsen stoppas alla.
rm -rf "$T/vakt" "$T/r"; mkdir "$T/r"
echo 0 > "$T/tx"; : > "$T/logg"; kor 2026-12 0 0 0 0; rm -f "$T/r/"*
echo $((16 * G)) > "$T/tx"; : > "$T/logg"
faketime_manad=2026-12 sh -c 'date() { echo "$faketime_manad"; }; . "$0"' "$VAKT"
[ "$(stoppade)" = "msnt-relay kille-bord ormtornet ubatssim k114 tornet furstbane " ] || fel "utan räkning ska alla stoppas, är: $(stoppade)"

[ "$FEL" -eq 0 ] && echo "ok: trafikvakten" || { echo "Trafikvakten: något är fel; se ovan." >&2; exit 1; }
