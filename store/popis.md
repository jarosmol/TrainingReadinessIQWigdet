# Podklady pre Connect IQ obchod

Subory v tomto priecinku:
- `ikona_500.png` – ikona aplikacie do obchodu (500 x 500)
- `1_prehlad.png`, `2_zlozky.png`, `3_historia.png`, `4_mesiac.png`, `5_glance.png` – snimky obrazovky
  (Forerunner 265, simulator, anglicky) – nahravat v tomto poradi

Popisy (EN aj SK) maju kazdy odsek na JEDNOM riadku bez zalamovania: obchod berie kazdy novy
riadok ako novy odsek, takze zalomeny text sa v obchode rozbije. Prazdny riadok = novy odsek.

Do obchodu sa nahrava subor `.iq` (Monkey C: Export Project), nie tieto obrazky.
Obrazky sa pridavaju vo formulari pri nahravani.

---

## Nazov
Readiness for intervals.icu

## Kratky popis (EN)
Morning training readiness score from your intervals.icu data – rides from your Edge, runs and hikes from your watch, HRV, sleep and resting heart rate.

## Popis (EN)
Readiness turns your intervals.icu wellness data into one morning score from 0 to 100.

Unlike readiness scores calculated only from your watch, it uses fitness and fatigue (form / freshness) that intervals.icu calculates from ALL your activities – including rides recorded on a Garmin Edge with a power meter. Ideal if most of your training is not recorded on your watch.

Score factors:
- Freshness (35 %) – fitness minus fatigue ("form") from intervals.icu; negative = tired from recent training
- HRV (30 %) – last night's HRV compared with your own 4-week baseline
- Body Battery (20 %) – morning peak, used ONLY on watches without HRV (never together with HRV)
- Sleep (20 %) – sleep score or sleep duration
- Resting heart rate (15 %) – compared with your own 4-week baseline

HRV and resting HR: 85 = your usual value, higher = better than usual.

After a workout the score drops as fatigue rises; the morning score (before today's training) stays visible next to it (e.g. 66 /87), and the factors screen shows morning freshness.

Screens: score overview → individual factors → last 7 days → last 30 days (average, min, max). History shows each day's morning score. Switch screens with START / tap, or UP / DOWN on button watches.

Glance: on watches with a glance list (Forerunner, Venu 3, fenix and others) the glance shows the score with a colour bar, and it updates in the background about 45 minutes after you wake up and about 20 minutes after an activity, so it is fresh without opening the widget.

Setup: in intervals.icu go to Settings → Developer Settings and generate an API key. In the Garmin Connect app open this widget's settings and paste the API key. Leave athlete ID as 0.

Requires a paired phone with Garmin Connect (data is downloaded from intervals.icu). Not affiliated with intervals.icu or Garmin.

## Popis (SK)
Pripravenosť premení wellness dáta z intervals.icu na jedno ranné skóre 0–100.

Na rozdiel od skóre počítaného len z hodiniek používa formu (fitness mínus únava), ktorú intervals.icu počíta zo VŠETKÝCH aktivít – aj z jázd zaznamenaných na Garmin Edge s wattmetrom.

Zložky:
- Sviežosť (35 %) – forma z intervals.icu; záporná = únava z tréningu
- HRV (30 %) – nočná HRV oproti vášmu 4-týždňovému priemeru
- Body Battery (20 %) – iba na hodinkách bez HRV (nikdy spolu s HRV)
- Spánok (20 %) – skóre alebo dĺžka spánku
- Pokojový tep (15 %) – oproti vášmu 4-týždňovému priemeru

Pri HRV a tepe znamená 85 váš bežný stav, viac = lepšie ako zvyčajne.

Po tréningu skóre klesne (rastie únava); ranné skóre pred dnešným tréningom ostáva viditeľné vedľa neho (napr. 66 /87) a na obrazovke zložiek je ranná sviežosť.

Obrazovky: prehľad → zložky → história 7 dní → história 30 dní (priemer, min, max). História ukazuje ranné skóre každého dňa. Prepínanie: START / klepnutie, na hodinkách s tlačidlami aj UP / DOWN.

Glance: na hodinkách so zoznamom glance (Forerunner, Venu 3, fenix a ďalšie) glance ukazuje skóre s farebnou čiarou a aktualizuje sa na pozadí asi 45 minút po zobudení a asi 20 minút po aktivite, takže je aktuálny aj bez otvorenia widgetu.

Nastavenie: na intervals.icu v Settings → Developer Settings vygenerujte API kľúč a vložte ho v aplikácii Garmin Connect do nastavení tohto widgetu. ID atléta nechajte 0.

Vyžaduje spárovaný telefón s Garmin Connect (dáta sa sťahujú z intervals.icu). Nie je spojené s intervals.icu ani s Garminom.

## Ochrana udajov (do formulara)
The app sends your intervals.icu API key only to intervals.icu (HTTPS) to download your
wellness data. No data is sent to the developer or any third party. Body Battery is read
on the watch and never leaves the device.
