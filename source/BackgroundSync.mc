import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.StringUtil;
import Toybox.System;
import Toybox.Time;

// Aktualizacia skore na pozadi, aby glance ukazoval cerstve cislo aj bez otvorenia widgetu.
//
// Neprebieha pravidelne podla hodin, ale podla udalosti (vzor: intervals-glances):
//   - po zobudeni:          o ~45 min (data musia prejst hodinky -> Garmin Connect -> intervals.icu)
//   - po dokonceni aktivity: o ~20 min (zmeni sa sviezost CTL/ATL)
//   - jeden opakovany pokus: o 90 min, ak sa nepodarilo stiahnut alebo dnesny spanok este chyba
// Vzdy existuje najviac jedna naplanovana udalost (Background.registerForTemporalEvent).
// Prve velke stiahnutie (63 dni, historia) robi stale widget v popredi - pozadie iba
// doplna posledne dni a prepocita skore. Widget pri otvoreni obnovuje data ako doteraz.

(:background)
module ReadinessSchedule {

    const AFTER_WAKE = 0;
    const AFTER_ACTIVITY = 1;
    const RETRY = 2;

    const DELAY = [45 * 60, 20 * 60, 90 * 60] as Array<Number>;
    // nahodny posun podla hodiniek, aby tisice hodiniek nevolalo API v rovnakej minute
    const SPREAD = [10 * 60, 5 * 60, 0] as Array<Number>;
    // systemove minimum pre casovac je 5 minut
    const MIN_DELAY = 6 * 60;

    // Zaregistruje udalosti zobudenia a dokoncenia aktivity (zostavaju ulozene v hodinkach).
    // Vola sa pri otvoreni widgetu. Na starsich hodinkach (Connect IQ < 3.2) sa nerobi nic.
    function registerEvents() {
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
        try {
            Background.registerForTemporalEvent(at);
            Application.Storage.setValue("bgKind", kind);
            System.println("bg: naplanene, druh " + kind + ", o " + (delay / 60) + " min");
        } catch (e) {
            // napr. prilis skoro po predchadzajucej udalosti - dalsia udalost to dobehne
            System.println("bg: plan zlyhal: " + e.getErrorMessage());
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
            _done.invoke(false, _kind != ReadinessSchedule.RETRY);
            return;
        }
        var body = data as Object or Null;
        if (!(body instanceof Lang.Array)) {
            _done.invoke(false, _kind != ReadinessSchedule.RETRY);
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
        _done.invoke(true, _kind == ReadinessSchedule.AFTER_WAKE && sleepMissing);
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
        if (retry) { ReadinessSchedule.arm(ReadinessSchedule.RETRY); }
        Background.exit({ "synced" => ok });
    }

    // Spanok, HRV a pokojovy tep sa zapisu pri zobudeni, ale do intervals.icu pridu az po
    // synchronizacii hodiniek s Garmin Connect - preto sa stahuje s oneskorenim.
    function onWakeTime() as Void {
        System.println("bg: prisla udalost zobudenia");
        ReadinessSchedule.arm(ReadinessSchedule.AFTER_WAKE);
        Background.exit(null);
    }

    // Po aktivite sa zmeni fitness/unava (CTL/ATL), ale intervals.icu ju dostane s oneskorenim.
    function onActivityCompleted(activity as Dictionary) as Void {
        System.println("bg: prisla udalost aktivity");
        ReadinessSchedule.arm(ReadinessSchedule.AFTER_ACTIVITY);
        Background.exit(null);
    }
}
