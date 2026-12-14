# Byta Caddyfile på den riktiga servern

Checklista för **den enda omladdningen** av Caddy som flyttningen till serverrepot kräver: den
gamla Caddyfile (reläets block från arcadesv, plus `import`-raderna för Kille och Ormtornet) byts
mot `caddy/Caddyfile` från serverrepot. Omladdningen bryter alla WebSocket-förbindelser genom
Caddy i alla tre spelen, så den görs **bara när ingen spelar**. Macarna går direkt till 8661 och
märker inget.

Samma checklista gäller för varje senare ändring av `caddy/Caddyfile`.

Inget annat på servern ändras: Node, `ufw`, reläet och dess timer, Kille och Ormtornet står kvar
som de är. Reläet behöver inte installeras om med `tools/relay/server/installera.sh`; filerna
från den gamla `cloud-init.yaml` är likadana.

## Före

- [ ] [testa-fran-noll.md](testa-fran-noll.md) är genomgången på en tillfällig server, utan
      avvikelser som inte är rättade.
- [ ] `sh verktyg/kontrollera.sh` i serverrepot slutar med "Allt i ordning."
- [ ] Grenarna `server-i-eget-repo` i kille och ormtornet är granskade och klara att läggas in i
      `main` direkt efteråt. (Den gamla `installera.sh` skulle annars lägga tillbaka sin
      `import`-rad om någon körde den igen.)
- [ ] **Läs bara** hur servern ser ut nu, och spara en kopia lokalt utanför alla repon:
      `ssh root@<ip> cat /etc/caddy/Caddyfile > ~/Caddyfile-fore-bytet`. Kontrollera att den
      har just de här delarna och inget annat:
      - webbplatsblocket för `<ip-med-bindestreck>.sslip.io` med `import /etc/caddy/kille.caddy`,
        `import /etc/caddy/ormtornet.caddy`, `handle /net`, `handle /health`, `handle /mac*` och
        `respond "Reläet för Midsommarnattens tjuv" 200`;
      - blocket `http://` med `handle /mac*` och `redir https://…{uri} 308`.

      Står något annat där: stanna, och lägg in det i `caddy/Caddyfile` först.
- [ ] `ssh root@<ip> cat /etc/caddy/kille.caddy /etc/caddy/ormtornet.caddy` visar bara
      `handle /kille*` till 8787 och `handle /ormtornet*` till 8790.
- [ ] Välj en tid när ingen brukar spela, till exempel sent på kvällen. Kontrollera utifrån:
      - `curl -s https://<namn>/health` visar `"connections":0`
      - `curl -s https://<namn>/kille/halsa` visar `"bord":0`
      - `curl -s -H 'Origin: https://thohig.github.io' https://<namn>/ormtornet/halsa` visar
        `"torn":0`

      `"bord"` räknar Killes bord i minnet, också de som ingen sitter vid just nu. Visar den inte
      0 får skriptet vänta tills borden har stängts.

## Bytet

- [ ] `scp -r caddy root@<ip>:/root/caddy` från serverrepot.
- [ ] `ssh root@<ip>`, och där `sh /root/caddy/installera.sh`. Ange inget namn: skriptet tar det
      från serverns adress och avbryter om det inte stämmer med det som står i Caddyfile nu.
- [ ] Skriptet:
      1. kontrollerar den nya filen med `caddy validate` (inget ändras om den inte går igenom);
      2. väntar tills alla tre hälsoadresserna visar att ingen spelar, högst 120 minuter
         (`CADDY_VANTA_MIN`), och ändrar ingenting om tiden går ut (kod 2: kör igen senare);
      3. sparar den gamla filen som `/etc/caddy/Caddyfile.fore-<tid>`, lägger den nya på plats
         och laddar om, och lägger tillbaka den gamla om omladdningen misslyckas;
      4. flyttar `kille.caddy` och `ormtornet.caddy` till `*.oanvand`.
- [ ] Skriptet slutar med "Klart. Caddy har laddats om …". Skriv upp namnet på `fore`-filen.

## Efter

Utifrån, från den egna datorn:

- [ ] `curl -s https://<namn>/` svarar `Reläet för Midsommarnattens tjuv`.
- [ ] `curl -s https://<namn>/health` svarar `{"ok":true,…}`.
- [ ] `curl -s https://<namn>/kille/halsa` svarar `{"ok":true,…}`.
- [ ] `curl -s -H 'Origin: https://thohig.github.io' https://<namn>/ormtornet/halsa` svarar
      `{"ok":true,…}` med rätt version.
- [ ] `curl -sI http://<ip>/mac` svarar 200 över vanlig http, och `curl -sI http://<namn>/health`
      svarar 308 till https. (`http://<namn>/mac` svarar också 308: Caddy skickar själv namnet
      till https. Macen använder IP-adressen.)
- [ ] `curl -sI https://<namn>/narvaro` svarar 502 (reserverad, ingen tjänst än).
- [ ] `nc -vz <ip> 8661` lyckas (Macen).
- [ ] Öppna alla tre spelen från GitHub Pages och anslut till servern en gång var.
- [ ] Lägg in grenarna `server-i-eget-repo` i kille, ormtornet och arcadesv i `main`.

## Gå tillbaka

Bara om något av spelen inte fungerar efteråt, och när ingen spelar:

- [ ] `mv /etc/caddy/kille.caddy.oanvand /etc/caddy/kille.caddy` och samma för
      `ormtornet.caddy`. Den gamla filen importerar dem.
- [ ] `cp /etc/caddy/Caddyfile.fore-<tid> /etc/caddy/Caddyfile`
- [ ] `caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile`
- [ ] `systemctl reload caddy`, och kontrollera de tre hälsoadresserna igen.
- [ ] Skriv upp vad som gick fel i gemensam-server.md och prova rättelsen på en tillfällig server
      först.
