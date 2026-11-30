import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Time.Gregorian;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.StringUtil;
import Toybox.System;
import Toybox.Time;

// Aktualizacia skore na pozadi, aby glance ukazoval cerstve cislo aj bez otvorenia widgetu.
//
// Plan (vzdy najviac jedna naplanovana udalost - Background.registerForTemporalEvent):
//   - po zobudeni:           o ~45 min (data musia prejst hodinky -> Garmin Connect -> intervals.icu)
//   - po dokonceni aktivity: o ~20 min (iba aktivity zaznamenane priamo na tychto hodinkach;
//                            jazdy z Edge / Zwiftu / Stravy tuto udalost nespustia)
//   - opakovanie o 30 min:   rano (od 5:00 do 11:00, cez vikend do 12:00; najviac 8 pokusov),
//                            kym v intervals.icu nie je dnesny spanok alebo ak zlyhalo stiahnutie
//   - poistka o ~3 h:        po kazdom behu sa naplanuje dalsi, ale len v case 6:00 - 22:00
//                            (v noci sa nic neplanuje). Vzor: intervals-glances.
// Prve velke stiahnutie (63 dni, historia) robi stale widget v popredi - pozadie iba
// doplna posledne dni a prepocita skore. Widget pri otvoreni obnovuje data ako doteraz.
// Posledne udalosti sa zapisuju do Storage "bgLog" (diagnosticka stranka v nastaveniach).

(:background)
module ReadinessSchedule {

    const AFTER_WAKE = 0;
    const AFTER_ACTIVITY = 1;
    const RETRY = 2;
    const IDLE = 3;

    const DELAY = [45 * 60, 20 * 60, 30 * 60, 3 * 3600] as Array<Number>;
    // nahodny posun podla hodiniek, aby tisice hodiniek nevolalo API v rovnakej minute
    const SPREAD = [10 * 60, 5 * 60, 0, 15 * 60] as Array<Number>;
    // denne okno pre poistku [od hodiny, do hodiny)
    const IDLE_FROM = 6;
    const IDLE_TO = 22;
    // rano opakovanie: od hodiny, do hodiny (vikend neskor), najviac pokusov
    const RETRY_FROM = 5;
    const RETRY_TO = 11;
    const RETRY_TO_WEEKEND = 12;
    const RETRY_MAX = 8;
    const LOG_MAX = 8;
    // systemove minimum pre casovac je 5 minut
    const MIN_DELAY = 6 * 60;

    // Zaregistruje udalosti zobudenia a dokoncenia aktivity (zostavaju ulozene v hodinkach).
    // Vola sa pri otvoreni widgetu. Na starsich hodinkach (Connect IQ < 3.2) sa nerobi nic.
    function registerEvents() {
        // poistka: ak nie je nic naplanovane (prvy start, strateny plan), naplanuj ju
        try {
            if (Background.getTemporalEventRegisteredTime() == null) { arm(IDLE); }
        } catch (e0) {
            System.println("bg: kontrola planu zlyhala: " + e0.getErrorMessage());
        }
        var mv = System.getDeviceSettings().monkeyVersion;
        if (mv[0] < 3 || (mv[0] == 3 && mv[1] < 2)) {
            System.println("bg: udalosti sa neregistruju (Connect IQ " + mv[0] + "." + mv[1] + ")");
            return;
        }
        if (Background has :registerForWakeEvent) {
            Background.registerForWakeEvent();
            System.println("bg: registrovana udalost zobudenia");
        } else {
            System.println("bg: zobudenie nie je podporovane");
        }
        if (Background has :registerForActivityCompletedEvent) {
            Background.registerForActivityCompletedEvent();
            System.println("bg: registrovana udalost aktivity");
        } else {
            System.println("bg: aktivita nie je podporovana");
        }
    }

    // Naplanuje jedinu casovu udalost (nahradi predchadzajucu).
    function arm(kind) {
        var delay = DELAY[kind] + jitter(SPREAD[kind]);
        if (delay < MIN_DELAY) { delay = MIN_DELAY; }
        var at = Time.now().add(new Time.Duration(delay));
        if (kind == IDLE) {
            // v noci sa nic neplanuje: posun na 6:00 (+ posun hodiniek)
            var info = Gregorian.info(at, Time.FORMAT_SHORT);
            var hh = info.hour as Number;
            var shiftSecs = 0;
            if (hh >= IDLE_TO) {
                shiftSecs = (24 - hh + IDLE_FROM) * 3600 - (info.min as Number) * 60 - (info.sec as Number);
            } else if (hh < IDLE_FROM) {
                shiftSecs = (IDLE_FROM - hh) * 3600 - (info.min as Number) * 60 - (info.sec as Number);
            }
            if (shiftSecs > 0) {
                at = at.add(new Time.Duration(shiftSecs + jitter(SPREAD[IDLE])));
            }
        }
        try {
            Background.registerForTemporalEvent(at);
            Application.Storage.setValue("bgKind", kind);
            delay = at.value() - Time.now().value();
            System.println("bg: naplanene, druh " + kind + ", o " + (delay / 60) + " min");
            note("plan " + kind + " +" + (delay / 60) + "m");
        } catch (e) {
            // napr. prilis skoro po predchadzajucej udalosti - dalsia udalost to dobehne
            System.println("bg: plan zlyhal: " + e.getErrorMessage());
            note("plan zlyhal");
        }
    }

    // Smie sa rano skusit stiahnut znova (okno hodin + najviac RETRY_MAX pokusov denne)?
    function retryAllowed() {
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var hh = info.hour as Number;
        var to = RETRY_TO;
        var dow = info.day_of_week as Number;   // 1 = nedela, 7 = sobota
        if (dow == 1 || dow == 7) { to = RETRY_TO_WEEKEND; }
        if (hh < RETRY_FROM || hh >= to) { return false; }
        var today = ReadinessDays.dateStr(0);
        var d = Application.Storage.getValue("bgTryDay");
        var n = Application.Storage.getValue("bgTryN");
        if (!(d instanceof Lang.String) || !today.equals(d) || !(n instanceof Lang.Number)) {
            n = 0;
        }
        if ((n as Number) >= RETRY_MAX) { return false; }
        Application.Storage.setValue("bgTryDay", today);
        Application.Storage.setValue("bgTryN", (n as Number) + 1);
        return true;
    }

    // Diagnosticky zaznam (najnovsi prvy, najviac LOG_MAX riadkov), cita ho stranka DIAG.
    function note(text) {
        try {
            var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var line = (info.hour as Number).format("%02d") + ":" + (info.min as Number).format("%02d") + " " + text;
            var old = Application.Storage.getValue("bgLog");
            var log = [line];
            if (old instanceof Lang.Array) {
                for (var i = 0; i < (old as Array).size() && log.size() < LOG_MAX; i++) {
                    log.add((old as Array)[i]);
                }
            }
            Application.Storage.setValue("bgLog", log);
        } catch (e) {
        }
    }

    // Staly posun pre dane hodinky (nahodne cislo ulozene raz).
    function jitter(span) {
        if (span <= 0) { return 0; }
        var seed = Application.Storage.getValue("jseed");
        if (!(seed instanceof Lang.Number)) {
            seed = Time.now().value() % 100000;
            Application.Storage.setValue("jseed", seed);
        }
        return (seed as Number) % span;
    }
}

// Jedna synchronizacia: stiahne posledne dni, zluci ich s "recent", prepocita skore
// a prepise cache (rovnaky format ako widget), tak ho precita glance aj widget.
(:background)
class ReadinessSyncJob {

    hidden var _kind;
    hidden var _done;     // Method(ok as Boolean, retry as Boolean) as Void

    function initialize(kind, done) {
        _kind = kind;
        _done = done;
    }

    function start() {
        var key = ReadinessDays.readSetting("apiKey");
        if (key.length() < 8 || key.equals("SEM_VLOZTE_API_KLUC")) {
            _done.invoke(false, false);
            return;
        }
        // Prve velke stiahnutie (historia) patri widgetu v popredi.
        var cached = Application.Storage.getValue("cache");
        if (!(cached instanceof Lang.Dictionary) || !(cached["res"] instanceof Lang.Dictionary)) {
            _done.invoke(false, false);
            return;
        }
        var res = cached["res"] as Dictionary;
        if (ReadinessDays.loadRecent().size() == 0) {
            // cache zo starsej verzie bez "recent": caka na otvorenie widgetu
            _done.invoke(false, false);
            return;
        }

        // Kolko dni stiahnut: 3 (dnes, vcera, predvcerom) + dni, ktore sa medzitym vynechali.
        var span = 7;
        var d0 = res["d0"];
        if (d0 instanceof Lang.String) {
            for (var g = 0; g < 5; g++) {
                if (ReadinessDays.dateStr(g).equals(d0)) {
                    span = g + 3;
                    break;
                }
            }
        }

        var athlete = ReadinessDays.readSetting("athleteId");
        if (athlete.length() == 0) { athlete = "0"; }
        var token = StringUtil.convertEncodedString("API_KEY:" + key, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
        });

        Communications.makeWebRequest(
            "https://intervals.icu/api/v1/athlete/" + athlete + "/wellness",
            { "oldest" => ReadinessDays.dateStr(span - 1), "newest" => ReadinessDays.dateStr(0) },
            {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :headers => { "Authorization" => "Basic " + token },
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            },
            method(:onResponse)
        );
    }

    function onResponse(responseCode as Number,
            data as Null or ByteArray or Dictionary or String or PersistedContent.Iterator) as Void {
        if (responseCode != 200) {
            // bez telefonu / siete: jeden opakovany pokus neskor
            _done.invoke(false, true);
            return;
        }
        var body = data as Object or Null;
        if (!(body instanceof Lang.Array)) {
            _done.invoke(false, true);
            return;
        }
        data = null;

        var recent = ReadinessDays.loadRecent();
        ReadinessDays.parseInto(recent, body as Array);
        body = null;
        ReadinessDays.saveRecent(recent);

        var shift = ReadinessDays.shiftFor(recent);
        // +1, aby po posune o den zostalo stale aspon 30 datumov pre historiu
        var keys = ReadinessDays.keysFor(ReadinessDays.RECENT_DAYS + 1, shift);
        // Body Battery iba z ulozenych hodnot (pouzije sa len na hodinkach bez HRV)
        var bb = ReadinessDays.bodyBatteryStored(keys[0]);
        var result = ReadinessCalc.compute(recent, keys, bb);

        var cached = Application.Storage.getValue("cache");
        var old = null;
        if (cached instanceof Lang.Dictionary) { old = cached["res"]; }
        var morning = (result["morning"] as Array)[0];
        if (old instanceof Lang.Dictionary) {
            shiftHistory(result, old as Dictionary, keys, morning);
        }
        result.put("d0", keys[0]);
        Application.Storage.setValue("cache", { "res" => result, "t" => Time.now().value() });
        System.println("bg: cache prepisana, skore " + result["score"] + ", posun dna " + shift);

        // Dnesny spanok este nie je v intervals.icu (hodinky sa nestihli synchronizovat)?
        // Po zobudeni sa o to skusi este raz.
        var sleepMissing = !ReadinessDays.hasSleep(recent, ReadinessDays.dateStr(0));
        _done.invoke(true, sleepMissing);
    }

    // Historia 30 dni z cache sa posunie o prejdene dni a na zaciatok sa da nove ranne skore.
    // Chybajuce dni medzi (pozadie nebezalo) ostanu prazdne, kym widget neotvoris.
    hidden function shiftHistory(result, old, keys, morning) {
        var oldHist = old["hist"];
        var oldD0 = old["d0"];
        if (!(oldHist instanceof Lang.Array) || !(oldD0 instanceof Lang.String)) { return; }
        var n = 30;
        if (keys.size() < n) { return; }
        var gap = -1;
        for (var g = 0; g < n; g++) {
            if ((keys[g] as String).equals(oldD0)) { gap = g; break; }
        }
        if (gap < 0) { return; }
        var hist = [morning];
        var labels = [];
        for (var j = 0; j < n; j++) {
            var ds = keys[j] as String;   // "YYYY-MM-DD" -> den v mesiaci
            labels.add((ds.substring(8, 10).toNumber() as Number).format("%d"));
            if (j == 0) { continue; }
            var oi = j - gap;
            if (oi >= 0 && oi < (oldHist as Array).size()) {
                hist.add((oldHist as Array)[oi]);
            } else {
                hist.add(null);
            }
        }
        result.put("hist", hist);
        result.put("histDays", labels);
    }
}

// Sluzba, ktoru system spusti na pozadi (udalost zobudenia, aktivity alebo casovac).
(:background)
class ReadinessService extends System.ServiceDelegate {

    hidden var _job;
    hidden var _kind = ReadinessSchedule.AFTER_WAKE;

    function initialize() {
        ServiceDelegate.initialize();
    }

    // Naplanovana synchronizacia.
    function onTemporalEvent() as Void {
        var k = Application.Storage.getValue("bgKind");
        if (k instanceof Lang.Number) { _kind = k; }
        System.println("bg: start, druh " + _kind);
        _job = new ReadinessSyncJob(_kind, method(:onDone));
        _job.start();
    }

    function onDone(ok as Boolean, retry as Boolean) as Void {
        System.println("bg: hotovo, ok=" + ok + ", opakovat=" + retry);
        ReadinessSchedule.note(ok ? (retry ? "sync ok, spanok chyba" : "sync ok") : "sync zlyhal");
        // rano rychle opakovanie, inak poistka o ~3 h
        if (retry && ReadinessSchedule.retryAllowed()) {
            ReadinessSchedule.arm(ReadinessSchedule.RETRY);
        } else {
            ReadinessSchedule.arm(ReadinessSchedule.IDLE);
        }
        Background.exit({ "synced" => ok });
    }

    // Spanok, HRV a pokojovy tep sa zapisu pri zobudeni, ale do intervals.icu pridu az po
    // synchronizacii hodiniek s Garmin Connect - preto sa stahuje s oneskorenim.
    function onWakeTime() as Void {
        System.println("bg: prisla udalost zobudenia");
        ReadinessSchedule.note("udalost: zobudenie");
        ReadinessSchedule.arm(ReadinessSchedule.AFTER_WAKE);
        Background.exit(null);
    }

    // Po aktivite sa zmeni fitness/unava (CTL/ATL), ale intervals.icu ju dostane s oneskorenim.
    function onActivityCompleted(activity as Dictionary) as Void {
        System.println("bg: prisla udalost aktivity");
        ReadinessSchedule.note("udalost: aktivita");
        ReadinessSchedule.arm(ReadinessSchedule.AFTER_ACTIVITY);
        Background.exit(null);
    }
}
