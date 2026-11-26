import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Spolocne pomocne funkcie pre widget (popredie) aj sluzbu na pozadi (BackgroundSync.mc).
// Anotacia (:background) znamena, ze sa modul kompiluje aj do procesu na pozadi,
// ktory ma mensiu pamat - preto tu nie je nic o grafike (WatchUi) ani o senzoroch.
(:background)
module ReadinessDays {

    // Kolko poslednych dni sa ulozi do Storage "recent" pre pozadie. Staci na vypocet skore
    // (dnes + baseline 27 dni, pri posune o den este o jeden). Historiu 30 dni si pozadie
    // berie z cache a len ju posunie.
    const RECENT_DAYS = 30;

    function dateStr(daysAgo) {
        var t = Time.now().subtract(new Time.Duration(daysAgo * 86400));
        var i = Gregorian.info(t, Time.FORMAT_SHORT);
        return i.year.format("%04d") + "-" + i.month.format("%02d") + "-" + i.day.format("%02d");
    }

    function readSetting(key) {
        var v = Application.Properties.getValue(key);
        if (v == null) { return ""; }
        return v.toString();
    }

    function num(rec, name) {
        var v = rec[name];
        if (v == null) { return null; }
        if (v instanceof Lang.Number || v instanceof Lang.Float ||
            v instanceof Lang.Long || v instanceof Lang.Double) {
            return v.toFloat();
        }
        return null;
    }

    // Zaznamy z intervals.icu (JSON pole) -> days: datum -> [hrv, rhr, sleepSecs, sleepScore, ctl, atl]
    // (rovnaka struktura ako DataFetcher.parseRecords)
    function parseInto(days, data) {
        for (var i = 0; i < data.size(); i++) {
            var rec = data[i];
            if (!(rec instanceof Lang.Dictionary)) { continue; }
            var id = rec["id"];
            if (id == null) { continue; }
            days.put(id.toString(), [
                num(rec, "hrv"),
                num(rec, "restingHR"),
                num(rec, "sleepSecs"),
                num(rec, "sleepScore"),
                num(rec, "ctl"),
                num(rec, "atl")
            ]);
        }
    }

    // Ma den v datach intervals.icu spanok (dlzku alebo skore)?
    function hasSleep(days, date) {
        if (days == null || !days.hasKey(date)) { return false; }
        var rec = days[date];
        return rec[2] != null || rec[3] != null;
    }

    // Novy den zacina az novym spankom: po polnoci (do 12:00), kym intervals.icu nema dnesny
    // spanok, ale vcerajsi ma, sa ako "dnes" berie este vcerajsok. Vrati 1 (posun) alebo 0.
    function shiftFor(days) {
        var secs = Time.now().value() - Time.today().value();
        if (secs < 12 * 3600 && !hasSleep(days, dateStr(0)) && hasSleep(days, dateStr(1))) {
            return 1;
        }
        return 0;
    }

    // Datumy od "dnes" (po posune) dozadu: count - shift poloziek.
    function keysFor(count, shift) {
        var keys = [] as Array<String>;
        for (var k = 0; k < count - shift; k++) {
            keys.add(dateStr(k + shift) as String);
        }
        return keys;
    }

    // Posledne dni (RECENT_DAYS) zo stiahnutych dat -> Storage "recent".
    function saveRecent(days) {
        var out = {};
        for (var k = 0; k < RECENT_DAYS; k++) {
            var key = dateStr(k);
            if (days.hasKey(key)) { out.put(key, days[key]); }
        }
        Application.Storage.setValue("recent", out);
    }

    function loadRecent() {
        var r = Application.Storage.getValue("recent");
        if (r instanceof Lang.Dictionary) { return r; }
        return {};
    }

    // Ranne maximum Body Battery iba z Storage (proces na pozadi nesiaha na SensorHistory).
    // Pouziva sa len na hodinkach bez HRV; ulozilo ho widget pri poslednom otvoreni.
    function bodyBatteryStored(date) {
        var stored = Application.Storage.getValue("bbPeak");
        if (stored instanceof Lang.Dictionary) {
            var d = stored["d"] as String or Null;
            if (d != null && d.equals(date)) { return stored["v"]; }
        }
        var h = Application.Storage.getValue("bbHist");
        if (h instanceof Lang.Dictionary && h.hasKey(date)) { return h[date]; }
        return null;
    }
}
