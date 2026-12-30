# Den gemensamma servern

Grunden för servern hos Hetzner som spelen delar: **Midsommarnattens tjuv** (arcadesv),
**Kille**, **Ormtornet**, **Ubåtssim**, **K-114** (silent-service-txt), **Tornet** och **Furstbane**. Repot äger Ubuntu-grunden, Node, Caddy med alla spelens vägar,
brandväggen, trafikvakten, portlistan och de gemensamma reglerna. Spelen äger sin tjänst, sitt
utläggningsskript och sin kod, i sina egna repon.

Hur servern hänger ihop står i [docs/gemensam-server.md](docs/gemensam-server.md).

| Fil | Gör |
|---|---|
| [`cloud-init.yaml`](cloud-init.yaml) | Klistras in när servern skapas. Ger säkerhetsuppdateringar, SSH bara med nycklar, Node, Caddy med alla vägar och `ufw`. |
| [`caddy/Caddyfile`](caddy/Caddyfile) | Alla vägar för alla spel. Källan; `cloud-init.yaml` har en kopia. |
| [`caddy/installera.sh`](caddy/installera.sh) | Lägger en ändrad Caddyfile på servern och laddar om Caddy först när ingen spelar. |
| [`trafik/servertrafik`](trafik/servertrafik) | Trafikvakten: räknar serverns och varje spels utgående trafik varje timme, och stoppar spelet som skickar mest över 15 TB i månaden. Installeras med [`trafik/installera.sh`](trafik/installera.sh). |
| [`verktyg/testa-trafikvakt.sh`](verktyg/testa-trafikvakt.sh) | Provar trafikvakten på den egna datorn. Körs av `kontrollera.sh`. |
| [`verktyg/kontrollera.sh`](verktyg/kontrollera.sh) | Körs på den egna datorn före varje ändring på servern: kopian, YAML, skripten och att inga adresser eller nycklar står i repot. |
| [`docs/testa-fran-noll.md`](docs/testa-fran-noll.md) | Checklista: bygg en tillfällig server från noll och kontrollera spelen. |
| [`docs/byta-caddyfile.md`](docs/byta-caddyfile.md) | Checklista: byta Caddyfile på den riktiga servern, med den enda omladdningen. |

## Platshållarna

`cloud-init.yaml` har **inga hemligheter och inga platshållare att fylla i för hand**. Klistra in
filen som den är.

| Platshållare | Var | Fylls i av |
|---|---|---|
| `SERVERNAMN` | `caddy/Caddyfile` och kopian i `cloud-init.yaml` | Servern själv. När den startar hämtar den sin IPv4-adress från Hetzners metadata, byter punkterna mot bindestreck och skriver `<ip-med-bindestreck>.sslip.io` i `/etc/caddy/Caddyfile`. `caddy/installera.sh` gör likadant, eller tar namnet som argument. Rader som börjar med `#` rörs inte. |

Det som är hemligt eller hör till en viss server läggs **aldrig** i repot:

- **Din egen SSH-nyckel** väljs i Hetzners konsol när servern skapas (*SSH keys*), inte i
  `cloud-init.yaml`.
- **Serverns IP-adress och sslip.io-namnet** finns bara i hemligheterna i spelens GitHub Actions
  och på din egen dator (docs/gemensam-server.md, Hemligheterna i GitHub Actions).
- **Utläggningsnycklarna** för Kille, Ormtornet, Ubåtssim, K-114, Tornet och Furstbane skapas när spelen installeras, och den privata
  delen finns bara i spelets hemligheter i GitHub.

`verktyg/kontrollera.sh` letar efter sådant som ser ut som IP-adresser, sslip.io-namn med siffror
och nycklar, och säger ifrån.

## Skapa servern

1. **Kontrollera repot:** `sh verktyg/kontrollera.sh` ska sluta med "Allt i ordning."
2. Välj **Add Server** i Hetzners konsol:
   - **Location:** Helsinki (hel1).
   - **Image:** Ubuntu 26.04.
   - **Type:** Shared vCPU, x86, **CX23**.
   - **Networking:** Public IPv4 påslagen. IPv6 får gärna vara på.
   - **SSH keys:** din egen nyckel.
   - **Cloud config:** klistra in **hela** `cloud-init.yaml`.
   - **Name:** `github pages server` för den riktiga, något annat för en testserver.
3. **Skydda adressen** för den riktiga servern: under *Primary IPs*, stäng av **Auto delete**
   för IPv4-adressen. Mac-versionen av Midsommarnattens tjuv har adressen inbyggd.
4. **Installera spelen**, vart och ett från sitt eget repo, i den ordning som står i
   docs/gemensam-server.md, Bygga upp servern igen.
5. **Installera trafikvakten:** kopiera `trafik/` till servern och kör `sh installera.sh` som
   root.

## Ändra Caddy

Ändra `caddy/Caddyfile`, kopiera ändringen till `cloud-init.yaml` och kör
`sh verktyg/kontrollera.sh`. Lägg sedan ut den med `caddy/installera.sh` enligt
[docs/byta-caddyfile.md](docs/byta-caddyfile.md). Varje omladdning bryter alla spelares
WebSocket-förbindelser, så det görs sällan och bara när ingen spelar.
