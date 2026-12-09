# Widget Pripravenost (Connect IQ)

*[English version](README.md)*

Widget pre Garmin hodinky, ktory si z **intervals.icu** stiahne vase denne wellness data
a vypocita jedno ranne **skore pripravenosti 0–100** – podobne ako Garmin Training Readiness,
ale zo vsetkych aktivit (Edge 540 aj hodinky).

Podporovane hodinky (iba okruhle displeje): **vivoactive 4/4S/5, Venu 2/2S/2 Plus/3/3S,
Forerunner 165/255/265/955/965 (vratane S a Music), fenix 7/7S/7X, epix 2** – zoznam je v `manifest.xml`.
Odskusane: vivoactive 4S (hodinky aj simulator), Forerunner 255 Music (simulator).

Na Forerunneri 255 sa widget ovlada tlacidlami: **START** prepina obrazovky, **podrzanie UP** (menu) obnovi data.

| Prehlad | Zlozky skore | Poslednych 7 dni |
|---|---|---|
| ![prehlad](store/1_prehlad.png) | ![zlozky](store/2_zlozky.png) | ![historia](store/3_historia.png) |

---

## Ako sa pocita skore

| Zlozka | Vaha | Odkial | Ako sa hodnoti |
|---|---|---|---|
| **Sviezost** | 35 % | forma z intervals.icu (fitness – unava, zo vsetkych aktivit) | v % z fitness, podla zon intervals.icu: +10 % a viac = 95 b., 0 % = 85 b., −10 % = 75 b., −20 % = 60 b., −30 % = 45 b., −40 % = 25 b. |
| **HRV** | 30 % | nocna HRV z hodiniek | dnesna hodnota oproti vasmu priemeru za ~4 tyzdne (z-skore) |
| **Spanok** | 20 % | hodinky | skore spanku; ak chyba, dlzka spanku (8 h = 100 b., 6 h = 65 b.) |
| **Pokojovy tep** | 15 % | hodinky | vyssi ako vas priemer = horsie |
| **Body Battery** | 20 % | priamo z hodiniek | **iba ak chyba HRV** (napr. Vivoactive 4S): ranne maximum Body Battery od polnoci, 85 = 90 b., 70 = 70 b., 50 = 40 b. |

Po treningu klesne aktualne skore sviezosti aspon o 1,5 bodu za kazde percento, o ktore sviezost od rana klesla,
takze trening sa prejavi aj pri velmi vysokej sviezosti (nad +10 %, kde je tabulka na maxime).

**Sviezost** je to, co intervals.icu nazyva *Form*: fitness (zataz za ~6 tyzdnov) minus unava (zataz za ~7 dni),
v % z fitness. **Kladna = oddychnuty, zaporna = unaveny z posledneho treningu.** −23 % znamena, ze unava je
o 23 % vyssia ako vasa dlhodoba kondicia – typicke pre produktivny treningovy blok (intervals.icu povazuje
−10 az −30 % za *optimalne*), ale dnesnu pripravenost na dalsi tvrdy trening to znizuje.

Body Battery sa nikdy nepouzije spolu s HRV, lebo Garmin ho z HRV pocita a islo by o dvojite
zapocitanie. Pouziva sa ranne maximum (nie aktualna hodnota), aby skore cez den neklesalo.
Medzi polnocou a 5:00 sa pouzije posledne zname ranne maximum (vcerajsie). Hodinky so starsim Connect IQ ho nemusia poskytovat,
vtedy sa jednoducho vynecha.

Ak niektora zlozka chyba, vahy sa automaticky prepocitaju. **Vivoactive 4S HRV nemeria**,
takze skore sa pocita z formy, spanku a tepu. Po prechode na Venu 3S sa HRV zapocita samo,
netreba nic menit.

Pasma a farby ako Garmin Training Readiness: **95+ Vynikajuca** (fialova), 75–94 Vysoka (modra), 50–74 Stredna (zelena),
25–49 Nizka (oranzova), pod 25 Slaba (cervena). Farby su z 64-farebnej palety MIP displejov, takze vyzeraju rovnako na vsetkych hodinkach.

HRV a tep sa zapocitaju od **7. nameraneho dna** (dnes + 6 predoslych dni za posledne 4 tyzdne). Dovtedy sa zlozka vynecha a jej riadok na obrazovke zloziek je sivy s `--` a poctom nameranych dni, napr. `52 (2/7)`.

### Ovladanie
- **Stlacenie / klepnutie** – prepina obrazovky: **prehlad → zlozky skore → historia 7 dni → historia 30 dni**;
  na hodinkach s tlacidlami (napr. Forerunner) aj **DOWN / UP** (dalsia / predchadzajuca obrazovka).
- **Aktualne a ranne skore.** Velke cislo je *aktualne* skore: po treningu intervals.icu zvysi unavu, sviezost
  klesne a s nou aj skore. *Ranne* skore pouziva sviezost pred dnesnym treningom (vcerajsie fitness a unava
  znizene o jeden den rovnako ako v intervals.icu), ostatne zlozky su rovnake. Ak sa lisia o viac ako 2 body,
  ranne skore sa ukaze male a bledo za velkym cislom (napr. `66 /87`), rozdiel je na prstenci svetlosivy
  a na obrazovke so zlozkami je sviezost s bledym riadkom *Sviezost rano* nad zlozkami.
- **HRV a pokojovy tep sa hodnotia podla dnesnej hodnoty v porovnani s vasim priemerom za 4 tyzdne** (z-skore):
  **85 = vas priemer**, viac = lepsie ako zvycajne (nizsi tep / vyssia HRV), menej = horsie.
  Obrazovka so zlozkami ukazuje dnesnu hodnotu.
- **Glance:** na hodinkach so zoznamom glances (napr. Forerunner 255, Venu 3) widget ukazuje v zozname posledne
  skore, ranne skore a pasmo, s ciarou ako prstenec na prvej obrazovke (farba pasma; po treningu svetlosivy usek po ranne skore). Glance sam nic nestahuje; ukazuje skore ulozene widgetom alebo
  **aktualizaciou na pozadi** (nizsie).
- **Aktualizacia na pozadi (1.0.11):** aby bol glance cerstvy aj bez otvorenia widgetu, hodinky stiahnu najnovsie dni
  na pozadi – asi **45 minut po zobudeni** (spanok, HRV a pokojovy tep musia najprv prejst hodinky → Garmin Connect →
  intervals.icu), **opakovanie kazdych 30 minut** rano (do 11:00, cez vikend do 12:00), kym nepride dnesny spanok,
  **20 minut po dokonceni aktivity zaznamenanej na hodinkach** (jazdy z Edge, Zwiftu alebo Stravy tuto udalost
  nespustia) a **poistku kazde ~3 hodiny** v case 6:00 – 22:00 (v1.0.12). Je to zhruba 6 – 10 poziadaviek denne.
  V nastaveniach v Garmin Connect sa da zapnut **diagnosticka stranka** (predvolene vypnuta) s poslednymi udalostami.
  Potrebuje pripojeny telefon; otvorenie widgetu obnovuje data ako doteraz. Hodinky s Connect IQ starsim ako 3.2
  (napr. vivoactive 4S, ktora glance nema) ju nepouzivaju. Na hodinkach bez HRV pozadie pouzije ranne maximum Body
  Battery ulozene pri poslednom otvoreni widgetu.
- **Historia (7 aj 30 dni)** ukazuje **ranne** skore kazdeho dna, spatne dopocitane z dat intervals.icu, takze je
  hned k dispozicii a nezavisi od toho, kedy ste v ten den trenovali. Na hodinkach bez HRV sa pri minulych
  dnoch pouzije ranne maximum Body Battery, ktore si widget v ten den ulozil (hodinky samy drzia historiu Body
  Battery len par dni - z nej sa doplnia dni, ktore widget neulozil), takze stlpec sedi s rannym skore, ktore ste videli. Obrazovka 30 dni ukazuje aj priemer, minimum a maximum.
- Widget stahuje 63 dni dat (30 dni historie + 4-tyzdnovy baseline); HRV a tep sa vzdy porovnavaju
  s predchadzajucimi 4 tyzdnami.
- Cislo verzie je drobne nad nadpisom prehladu.
- **Podrzanie (menu)** – vynutene obnovenie dat.
- **Novy den zacina az po spanku:** po polnoci widget ukazuje vcerajsie skore, kym do intervals.icu nepride spanok
  z poslednej noci (najneskor do 12:00), takze sa skore nezmeni o polnoci, ked este nespite.
- Data sa pri otvoreni widgetu obnovia automaticky, ak su starsie ako 30 minut (dopoludnia 10 minut – Garmin rano
  niekedy posle predbezny pokojovy tep a az neskor ho opravi).

---

## Zostavenie a instalacia (cca 20–30 min prvykrat)

### 1. Nainstalujte nastroje (zadarmo)
1. **Visual Studio Code** – https://code.visualstudio.com
2. **Connect IQ SDK Manager** – https://developer.garmin.com/connect-iq/sdk/
   - Prihlaste sa Garmin uctom, stiahnite najnovsie **SDK**.
   - V zalozke **Devices** stiahnite **vivoactive 4S** (a neskor **Venu 3S**).
3. Vo VS Code nainstalujte rozsirenie **Monkey C** (od Garminu).
4. Vo VS Code: `Ctrl+Shift+P` → **Monkey C: Verify Installation**.
5. `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key** (ulozte si ho, potrebujete ho na kazde zostavenie).

### 2. Vlozte svoj API kluc
1. Na intervals.icu: **Settings → Developer Settings** (dole na stranke) → vygenerujte **API key**.
2. Skopirujte vzor `properties.example.xml` do `resources/properties/properties.xml`.
3. V `resources/properties/properties.xml` nahradte `SEM_VLOZTE_API_KLUC` svojim klucom.
4. `athleteId` nechajte `0` (= vas ucet). Ak by widget hlasil chybu ID, zadajte svoje ID
   z adresy intervals.icu v tvare `i123456`.

> `resources/properties/properties.xml` je v `.gitignore`, takze sa vas kluc nikdy nedostane do gitu.
> Kluc vsak bude sucastou skompilovaneho suboru `.prg`. Ten nikomu neposielajte.

### 3. Vyskusajte v simulatore
1. Vo VS Code otvorte priecinok `ReadinessWidget` (File → Open Folder).
2. `Ctrl+F5` (Run Without Debugging) → vyberte **vivoactive4s**.
3. Simulator sa pripoji priamo na internet, takze uvidite skutocne data z vasho uctu.

### 4. Nahrajte do hodiniek
1. `Ctrl+Shift+P` → **Monkey C: Build for Device** → vyberte **vivoactive4s** → vyberte vystupny priecinok.
2. Pripojte hodinky USB kablom.
   - **Windows**: hodinky sa zobrazia ako disk/zariadenie.
   - **Mac**: pouzite **OpenMTP** alebo Android File Transfer (hodinky pouzivaju MTP).
3. Skopirujte vzniknuty subor `.prg` do priecinka **GARMIN/APPS** v hodinkach.
4. Odpojte hodinky. Widget najdete v zozname widgetov (na Vivoactive 4S potiahnutim hore/dole).
   Ak sa nezobrazi, pridajte ho v nastaveniach hodiniek → Widgety.

Hodinky robia webove poziadavky cez telefon, takze musi byt spustena aplikacia **Garmin Connect**
a hodinky musia byt s telefonom spojene.

---

## Connect IQ obchod: verejna verzia a beta

Projekt vytvara **dve samostatne aplikacie** s roznym ID:

| | Verejna | Beta |
|---|---|---|
| Subor | `export/Readiness.iq` | `export/Readiness-beta.iq` |
| ID aplikacie | `2de113d6...` (manifest.xml) | `fd723a7f...` (vytvori skript) |
| Nazov na hodinkach | Readiness / Pripravenost | Readiness BETA / Pripravenost BETA |
| Kto ju vidi | vsetci (po schvaleni Garminom) | iba vy, bez schvalovania |
| Na co | pre ostatnych pouzivatelov | testovanie novej verzie pred zverejnenim |

V oboch sa **API kluc zadava v aplikacii Garmin Connect** (nastavenia widgetu), nie v subore.

### 1. Priprava (raz)
1. V **SDK Manageri → Devices** stiahnite vsetky hodinky z `manifest.xml` (vivoactive 4/4S/5,
   Venu 2/2S/2 Plus/3/3S, Forerunner 165/255/265/955/965 vratane verzii S a Music, fenix 7/7S/7X, epix 2).
   Ak niektore nechcete, odstrante ich cez **Monkey C: Edit Products**.
2. Developer key ma byt v `Dokumenty\garmin\developer_key` (inak ho skriptu zadajte cez `-DeveloperKey`).
3. V `resources/properties/properties.xml` musi byt `SEM_VLOZTE_API_KLUC` – skript to skontroluje
   a ak tam najde skutocny kluc, export zastavi. Hodnoty z tohto suboru sa v obchode stavaju
   predvolenymi nastaveniami pre kazdeho.
4. Na testovanie v simulatore zadajte kluc cez
   **File → Edit Persistent Storage → Edit Application.Properties data** (nie do suboru).

### 2. Export (vo VS Code terminali)
```powershell
powershell -ExecutionPolicy Bypass -File scripts\export.ps1              # obe verzie
powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only beta   # len beta
powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only public # len verejna
```
S `-Version 1.0.4` skript nastavi cislo verzie zobrazene v aplikacii (`resources/strings/version.xml`, potom ho commitnite).
Musi sediet s verziou zadanou pri nahravani do obchodu.
Subory `.iq` vzniknu v priecinku `export/` (je v `.gitignore`).

### 3. Nahratie do obchodu
1. Prihlaste sa na **https://apps-developer.garmin.com** (novy vyvojarsky portal; Garmin ucet,
   pri prvom prihlaseni prijmite podmienky pre vyvojarov). Priamy odkaz na nahratie:
   https://apps.garmin.com/en-US/developer/upload
2. **Beta:** Upload an App → `Readiness-beta.iq` → zaskrtnite **Beta App**. Dostupna hned.
3. **Verejna:** Upload an App → `Readiness.iq` → **bez** zaskrtnutia Beta. Garmin ju skontroluje
   (zvycajne niekolko dni) a potom ju najde kazdy v obchode.
4. Vo formulari pouzite podklady z priecinka `store/`: nazov, kratky a dlhy popis (EN/SK),
   text o ochrane udajov (`popis.md`), ikonu `ikona_500.png` a snimky obrazovky.
   Kategoria: **Health & Fitness**. Verziu zacnite `1.0.0`.

### 4. Instalacia a nastavenie
1. V telefone: **Connect IQ** → vyhladajte aplikaciu → nainstalujte.
   **Beta** sa po zmenach obchodu (2026) v aplikacii lahko nenajde. Podla fora funguje: v prehliadaci
   **telefonu** otvorte stary dashboard https://apps.garmin.com/developer/dashboard, kliknite na betu
   a odkaz otvorte v aplikacii Connect IQ.
2. **Garmin Connect** → zariadenie → **Aplikacie Connect IQ** → widget → **Nastavenia**.
3. Vlozte **API kluc**, **ID atleta** nechajte `0`. Widget si po ulozeni stiahne data.

Ak mate widget nahraty aj cez USB, najprv ho z hodiniek zmazte (GARMIN/APPS).

### Nova verzia
1. `git pull` (najprv stiahnite najnovsi kod z GitHubu, inak exportujete stary).
2. Upravy vyskusajte v simulatore.
3. `export.ps1 -Only beta` → nahrajte k **beta** aplikacii (Upload new version) → vyskusajte na hodinkach.
4. Export verejnej verzie s cislom verzie (skript prepise `resources/strings/version.xml`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only public -Version 1.1.0
   ```
5. Commit cisla verzie:
   ```powershell
   git add resources/strings/version.xml
   git commit -m "Version 1.1.0"
   git push
   ```
6. Nahrajte `export/Readiness.iq` k **verejnej** aplikacii (Upload new version) s tym istym cislom verzie
   a vlozte text "What's new" (EN a SK).

---

## Jazyk
Widget pouzije jazyk hodiniek: **anglictina** (predvolena) alebo **slovencina**. Texty su v
`resources/strings/strings.xml` (EN) a `resources-slo/strings/strings.xml` (SK).

---

## Pridanie dalsich hodiniek (napr. Venu 4, Forerunner 170)
Vo VS Code: `Ctrl+Shift+P` → **Monkey C: Edit Products** → zaskrtnite hodinky.
Najprv ich stiahnite v SDK Manageri (Devices). Rozlozenie obrazovky sa prisposobi samo.

---

## Riesenie problemov

| Hlasenie | Pricina |
|---|---|
| *Chyba API kluc* | kluc nie je zadany v nastaveniach widgetu v Garmin Connect (pri instalacii cez USB v `properties.xml`) |
| *Zly API kluc / ID* (401/403) | nespravny kluc; vygenerujte novy |
| *Nespravne ID atleta* (404) | zadajte ID v tvare `i123456` |
| *Telefon nepripojeny* | hodinky nie su spojene s telefonom / nebezi Garmin Connect |
| *Odpoved prilis velka* | malo pamate; v `DataFetcher.mc` znizte `CHUNK_DAYS` na 4 a zvyste `CHUNKS` na 7 |
| *Neplatna odpoved* (−400) | starsi firmware nevie spracovat odpoved; dajte vediet, upravime format |
| Spanok / tep `--` | hodinky este nesynchronizovali poslednu noc do Garmin Connect a intervals.icu |

---

## Struktura projektu
```
manifest.xml                    hodinky, opravnenia, typ aplikacie (widget)
monkey.jungle                   konfiguracia zostavenia
properties.example.xml          vzor pre API kluc (skopirujte do resources/properties/properties.xml)
resources/properties/           API kluc a ID atleta (+ nastavenia pre Garmin Connect)
resources/strings/              anglicke texty (predvolene)
resources-slo/strings/          slovenske texty
resources-vivoactive4s/         ikona 30x30 pre Vivoactive 4S
store/                          podklady do Connect IQ obchodu (popis, ikona, snimky)
beta.jungle                     zostavenie beta verzie (manifest-beta.xml vytvori skript)
scripts/export.ps1              export verejnej a beta verzie (.iq) s kontrolou API kluca
source/ReadinessApp.mc          vstupny bod aplikacie
source/ReadinessView.mc         kreslenie obrazovky, cache, chybove hlasenia
source/ReadinessDelegate.mc     ovladanie (tlacidla / dotyk)
source/DataFetcher.mc           stahovanie 63 dni dat z intervals.icu po 7-dnovych castiach
source/ReadinessCalc.mc         vypocet skore (vahy a pasma sa daju upravit hore v subore)
```

- **Rezim zotavovania (1.1.0):** dve nastavenia v Garmin Connect (datum od, volitelne do, RRRR-MM-DD), ktore vynechaju sviezost zo skore za tie dni, aj v historii 7/30 dni. Nadpis sa zmeni na ZOTAVOVANIE a dni v tomto rezime su v grafoch podciarknute. Pouzi ho po
  operacii, chorobe alebo zraneni: bez treningu sviezost stale stupa na maximum a skore by inak zvysovala. Skore sa
  potom sklada len z HRV, pokojoveho tepu a spanku. Po navrate k treningu ho vypni.
