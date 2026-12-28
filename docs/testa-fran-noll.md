# Testa receptet från noll

Checklista för att bygga en **tillfällig andra CX23** med receptet i serverrepot och spelen från
sina grenar, utan att röra den riktiga servern eller spelens hemligheter. Räkna med en timme. En
CX23 kostar några öre i timmen; ta bort den efteråt.

`<namn>` nedan är testserverns `<ip-med-bindestreck>.sslip.io`, och `<ip>` dess IPv4-adress.
Skriv dem bara i terminalen, aldrig i något repo.

## Före

- [ ] `sh verktyg/kontrollera.sh` i serverrepot slutar med "Allt i ordning."
- [ ] Grenarna i spelrepona är utcheckade lokalt: `server-i-eget-repo` i arcadesv, kille och
      ormtornet.
- [ ] Kille och Ormtornet är byggda lokalt, så att det finns något att lägga ut:
      - Kille: `npm ci && npm run bord:build` ger `dist-server/main.mjs`.
      - Ormtornet: `CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags "-s -w -X
        main.version=test1" -o ormtornet-linux .`, som i jobbet `tornvaktaren` i
        `.github/workflows/sida.yml`.

## 1. Servern

- [ ] Hetzners konsol, samma projekt: **Add Server**, Helsinki, Ubuntu 26.04, **CX23**, Public
      IPv4, din SSH-nyckel, hela `cloud-init.yaml` som *Cloud config*. Namn: `test-gemensam`.
      **Inte** `github pages server`.
- [ ] Vänta tre minuter. `ssh root@<ip>`.
- [ ] `cloud-init status --wait` visar `status: done`, utan fel i
      `/var/log/cloud-init-output.log`.
- [ ] `node --version` visar v22 eller senare. (Annars: skriv det i gemensam-server.md och
      fundera på NodeSource; reläet och Kille behöver Node 22.)
- [ ] `caddy version` visar 2.6 eller senare.
- [ ] `ufw status` visar bara 22, 80, 443 och 8661, för IPv4 och IPv6.
- [ ] `cat /etc/motd` visar `<namn>`.
- [ ] `grep -n SERVERNAMN /etc/caddy/Caddyfile` visar bara en kommentarsrad, och
      `grep -n "<namn>" /etc/caddy/Caddyfile` visar två rader: webbplatsblocket och `redir`.
- [ ] `sshd -T | grep -i passwordauthentication` visar `no`.

## 2. Caddy utan spel

Från den egna datorn:

- [ ] `curl -s https://<namn>/` svarar `Reläet för Midsommarnattens tjuv` (giltigt certifikat,
      ingen `-k`).
- [ ] `curl -sI http://<namn>/health` svarar `308` med `Location: https://<namn>/health`.
- [ ] `curl -sI http://<ip>/mac` svarar **inte** med 308 (502 nu, eftersom reläet inte finns).
- [ ] `curl -sI https://<namn>/health`, `/kille/halsa`, `/ormtornet/halsa`, `/ubatssim/halsa`,
      `/k114/halsa`, `/tornet/halsa`, `/furstbane/halsa` och `/narvaro` svarar alla `502`: vägarna finns men tjänsterna inte än.

## 3. Reläet

- [ ] `scp -r tools/relay/server root@<ip>:/root/msnt-relay` från arcadesv-grenen.
- [ ] På servern: `sh /root/msnt-relay/installera.sh`.
- [ ] `systemctl status msnt-relay msnt-relay-update.timer` visar båda aktiva.
- [ ] `curl -s https://<namn>/health` svarar `{"ok":true,…,"connections":0,…}`.
- [ ] `curl -sI http://<ip>/mac` svarar 200 över vanlig http.
- [ ] `nc -vz <ip> 8661` lyckas.
- [ ] `systemctl start msnt-relay-update.service` går igenom, och `journalctl -u msnt-relay-update`
      visar inget fel.

## 4. Kille

- [ ] `ssh-keygen -t ed25519 -N '' -C kille-test -f /tmp/kille-test` lokalt. Bara för testet.
- [ ] `scp -r deploy root@<ip>:/root/kille` från kille-grenen, och på servern
      `sh /root/kille/installera.sh "<innehållet i /tmp/kille-test.pub>"`.
- [ ] Skriptet säger att Caddy redan skickar `/kille` vidare och laddar **inte** om Caddy:
      `journalctl -u caddy` visar ingen ny `reload`.
- [ ] Lägg ut som Actions gör:
      `ssh -T -i /tmp/kille-test kille-deploy@<ip> < dist-server/main.mjs` svarar `utlagd: …`.
- [ ] `curl -s https://<namn>/kille/halsa` svarar `{"ok":true,"bord":0,…}`.
- [ ] `ssh -T -i /tmp/kille-test kille-deploy@<ip> ls < /dev/null` kör **inte** `ls` utan skriptet, som svarar att filen är tom.

## 5. Ormtornet

- [ ] Samma sak med `/tmp/ormtornet-test`, `deploy/` från ormtornet-grenen och
      `sh /root/ormtornet/installera.sh "…"`. Ingen omladdning av Caddy.
- [ ] `ssh -T -i /tmp/ormtornet-test ormtornet-deploy@<ip> < ormtornet-linux` svarar `utlagd: test1`.
- [ ] `curl -s -H 'Origin: https://thohig.github.io' https://<namn>/ormtornet/halsa` svarar
      `{"ok":true,"torn":0,…}`.
- [ ] `scp -r trafik root@<ip>:/root/trafik`, och på servern `sh /root/trafik/installera.sh`.
      Den ska inte säga "Obs" om något spel.
- [ ] `systemctl list-timers servertrafik.timer` visar trafikvakten, och
      `cat /var/lib/servertrafik/spel` har en rad för vart och ett av spelen i `TJANSTER`.
- [ ] `systemctl show -p CPUQuotaPerSecUSec msnt-relay kille-bord ormtornet` visar 1s, 1s och
      1.500000s.

## 6. caddy/installera.sh

- [ ] `scp -r caddy root@<ip>:/root/caddy`, och på servern `sh /root/caddy/installera.sh`. Den ska
      säga "redan på plats och inläst" och inte ladda om.
- [ ] Ändra en kommentar i `/root/caddy/Caddyfile` och kör igen. Den ska vänta om någon spelar,
      annars spara `Caddyfile.fore-<tid>` och ladda om. Kontrollera hälsoadresserna igen.
- [ ] Öppna ett torn eller ett bord från en lokal sida mot testservern, kör skriptet igen med en
      ny kommentar, och se att det skriver "väntar…" tills det är tomt. Avbryt med Ctrl-C.
- [ ] Skyddet mot fel namn: `cp /etc/caddy/Caddyfile /root/cf.bak`, byt `<namn>` mot
      `192-0-2-1.sslip.io` i `/etc/caddy/Caddyfile` med `sed -i`, och kör
      `sh /root/caddy/installera.sh` utan argument. Den ska avbryta med "Caddyfile har namnet …"
      utan att ladda om. Lägg tillbaka filen: `cp /root/cf.bak /etc/caddy/Caddyfile`.

## 7. Omstart

- [ ] `reboot`. Efter en minut svarar `/health`, `/kille/halsa` och `/ormtornet/halsa` igen.

## Efter

- [ ] Ta bort servern i Hetzners konsol, och dess IPv4-adress under *Primary IPs* om den blev
      kvar.
- [ ] Ta bort testnycklarna lokalt: `rm /tmp/kille-test* /tmp/ormtornet-test*`.
- [ ] Skriv upp avvikelser i gemensam-server.md, och ändra receptet innan den riktiga servern
      rörs.
