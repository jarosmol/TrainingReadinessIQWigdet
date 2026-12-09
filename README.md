# Readiness for intervals.icu (Garmin Connect IQ widget)

*[Slovenská verzia](README.sk.md)*

A Garmin watch widget that downloads your daily wellness data from **intervals.icu** and turns it
into one morning **readiness score from 0 to 100** – similar to Garmin Training Readiness, but
based on **all** your activities, including rides recorded on a Garmin Edge with a power meter.

Built for athletes whose training is mostly not recorded on the watch (for example cyclists using an Edge):
Garmin's own readiness only sees what the watch records, while intervals.icu calculates fitness and
fatigue from every activity you upload.

| Overview | Score factors | Last 7 days |
|---|---|---|
| ![overview](store/1_prehlad.png) | ![factors](store/2_zlozky.png) | ![history](store/3_historia.png) |

*(Screenshots from Forerunner 265 in English; the widget uses Slovak on watches set to Slovak.)*

Supported watches (round displays only): **vivoactive 4/4S/5, Venu 2/2S/2 Plus/3/3S,
Forerunner 165/255/265/955/965 (incl. S and Music), fenix 7/7S/7X, epix 2** – see `manifest.xml`.
Tested on vivoactive 4S (device and simulator) and Forerunner 255 Music (simulator).

---

## Setup

1. In **intervals.icu** go to **Settings → Developer Settings** (bottom of the page) and generate an **API key**.
2. Install the widget from the **Connect IQ Store** app on your phone.
3. In the **Garmin Connect** app open your device → **Connect IQ Apps** → this widget → **Settings**.
4. Paste the **API key**. Leave **athlete ID** as `0` (= the account the key belongs to).

The watch downloads data through your phone, so the phone must be paired and Garmin Connect running.
Your intervals.icu account must receive wellness data from Garmin (sleep, resting HR, HRV) –
check *Settings → Connections → Garmin* in intervals.icu.

### Controls
- **Tap / START** – cycles screens: **overview → score factors → last 7 days → last 30 days**;
  on button watches (e.g. Forerunner) also **DOWN / UP** (next / previous screen).
- **Hold / menu** – forces a data refresh.
- **A new day starts after sleep:** after midnight the widget keeps showing yesterday's score until last night's
  sleep reaches intervals.icu (at the latest until noon), so the score does not jump at midnight while you are still awake.
- Data refreshes automatically when the widget is opened and the data is older than 30 minutes
  (10 minutes before noon – Garmin may first send a provisional resting HR in the morning and correct it later).

---

## How the score is calculated

| Factor | Weight | Source | Scoring |
|---|---|---|---|
| **Freshness** (*Fresh*) | 35 % | intervals.icu form = fitness − fatigue, all activities | as % of fitness, following intervals.icu zones: +10 % or more = 95, 0 % = 85, −10 % = 75, −20 % = 60, −30 % = 45, −40 % = 25 |
| **HRV** | 30 % | overnight HRV from the watch | today vs. your own ~4-week baseline (z-score) |
| **Sleep** | 20 % | watch | sleep score; if missing, sleep duration (8 h = 100, 6 h = 65) |
| **Resting HR** | 15 % | watch | higher than your baseline = worse |
| **Body Battery** | 20 % | read on the watch | **only when HRV is missing** (e.g. vivoactive 4S): morning peak since midnight, 85 = 90, 70 = 70, 50 = 40 |

- After a workout the current freshness score drops by at least 1.5 points per % of freshness lost since
  the morning, so training is visible even when you are very fresh (above +10 %, where the table is at its maximum).
- **Freshness** is what intervals.icu calls *Form*: fitness (~6-week training load) minus fatigue (~7-day load),
  shown as % of fitness. **Positive = rested, negative = tired from recent training.** −23 % means fatigue is
  23 % above your fitness – typical for a productive training block (intervals.icu calls −10 to −30 % *optimal*),
  but it lowers today's readiness for another hard session.
- Body Battery is **never combined with HRV** – Garmin derives it partly from HRV, so using both would count recovery twice.
  The morning peak is used (not the current value), so the score does not drop during the day. Between midnight and 5:00 the last known morning peak (yesterday's) is used.
- Missing factors are skipped and the weights are re-normalised.
- HRV and resting HR need at least **7 measured days** (today + 6 previous days in the last 4 weeks). Until then the
  factor is skipped and its row on the factors screen is grey with `--` and the days collected (e.g. `52 (2/7)`).
- Bands and colours as in Garmin Training Readiness: **95+ Prime** (purple), 75–94 High (blue), 50–74 Moderate (green),
  25–49 Low (orange), below 25 Poor (red). Colours come from the 64-colour palette of MIP displays, so they look the same on every watch.
- **Current vs. morning score.** The big number is the *current* score: after a workout intervals.icu raises fatigue,
  freshness drops and so does the score. The *morning* score uses freshness from before today's training
  (yesterday's fitness and fatigue decayed by one day, as intervals.icu does); all other factors are the same.
  When the two differ by more than 2 points, the morning score is shown small and pale after the big number
  (e.g. `66 /87`), the ring shows the difference as a light grey segment, and the factors screen shows freshness
  with a pale *Morning fresh* row above the factors.
- **HRV and resting HR are scored from today's value compared with your 4-week average** (z-score):
  **85 = your average**, higher = better than usual (lower resting HR / higher HRV), lower = worse.
  The factors screen shows today's value.
- **Glance:** on watches with a glance list (e.g. Forerunner 255, Venu 3) the widget shows the last downloaded
  score, morning score and band in the list, with a bar like the ring on the first screen (colour of the band; a light-grey part up to the morning score after training). The glance itself does not download anything; it shows the score
  saved by the widget or by the **background update** (below).
- **Background update (1.0.11):** so the glance is fresh even if you do not open the widget, the watch downloads the
  latest days in the background – about **45 minutes after you wake up** (sleep, HRV and resting HR first have to travel
  watch → Garmin Connect → intervals.icu), **a retry every 30 minutes** in the morning (until 11:00, 12:00 at weekends) until today's sleep
  arrives, **20 minutes after an activity recorded on the watch** (rides from an Edge, Zwift or Strava do not trigger
  this event) and **a safety poll about every 3 hours** between 6:00 and 22:00 (1.0.12). That is roughly 6–10
  requests a day. A **diagnostics page** (off by default) can be switched on in the Garmin Connect settings; it shows
  the latest background events. It needs the phone connected; opening the widget still refreshes as before. Watches with Connect IQ
  older than 3.2 (e.g. vivoactive 4S, which has no glance anyway) do not use it. On watches without HRV the
  background update uses the Body Battery peak stored the last time the widget was opened.
- **History (7 and 30 days)** shows each day's **morning** score, back-calculated from intervals.icu data, so it is
  available immediately and not affected by the time of day you trained. On watches without HRV, past days use the
  morning Body Battery peak that the widget stored that day (the watch itself keeps only a few days of Body Battery
  history, which is used for days the widget has not stored), so a day's bar matches the morning score you saw. The 30-day screen also shows average, minimum and maximum.
- The widget downloads 63 days of wellness data (30 days of history + 4-week baseline); HRV and resting HR are
  always compared with the previous 4 weeks.
- The app version is shown small above the title on the overview.

All weights and thresholds are at the top of `source/ReadinessCalc.mc`.

---

## Privacy

The API key is stored in the widget settings on your watch and is sent **only to intervals.icu** (HTTPS) to download
your wellness data. No data is sent to the developer or any third party. Body Battery is read on the watch and never
leaves the device.

Not affiliated with intervals.icu or Garmin.

---

## Building from source

1. Install **Visual Studio Code**, the **Connect IQ SDK Manager** (https://developer.garmin.com/connect-iq/sdk/)
   and the **Monkey C** extension. In the SDK Manager download the SDK and your device(s).
2. `Ctrl+Shift+P` → **Monkey C: Verify Installation**, then **Monkey C: Generate a Developer Key**.
3. Copy `properties.example.xml` to `resources/properties/properties.xml` (ignored by git).
4. Run in the simulator with `Ctrl+F5`. Enter your API key in the simulator via
   **File → Edit Persistent Storage → Edit Application.Properties data** – do not put it in the file.

### Sideloading (USB)
`Ctrl+Shift+P` → **Monkey C: Build for Device**, then copy the `.prg` file to **GARMIN/APPS** on the watch.
Settings in Garmin Connect are not available for sideloaded apps, so for a USB build the API key has to be
in `resources/properties/properties.xml` – it is then embedded in the `.prg`, so do not share that file.

### Releasing (Connect IQ Store)
The project builds two separate store apps with different IDs:

| | Public | Beta |
|---|---|---|
| File | `export/Readiness.iq` | `export/Readiness-beta.iq` |
| App ID | `2de113d6…` (`manifest.xml`) | `fd723a7f…` (generated by the script) |
| Name on the watch | Readiness | Readiness BETA |

```powershell
powershell -ExecutionPolicy Bypass -File scripts\export.ps1              # both
powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only beta   # beta only
powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only public # public only
```

Add `-Version 1.0.4` to set the version number shown in the app (`resources/strings/version.xml`, commit it afterwards).
It must match the version you enter when uploading to the store.

**Release checklist:** `git pull` (so you do not export old code) → test in the simulator →
`powershell -ExecutionPolicy Bypass -File scripts\export.ps1 -Only public -Version 1.1.0` →
`git add resources/strings/version.xml`, `git commit -m "Version 1.1.0"`, `git push` →
upload `export/Readiness.iq` to the public app (Upload new version) with the same version number and the "What's new" text (EN and SK).

The script refuses to export if `resources/properties/properties.xml` contains a real API key
(property defaults become the default settings of the store app). All devices listed in `manifest.xml`
must be downloaded in the SDK Manager. Upload at https://apps-developer.garmin.com.
Store texts, icon and screenshots are in `store/`.

---

## Troubleshooting

| Message | Cause |
|---|---|
| *API key missing* | no key in the widget settings in Garmin Connect (USB build: in `properties.xml`) |
| *Wrong API key / ID* (401/403) | invalid key – generate a new one |
| *Wrong athlete ID* (404) | enter your ID in the form `i123456` |
| *Phone not connected* | watch not connected to the phone / Garmin Connect not running |
| *Response too large* | low memory – in `DataFetcher.mc` lower `CHUNK_DAYS` to 4 and raise `CHUNKS` to 7 |
| *Invalid response* (−400) | incomplete or unexpected data from intervals.icu – try again later |
| Sleep / RHR `--` | last night has not synced from Garmin Connect to intervals.icu yet |

---

## Project structure
```
manifest.xml                    public app: devices, permissions, widget type
monkey.jungle / beta.jungle     build configuration (beta uses manifest-beta.xml generated by the script)
properties.example.xml          template for resources/properties/properties.xml
resources/properties/           settings (API key, athlete ID) shown in Garmin Connect
resources/strings/              English texts (default)
resources-slo/strings/          Slovak texts
resources-vivoactive4s/         30x30 launcher icon for vivoactive 4S
store/                          Connect IQ Store listing: description, icon, screenshots
scripts/export.ps1              exports public and beta .iq files, checks that no API key is included
source/ReadinessApp.mc          app entry point
source/ReadinessView.mc         drawing, cache, error messages, history chart
source/ReadinessDelegate.mc     input (buttons / touch)
source/DataFetcher.mc           downloads 63 days of intervals.icu wellness data in 7-day chunks, reads Body Battery
source/ReadinessCalc.mc         score calculation (weights and thresholds at the top)
```

- **Recovery mode (1.1.0):** two settings in Garmin Connect (from date, optional until date, YYYY-MM-DD) that leave freshness out of the score for those days, including the 7/30-day history. The title changes to RECOVERY and those days are underlined in the charts. Use it after surgery,
  illness or an injury: with no training the freshness figure keeps climbing to its maximum and would otherwise
  push the score up. The score is then made of HRV, resting HR and sleep only. Switch it off when you resume training.
