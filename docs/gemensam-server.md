# Den gemensamma servern

Sju spel delar en server hos Hetzner: **Midsommarnattens tjuv** (arcadesv), **Kille**,
**Ormtornet**, **Ubåtssim** (ubatssim; tjänsten är installerad, sidan ansluter när hemligheterna finns, se Kvar att göra),
**K-114** (silent-service-txt; på servern sedan 2026-12-17), **Tornet** (tornet; på servern sedan 2026-12-18) och **Furstbane** (furstbane; på servern sedan 2026-12-30). Det här dokumentet finns bara här, i serverns eget repo (`thohig-server-hetzner`,
**publikt**, som alla spelrepona: inga hemligheter, ingen adress och inga svagheter som inte är rättade skrivs här). Spelrepona har en kort `docs/gemensam-server.md` som hänvisar hit (K-114: `docs/SERVER.md`). Ändras något som rör
servern: ändra här.

## Vem äger vad

| Del | Ägs av | Var |
|---|---|---|
| Ubuntu-grunden, säkerhetsuppdateringar, SSH bara med nycklar | serverrepot | `cloud-init.yaml` |
| Node och Caddy | serverrepot | `cloud-init.yaml` |
| Alla vägar i Caddy, också för spel som inte är installerade än | serverrepot | `caddy/Caddyfile` |
| `ufw` och portlistan | serverrepot | `cloud-init.yaml`, avsnitten Portlistan och Brandväggen nedan |
| Trafikvakten för hela servern | serverrepot | `trafik/`, avsnittet Trafikvakten nedan |
| De gemensamma reglerna för spelen | serverrepot | det här dokumentet |
| Spelets tjänst i systemd, utläggningsskript och kod | spelets repo | se tabellen nedan |

**Gränsen:** ett spel rör aldrig Caddy, `ufw` eller något annat spels filer. Behöver ett spel en ny
väg eller en ny port ändras det här, i serverrepot.

| Spel | Repo | Installeras med | Spelets egen beskrivning |
|---|---|---|---|
| Midsommarnattens tjuv | arcadesv | `tools/relay/server/installera.sh` | `docs/NATVERK.md`, `docs/planer/PLAN_MEDSPELARE.md`, `tools/relay/` |
| Kille | kille | `deploy/installera.sh` | `docs/server.md`, `docs/oppna-bord.md`, `deploy/` |
| Ormtornet | ormtornet | `deploy/installera.sh` | `docs/server.md`, `docs/niva4.md`, `docs/salen.md`, `deploy/` |
| Ubåtssim | ubatssim | `deploy/installera.sh` | `docs/gemensam-server.md`, `docs/multiplayer.md`, `deploy/`, `server/` |
| K-114 | silent-service-txt | `deploy/installera.sh` | `docs/SERVER.md`, `docs/PLAN_VARLDEN_D3.md`, `deploy/`, `server/` |
| Tornet | tornet | `deploy/installera.sh` | `UTREDNING-multiplayer.md` (fas 5–7), `deploy/`, `server/` |
| Furstbane | furstbane | `deploy/installera.sh` | `deploy/STEG.md`, `deploy/`, `server/` |

Läget 2026-12-30. Caddyfile från serverrepot ligger på servern sedan 2026-12-14 07:01 UTC (med
`/ubatssim*` sedan 2026-12-16 22:50 UTC, `/tornet*` sedan 2026-12-18 09:33 UTC och `/furstbane*` sedan 2026-12-30), och processorgränserna och trafikvakten sedan
2026-12-14 10.27 UTC.

## Servern

- **Hetzner Cloud CX23** i Helsingfors (hel1): 2 delade vCPU, 4 GB minne, 40 GB disk och
  20 TB utgående trafik i månaden. Heter "github pages server" i Hetzners konsol.
- **Ubuntu 26.04** på x86_64, **Node 22** och **Caddy 2.6**, installerade av `cloud-init.yaml`
  i serverrepot.
- **Namnet** är `<ip-med-bindestreck>.sslip.io`. Tjänsten sslip.io pekar namnet på IP-adressen,
  och Caddy hämtar och förnyar ett vanligt Let's Encrypt-certifikat för det. Ingen egen domän.
- **Adressen står aldrig i något repo.** Den finns bara i hemligheterna i GitHub Actions och
  på din egen dator. Den syns ändå för den som tittar i webbläsarens nätverksflik; skyddet är
  gränserna nedan, inte att adressen är hemlig.

## Tjänsterna

Spelens filer kommer alltid från GitHub Pages. Servern tar bara emot spelens meddelanden.

| | Midsommarnattens tjuv | Kille | Ormtornet | Ubåtssim | K-114 | Tornet | Furstbane |
|---|---|---|---|---|---|---|---|
| Tjänst i systemd | `msnt-relay` | `kille-bord` | `ormtornet` (tornväktaren och tornen) | `ubatssim` | `k114` | `tornet` | `furstbane` |
| Lyssnar på | 127.0.0.1:8660, och TCP 8661 utåt för Macen | 127.0.0.1:8787 | 127.0.0.1:8790, tornen på unix-uttag | 127.0.0.1:8801 | 127.0.0.1:8802 | 127.0.0.1:8803 | 127.0.0.1:8804 |
| Vägar genom Caddy | `/net`, `/health`, `/mac*` | `/kille*` | `/ormtornet*` | `/ubatssim*` | `/k114*` | `/tornet*` | `/furstbane*` |
| Hälsa | `/health` | `/kille/halsa` | `/ormtornet/halsa` | `/ubatssim/halsa` (`"rum"`: spelarnas ubåtar, utan botarna) | `/k114/halsa` (`"alla_rum"`: alla rum, också där starpom väntar på en kapten) | `/tornet/halsa` (`"spelare"` inne och `"kö"`) | `/furstbane/halsa` (`"spelare"`: antalet anslutna) |
| Minnesgräns | 256 MB | 256 MB (`MemoryMax`) | 1 GB för allt (`MemoryMax`), `GOMEMLIMIT=48MiB` per torn | 256 MB (`MemoryMax`); uppmätt ~80 MB med fyra ubåtar | 256 MB (`MemoryMax`); uppmätt 72 MB med 20 rum i tid 10 | 256 MB (`MemoryMax`); uppmätt 81 MB med 50 inne | 384 MB (`MemoryMax`), inget växlingsminne; uppmätt högst 226 MB med robotar |
| Processorgräns (`CPUQuota`) | 100 % | 100 % | 150 % | 100 % | 100 % | 50 % | 100 %, med halv vikt (`CPUWeight=50`) så att de andra spelen går före |
| Sparar på disk | Inget; rapporterna om spel som gått isär står bara i journalen | Ett bord per fil i `/var/lib/kille-bord/bord`, högst 200 bord, och filen tas bort när bordet stängs | Annaler och repriser i `/var/lib/ormtornet`, högst 200 MB och 30 dagar | Inget; världen finns bara i minnet | Inget än; rummen finns bara i minnet (spelets världar ska sparas senare, med tak) | Huset i `/var/lib/tornet`: den senaste bilden och loggen efter den, 7 dagliga och 12 månatliga bilder, högst 20 larm och 20 felrapporter, krönikan 400 dygn – några MB | Ett parti per fil i `/var/lib/furstbane`, högst 200 filer och 60 MB; ett pausat parti tas bort efter 7 dygn |
| Överlever en omstart | Nej, pågående partier bryts | Ja, borden läses in igen | Nej, pågående vandringar bryts; annalerna och repriserna finns kvar | Nej, världen börjar om (därför byts versionen bara när ingen spelar) | Nej, rummen stängs (därför byts versionen bara när inget rum finns) | Ja, huset sparas och fortsätter exakt där det var (därför byts versionen direkt) | Ja, partierna läses in igen (versionen byts direkt om reglerna är desamma, annars när ingen är ansluten, högst ett dygn senare) |
| Om servern ligger nere | Spel på samma nät, och AppleTalk på Mac | Rum i fliken (WebRTC) som reserv | Bara Mac-programmet | Bara startsidan och demon | Ensamspelet i webbläsaren fungerar som förut | Ingenting: sidan säger att Tornet är stängt och försöker igen | Ensamspelet i webbläsaren fungerar som förut |

Alla sju tjänsterna körs med `DynamicUser`, `Restart=always` och skydden i systemd
(`ProtectSystem=strict`, `NoNewPrivileges` och så vidare). Tillsammans får de högst cirka 2,6 GB av
4 GB. Processorgränsen gör att inget spel kan ta båda processorerna: Kille, reläet, Ubåtssim, K-114 och Furstbane får
högst en var, Ormtornet en och en halv och Tornet en halv. Alla sju har `IPAccounting=yes`, så att trafikvakten ser hur mycket
varje spel skickar. Disken växer inte obegränsat i något av spelen, och journalen har systemds egen
gräns. Hela servern använde 641 MB med bara reläet igång (2026-12-12), och ett torn i Ormtornet
ungefär 20 MB.

## Portlistan

| Port | Vem | Nås |
|---|---|---|
| 22 | SSH: du själv, och utläggningen av Kille, Ormtornet, Ubåtssim, K-114, Tornet och Furstbane från GitHub Actions | utifrån |
| 80, 443 | Caddy | utifrån |
| 2019 | Caddys admin-API | bara 127.0.0.1 |
| 8660 | Reläet (Midsommarnattens tjuv), webben genom Caddy | 127.0.0.1 |
| 8661 | Reläet, TCP för Macen | utifrån |
| 8787 | Kille, bordstjänsten | 127.0.0.1 |
| 8790 | Ormtornet, tornväktaren | 127.0.0.1 |
| 8800 | Reserverad för närvaron (`/narvaro`), ingen tjänst än | 127.0.0.1 |
| 8801 | Ubåtssim, världens server | 127.0.0.1 |
| 8802 | K-114, flerspelets server | 127.0.0.1 |
| 8803 | Tornet, huset | 127.0.0.1 |
| 8804 | Furstbane, partiernas server | 127.0.0.1 |

Ett nytt spel tar nästa lediga port på 127.0.0.1 och skrivs in här först.

## Caddy

- **En hel Caddyfile i serverrepot**, `caddy/Caddyfile`, med alla spelens vägar. Ingen fil
  importeras och inget spel skriver i den. `cloud-init.yaml` har en kopia, som
  `verktyg/kontrollera.sh` jämför med originalet.
- **Vägarna:**

  | Väg | Till | Över vanlig http |
  |---|---|---|
  | `/net`, `/health` | 127.0.0.1:8660 | vidare till https |
  | `/mac*` | 127.0.0.1:8660 | **ja, utan https, över IP-adressen** (`http://<ip>/mac`): en gammal Macs webbläsare klarar inte https. Över sslip.io-namnet skickar Caddy ändå vidare till https, eftersom Caddy själv lägger till det för namnet. |
  | `/kille*` | 127.0.0.1:8787 | vidare till https |
  | `/ormtornet*` | 127.0.0.1:8790 | vidare till https |
  | `/narvaro*` | 127.0.0.1:8800, reserverad: svarar 502 tills en tjänst finns | vidare till https |
  | `/ubatssim*` | 127.0.0.1:8801 | vidare till https |
  | `/k114*` | 127.0.0.1:8802 | vidare till https |
  | `/tornet*` | 127.0.0.1:8803 | vidare till https |
  | `/furstbane*` | 127.0.0.1:8804 | vidare till https |
  | allt annat | svaret "Reläet för Midsommarnattens tjuv" | vidare till https |

  Vidare till https betyder `308` till samma adress över https.
- **Alla vägar står där från början.** Ett spel som inte är installerat än svarar 502 på sin
  väg. Därför behöver Caddy inte laddas om när ett spel installeras, och spelens `installera.sh`
  rör inte Caddy alls.
- **En omladdning av Caddy stänger alla pågående WebSocket-förbindelser** genom Caddy, i alla
  spelen. Macarna går direkt till 8661 och märker inget. Caddy laddas därför bara om med
  `caddy/installera.sh`, som väntar tills hälsan i alla spelen visar att ingen spelar
  (docs/byta-caddyfile.md).
- **Allt nytt i ett spel läggs helst bakom spelets befintliga väg**, så att Caddy inte behöver
  laddas om. Midsommarnattens tjuv lade hela "hitta en medspelare" bakom `/net` av det skälet.
  Behöver en ny tjänst en egen väg, reservera den här i god tid och lägg in den vid nästa
  omladdning, som `/narvaro`.

## Brandväggen

`ufw` på servern släpper in **22, 80, 443 och 8661**. Inget annat. Tjänsterna lyssnar bara på
127.0.0.1 och nås genom Caddy, utom reläets 8661 för Macen. Port 22 kan inte låsas till din egen
IP-adress i `ufw`, eftersom utläggningen av Kille och Ormtornet kommer från GitHub Actions.

## Trafikvakten

Det enda en främling kan kosta ägaren är utgående trafik över de 20 TB i månaden som ingår hos
Hetzner. `trafik/servertrafik` körs en gång i timmen (`servertrafik.timer`) och räknar hur mycket
servern har skickat ut den här månaden, och hur mycket varje spel har skickat:

| Den här månaden | Händer |
|---|---|
| över 5 TB | En varning i journalen (`journalctl -t servertrafik`) och i `/var/lib/servertrafik/varning`. |
| över 15 TB | Spelet som har skickat mest stoppas. |
| över 18 TB | Alla spelen stoppas. |

- Ett stoppat spel stoppas igen varje timme resten av månaden, om en utläggning startar det. När
  månaden byts startas det igen.
- Hela serverns trafik läses från nätkortets räknare. Spelens del räknas av systemd
  (`IPAccounting=yes` i spelens tjänster) och omfattar också det som går genom Caddy. Har inget
  spel räknat något stoppas alla över 15 TB, hellre än inget.
- Läget för varje spel står i `/var/lib/servertrafik/spel`: tjänsten, månaden, räknaren förra
  timmen och summan i byte.
- Installeras med `sh trafik/installera.sh` som root. Första gången tar den över månadens summa
  från Ormtornets gamla vakt (`ormtornet-trafik`) och tar bort den.
- `verktyg/testa-trafikvakt.sh` provar vakten på den egna datorn och körs av
  `verktyg/kontrollera.sh`.

**Trafiken dag för dag** räknas av `vnstat`, som `cloud-init.yaml` installerar och som sparar
historiken över omstarter. Vakten sparar bara månadens summa, och nätkortets räknare nollas vid
omstart. `vnstat -d` visar dagarna, `vnstat -m` månaderna och `vnstat -h` timmarna; rx är det som
kommer in och tx det som går ut. På den riktiga servern räknar den från 2026-12-15.

Vakten byggdes i Ormtornet 2026-12-12 och flyttades hit 2026-12-14, eftersom den räknar hela
serverns trafik men då bara kunde stoppa Ormtornet.

## Gemensamma regler för spelen

- Tjänsterna tar bara emot anslutningar med `Origin` `https://thohig.github.io`.
- Gränser per IP-adress: antal förbindelser, nya rum, bord eller torn per timme, och plats i
  öppna listor. IPv6 räknas per /64, och för Kille också per /48 med fyra gånger gränsen. Caddy
  sätter `X-Forwarded-For`, som tjänsterna litar på bara när anslutningen kommer från 127.0.0.1.
- Inga konton. Spelare, och i Ormtornet tornen, får slumpade namn. Ingen fritext går mellan
  spelare som inte känner varandra.
- Målet är att IP-adresser bara hålls i minnet och aldrig sparas i spelens filer. Reläets
  rapporter har inga adresser.
- Varje tjänst har en hälsoadress som svarar utan att något ändras. Den visar också om någon
  spelar (`"connections":0`, `"bord":0`, `"torn":0`, `"rum":0`, `"alla_rum": 0` och `"spelare":0` med `"kö":0`), så att `caddy/installera.sh` kan vänta.
- Varje tjänst lyssnar bara på 127.0.0.1, på sin port i portlistan, och har en minnesgräns.
- Varje tjänst har en processorgräns (`CPUQuota`) under 200 %, så att de andra spelen alltid får
  plats, och `IPAccounting=yes` för trafikvakten.
- Det ett spel sparar på disk har en övre gräns: ett tak för antalet filer eller deras storlek, och
  att gamla filer tas bort.

## Hemligheterna i GitHub Actions

| Repo | Hemligheter | Till |
|---|---|---|
| arcadesv | `MSNT_RELAY_IP` | Reläets adress, inbyggd i webben och i Mac-versionen |
| kille | `VITE_BORD_URL` | Bordstjänstens adress i sidan |
| kille | `KILLE_SSH_HOST`, `KILLE_SSH_KEY`, `KILLE_SSH_KNOWN_HOSTS` | Utläggningen av bordstjänsten |
| ormtornet | `ORMTORNET_MOLN` | Tornväktarens adress i sidan |
| ormtornet | `ORMTORNET_SSH_HOST`, `ORMTORNET_SSH_KEY`, `ORMTORNET_SSH_KNOWN_HOSTS` | Utläggningen av tornväktaren |
| ubatssim | `UBATSSIM_SERVER` | Världens adress i sidan (`wss://<namn>/ubatssim`) |
| ubatssim | `UBATSSIM_SSH_HOST`, `UBATSSIM_SSH_KEY`, `UBATSSIM_SSH_KNOWN_HOSTS` | Utläggningen av världens server |
| silent-service-txt | `K114_SERVER` (en variabel, inte en hemlighet: bara namnet, `<namn>.sslip.io`) | Serverns namn i flerspelets sida (`wss://<namn>/k114`) |
| silent-service-txt | `K114_SSH_HOST`, `K114_SSH_KEY`, `K114_SSH_KNOWN_HOSTS` | Utläggningen av flerspelets server |
| tornet | `TORNET_SERVER` (en variabel: bara namnet, `<namn>.sslip.io`) | Serverns adress i sidan (`wss://<namn>/tornet`) |
| tornet | `TORNET_SSH_HOST`, `TORNET_SSH_KEY`, `TORNET_SSH_KNOWN_HOSTS` | Utläggningen av huset |
| furstbane | `FURSTBANE_SERVER` (bara namnet, `<namn>.sslip.io`) | Serverns adress i sidan (`wss://<namn>/furstbane`) |
| furstbane | `FURSTBANE_SSH_HOST`, `FURSTBANE_SSH_KEY`, `FURSTBANE_SSH_KNOWN_HOSTS` | Utläggningen av partiernas server. Alla fyra ligger i miljön `furstbane-server`, som kräver godkännande |

Serverrepot har inga hemligheter.

**Byts serverns IP-adress** ändras sslip.io-namnet också. Då måste alla adresshemligheterna i
alla sju repona ändras och alla sju sidorna byggas om. Mac-versionen av Midsommarnattens tjuv
har adressen inbyggd och behöver en ny utgåva.

## Utläggning

Spelen lägger ut på två olika sätt, och ingen av dem rör Caddy:

- **Midsommarnattens tjuv: servern hämtar.** En timer hämtar en ny `relay.mjs` från GitHub
  varje timme, och byter när ingen spelar, eller när den nya versionen har väntat ett dygn.
  `msnt-relay-update.service` gör det direkt. Reläet hämtar dessutom den senaste Mac-versionen
  från Pages var trettionde minut. Tjänsten och timern installeras av
  `tools/relay/server/installera.sh` i arcadesv.
- **Kille och Ormtornet: GitHub skickar.** Ett jobb i Pages-workflowen skickar den nya versionen
  över SSH till användaren `kille-deploy` eller `ormtornet-deploy`. Nyckeln får bara köra ett
  tvingat kommando (`/usr/local/bin/kille-bord-deploy` eller `ormtornet-deploy`), som
  kontrollerar filen, byter och startar om. Svarar tjänsten inte inom 15 sekunder läggs förra
  versionen tillbaka. Ormtornets tornväktare byter version med SIGHUP, och tornen som pågår kör
  vidare på sin gamla version.
- **Ubåtssim: GitHub skickar, servern byter när ingen spelar.** Jobbet `server` skickar
  `main.mjs` över SSH till `ubatssim-deploy`, vars tvingade kommando (`ubatssim-deploy`)
  kontrollerar filen och lägger den som nästa version. Världen sparas inte, så `ubatssim-byt` byter
  bara när hälsan visar `"rum":0` (botarna räknas inte): direkt, eller varje minut
  (`ubatssim-byt.timer`) tills ingen spelar. Svarar den nya versionen inte inom 15 sekunder läggs
  förra tillbaka. Läget står i `/opt/ubatssim/lage`.
- **K-114: som Ubåtssim, med Python.** Jobbet `server` i `pages.yml` skickar ett paket (`sim/`, `server/`,
  `pyproject.toml`, `uv.lock`, `.python-version`) över SSH till `k114-deploy`. Det tvingade kommandot godtar bara
  de filerna, installerar Python 3.12 och paketen med uv under `/opt/k114/utlagg` och anmäler versionen som
  nästa. Importkontrollen kör spelets kod som `k114-deploy`, så den användaren skriver bara i `utlagg`. Root
  äger `/opt/k114` (pekarna och läget), hemmet och `authorized_keys`, och `k114-byt` läser bara ett kontrollerat
  id ur `utlagg`.
  `k114-byt` byter när hälsan visar `"alla_rum": 0`, direkt eller varje minut (`k114-byt.timer`). Svarar den
  nya versionen inte inom 15 sekunder läggs förra tillbaka. Läget står i `/opt/k114/lage`.

- **Tornet: GitHub skickar, servern byter direkt.** Jobbet `server` i `pages.yml` skickar ett paket (`package.json`,
  `src/`, `server/`, `tests/watch.js`) till `tornet-deploy`, som kontrollerar det under `/opt/tornet/utlagg`.
  `tornet-byt` byter direkt: huset sparas när tjänsten stoppas och läses in av den nya versionen. Före bytet läggs en
  kopia av huset i `/opt/tornet/fore-byte`, och svarar den nya versionen inte inom 15 sekunder kommer den förra
  tillbaka med kopian. Läget står i `/opt/tornet/lage`.

Ändras protokollet mellan sidan och tjänsten läggs tjänsten ut före sidan.

## Bygga upp servern igen

Ordningen om servern måste göras om från början. Hur en tillfällig server provas på samma sätt
står i [testa-fran-noll.md](testa-fran-noll.md).

1. **Ny server** hos Hetzner med `cloud-init.yaml` från serverrepot (README.md, Skapa servern).
   Den ger Ubuntu, Node, Caddy med alla vägar och `ufw`. Inget spel.
2. **Midsommarnattens tjuv:** kopiera `tools/relay/server/` i arcadesv till servern och kör
   `sh installera.sh` som root. Den installerar reläet och timern och hämtar `relay.mjs` från
   GitHub.
3. **Ny IP-adress:** ändra adresshemligheterna i alla tre repona (se ovan).
4. **Kille:** kör `sh deploy/installera.sh "<publik nyckel>"` som root, med filerna i
   `deploy/` bredvid. Lägg den privata nyckeln och serverns värdnyckel i `KILLE_SSH_*`. Pusha
   till `main`.
5. **Ormtornet:** samma sak med `deploy/installera.sh` och `ORMTORNET_SSH_*`. Pusha till
   `main`.
6. **Ubåtssim:** samma sak med `deploy/installera.sh` och `UBATSSIM_SSH_*`. Pusha till `main`.
   **K-114:** samma sak med `deploy/installera.sh` i silent-service-txt och `K114_SSH_*`, och variabeln
   `K114_SERVER`. Kör `pages` i Actions (eller pusha till `main`).
   **Tornet:** samma sak med `deploy/installera.sh` i tornet, `TORNET_SSH_*` och variabeln `TORNET_SERVER`. Kör
   `pages` i Actions. Huset finns bara i `/var/lib/tornet`: lägg tillbaka en kopia av den mappen före första
   utläggningen, annars börjar ett nytt hus på dag 1.
7. **Trafikvakten:** kopiera `trafik/` i serverrepot till servern och kör `sh installera.sh` som
   root.
8. **Kontrollera** `/health`, `/kille/halsa`, `/ormtornet/halsa`, `/ubatssim/halsa`, `/k114/halsa` och `/tornet/halsa` genom
   sslip.io-namnet.

Caddy laddas aldrig om i stegen 2–7: vägarna finns redan.

Annalerna, repriserna och Killes sparade bord följer inte med en ny server. De finns bara i
`/var/lib/` på den gamla.

## Att lägga till fler spel

**Följ mönstret från Kille och Ormtornet:**

- **I serverrepot först:** en ledig port i portlistan och en väg i `caddy/Caddyfile` (och kopian
  i `cloud-init.yaml`). Lägg ut den med `caddy/installera.sh` när ingen spelar. Det är den enda
  omladdningen spelet orsakar, och den kan göras långt innan spelet är klart. Allt nytt i spelet
  läggs sedan bakom den vägen.
- **I spelets repo:** en egen tjänst i systemd med `DynamicUser`, minnesgräns, `CPUQuota`,
  `IPAccounting=yes` och skydden i systemd, på sin port på 127.0.0.1.
- **I serverrepot:** tjänstens namn i `TJANSTER` i `trafik/servertrafik` och i listan i
  `trafik/installera.sh`.
- En `installera.sh` som går att köra igen och som inte rör Caddy eller `ufw`.
- En utläggningsnyckel som bara får köra ett tvingat kommando, och som lägger tillbaka förra
  versionen om den nya inte svarar.
- En hälsoadress som visar om någon spelar, och samma regler som de andra: `Origin`, gränser per
  IP-adress, slumpade namn och ingen fritext mellan spelare som inte känner varandra.
  Lägg till hälsoadressen i `tyst()` i `caddy/installera.sh`.
- Hemligheter i spelets repo för adressen och utläggningen, inte i koden.
- Uppdatera tabellerna i det här dokumentet.

**Det som blir dyrare för varje spel:**

- **Minnet.** Tjänsterna får idag högst cirka 1,5 GB av 4 GB. Ett spel där servern räknar själv
  tar mer än ett kortspel. Mät med robotar innan gränsen sätts, som Ormtornet gjorde.
- **Processorn delas.** CX23 har 2 delade vCPU. Turordningsspel märks knappt, men ett realtidsspel
  som skickar 20–60 uppdateringar i sekunden kan påverka de andra. Varje spel har en gräns
  (`CPUQuota`), men summan av gränserna är redan större än två processorer, så ett tungt spel får
  ändå de andra att gå långsammare. Ge det en lägre gräns, eller `CPUWeight`.
- **Fler spel som kräver servern.** Övervakning och säkerhetskopior blir viktigare för varje spel.
  Ge gärna varje spel en reserv när servern ligger nere, som Killes rum i fliken.
- **Mer att hålla ordning på.** Varje spel ger fler hemligheter, fler nycklar och fler steg när
  servern byggs upp igen (se ovan).

**När det är dags att tänka större:**

- När minnet närmar sig 3 GB, eller ett spel behöver mycket processorkraft: uppgradera servern i
  Hetzners konsol, eller ge det tunga spelet en egen server.
- När IP-adressen ska bytas, eller spelen blir fler än tre eller fyra: en egen domän gör att
  tjänster kan flyttas mellan servrar utan att spelen byggs om.

## Läget på servern

Senast undersökt 2026-12-14, bara läst utom bytet av Caddyfile och utläggningen av processorgränserna
och trafikvakten:

- Ubuntu 26.04.1, Node v22.22.1, Caddy 2.6.2. Omkring 600 MB av 3,8 GB minne används, och
  disken är 7 % full.
- `ufw` och de lyssnande portarna stämmer med portlistan. SSH tar bara nycklar.
- Reläets fyra filer är likadana som i `tools/relay/server/` i arcadesv. Killes och Ormtornets
  filer är likadana som i deras `deploy/` (utom en kommentarsrad i `ormtornet.service`).
- **Caddyfile byttes 2026-12-14 07:01 UTC** med `caddy/installera.sh`, när ingen spelade. Före
  bytet gick den nya filen igenom `caddy validate`, och den tolkade konfigurationen jämfördes med
  den gamla: likadan, utom den nya vägen `/narvaro`. Den gamla ligger i
  `/etc/caddy/Caddyfile.fore-20261214-070149`, och `kille.caddy` och `ormtornet.caddy` heter nu
  `*.oanvand`. Efteråt svarade alla tre hälsoadresserna, `/net` och `/kille` tog emot WebSocket,
  `http://<ip>/mac` svarade 200 och port 8661 var öppen.
- `cloud-init status` visar `error`, från omstarten 2026-12-12: steget `init-local` hittade inte
  `/sys/class/net/enp1s0/operstate`. Installationen gick igenom första gången och allt fungerar.
- **Processorgränserna och trafikvakten lades ut 2026-12-14 kl. 10.27 UTC**, när ingen spelade.
  De nya tjänstefilerna för reläet, Kille och Ormtornet lades in och systemd laddades om.
  `CPUQuota` och `IPAccounting` slog igenom utan omstart, så inga partier bröts. Efteråt räknade
  alla tre spelen sin trafik. `trafik/installera.sh` tog över månadens summa från
  `ormtornet-trafik` och tog bort den. `/var/lib/ormtornet-trafik` står kvar. De gamla tjänstefilerna
  ligger i `/root/utlagg-20261214/*.fore`.
- **`/ubatssim*` lades till i Caddyfile 2026-12-16 22:50 UTC** med `caddy/installera.sh`, när ingen
  spelade (Killes sista bord hade stängts tomt fem sekunder före). Skillnaden mot den förra var bara
  Ubåtssims block. Den förra ligger i `/etc/caddy/Caddyfile.fore-20261216-225047`. Efteråt svarade
  `/`, `/health`, `/kille/halsa` och `/ormtornet/halsa` som förut, `http://<ip>/mac` 200, `/health`
  över http 308, port 8661 var öppen, och `/ubatssim` och `/narvaro` svarade 502 (ingen tjänst än).
- **Trafikvakten lades ut igen 2026-12-16** med `trafik/installera.sh`, med `ubatssim` i
  `TJANSTER` (det enda som skilde mot servern). Månadens summor för de andra spelen stod kvar, och
  `ubatssim` räknas från 0 tills tjänsten finns.
- **Ubåtssims tjänst installerades 2026-12-16 22:52 UTC** med `deploy/installera.sh` från ubatssim
  och en ny utläggningsnyckel, och den första versionen kom genom nyckeln (det tvingade kommandot,
  `ubatssim-byt` bytte direkt). Efteråt svarade `/ubatssim/halsa` utifrån, en WebSocket med
  `Origin: https://thohig.github.io` kunde gå med och fick ögonblicksbilder, en annan `Origin`
  fick 403, och tjänsten använde 29 MB. Nyckeln kan bara köra `ubatssim-deploy`.
- **K-114 lades till 2026-12-17 16:03 UTC** med `caddy/installera.sh` (ingen spelade; den förra ligger i
  `/etc/caddy/Caddyfile.fore-20261217-160346`), `trafik/installera.sh` med `k114` i `TJANSTER` och
  `deploy/installera.sh` från silent-service-txt med en ny utläggningsnyckel. Första versionen kom genom `pages`
  i Actions 16:07 ("utlagd: 69a5e3132cf7"). Efteråt svarade reläet, Kille, Ormtornet och Ubåtssim som förut,
  `/k114/halsa` utifrån `{"rum": 0, "spelare": 0, "alla_rum": 0}`, en WebSocket till `/k114` med
  `Origin: https://thohig.github.io` öppnades och en annan `Origin` fick 403. Flerspelssidan har serverns namn.
- **Tornet lades till 2026-12-18 09:33 UTC** med `caddy/installera.sh` (ingen spelade; den förra ligger i
  `/etc/caddy/Caddyfile.fore-20261218-093329`), `trafik/installera.sh` med `tornet` i `TJANSTER` och
  `deploy/installera.sh` från tornet med en ny utläggningsnyckel. Första versionen kom genom `pages` i Actions
  10:01 ("utlagd: 1aac144aa75c"). Efteråt svarade `/tornet/halsa` utifrån med `"spelare":0` och dag 1, sidan på
  GitHub Pages har serverns namn och gick in i huset med samma kontrollsummor, tjänsten använde 42 MB, och
  trafikvakten räknar `tornet`. Huset ligger i `/var/lib/private/tornet` (`/var/lib/tornet`).
- Kvar i `/etc/caddy/` från förr: `Caddyfile.bak`, `Caddyfile.fore-kille` och
  `Caddyfile.fore-ormtornet`. Ofarliga.

## Kvar att göra

- **Ubåtssim på servern** (vägen i Caddy, trafikvakten och tjänsten är klara 2026-12-16; kvar är GitHub):
  1. ~~Caddyfile med `/ubatssim*`~~ (utlagd 2026-12-16, se Läget på servern).
  2. ~~`trafik/` igen, så att vakten räknar `ubatssim`~~ (utlagd 2026-12-16).
  3. ~~`sh deploy/installera.sh "<publik nyckel>"` från ubatssim~~ (installerad 2026-12-16).
  4. Hemligheterna `UBATSSIM_SERVER` och `UBATSSIM_SSH_*` i ubatssims GitHub-repo, och en push:
     då får sidan adressen, och servern läggs ut på samma sätt vid varje push.

- **Receptet från noll är inte provat** på en tillfällig server ([testa-fran-noll.md](testa-fran-noll.md)).
  Bytet av Caddyfile på den riktiga servern gjordes utan det (se Läget på servern ovan).
- **Extern övervakning** av hälsoadresserna, med larm till telefonen. Viktigast, eftersom
  Ormtornet och Tornet nu kräver servern.
- **Säkerhetskopior** av `/var/lib/ormtornet` (annalerna), `/var/lib/kille-bord` och `/var/lib/tornet` (huset,
  som inte går att göra om), till exempel med Hetzners säkerhetskopior.
- **Automatiska säkerhetsuppdateringar** med omstarter nattetid.
- **Kontrollera SSH:** ingen inloggning med lösenord (`cloud-init.yaml` stänger av det på en ny
  server; kontrollera den riktiga). Port 22 går inte att låsa till din egen IP-adress så länge
  utläggningen kommer från GitHub Actions.
- **sslip.io är ett beroende** som alla spelen delar. En egen domän tar bort det och gör det
  möjligt att byta server utan att bygga om spelen.
