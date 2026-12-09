import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;

// Vypocet skore pripravenosti (0-100) z dennych wellness dat intervals.icu.
//
// Zlozky a vahy:
//   Forma   35 %  - TSB v % z CTL (fitness - unava), pocita intervals.icu zo vsetkych aktivit
//   HRV     30 %  - nocna HRV vs. vlastny priemer za ~4 tyzdne (z-skore)
//   Spanok  20 %  - skore spanku z hodiniek, inak dlzka spanku
//   Pokojovy tep 15 % - vs. vlastny priemer (vyssi = horsie)
//   Body Battery 20 % - ranne maximum, IBA ak chyba HRV (napr. Vivoactive 4S)
// Ak niektora zlozka chyba (napr. Vivoactive 4S nema HRV), vahy sa prepocitaju
// medzi dostupne zlozky.
(:background)
module ReadinessCalc {

    const W_FORM = 0.35;
    const W_HRV = 0.30;
    const W_SLEEP = 0.20;
    const W_RHR = 0.15;
    const W_BB = 0.20;
    // Pokles sviezosti pocas dna (dnesny trening): aktualne skore sviezosti = ranne skore
    // minus tolko bodov za kazde percento poklesu (nikdy viac nez podla tabulky). Vdaka tomu
    // sa trening prejavi aj pri vysokej sviezosti nad +10 %, kde je tabulka na maxime 95.
    const DROP_PTS = 1.5;    // Body Battery iba namiesto HRV (prekryva sa so spankom)
    const BASE_DAYS = 27;     // baseline HRV a tepu = predchadzajucich 27 dni (~4 tyzdne)
    const K_CTL = 0.976472;   // exp(-1/42): denny pokles fitness (intervals.icu)
    const K_ATL = 0.866878;   // exp(-1/7):  denny pokles unavy
    const MIN_BASELINE = 6;   // HRV / tep sa zapocita od 7. namerane dna (dnes + 6 predoslych dni)

    function clamp(x, lo, hi) {
        if (x < lo) { return lo; }
        if (x > hi) { return hi; }
        return x;
    }

    // Linearna interpolacia, xs vzostupne.
    function interp(x, xs, ys) {
        if (x <= xs[0]) { return ys[0]; }
        var n = xs.size();
        if (x >= xs[n - 1]) { return ys[n - 1]; }
        for (var i = 1; i < n; i++) {
            if (x <= xs[i]) {
                var t = (x - xs[i - 1]) / (xs[i] - xs[i - 1]);
                return ys[i - 1] + t * (ys[i] - ys[i - 1]);
            }
        }
        return ys[n - 1];
    }

    // [priemer, smerodajna odchylka]
    function meanSd(values) {
        var n = values.size();
        var sum = 0.0;
        for (var i = 0; i < n; i++) { sum += values[i]; }
        var mean = sum / n;
        var sq = 0.0;
        for (var j = 0; j < n; j++) {
            var d = values[j] - mean;
            sq += d * d;
        }
        var sd = (n > 1) ? Math.sqrt(sq / (n - 1)) : 0.0;
        return [mean, sd];
    }

    function formScore(ctl, atl) {
        if (ctl == null || atl == null) { return null; }
        if (ctl < 1.0) { return null; }
        var pct = (ctl - atl) / ctl * 100.0;
        // pasma podla zon intervals.icu: -10 az -30 % je "optimalny" trening,
        // preto sa tam penalizuje miernejsie; pod -30 % (vysoke riziko) skore rychlo klesa
        return interp(pct,
            [-50.0, -40.0, -30.0, -20.0, -10.0, 0.0, 10.0],
            [ 10.0,  25.0,  45.0,  60.0,  75.0, 85.0, 95.0]);
    }

    function hrvScore(today, baseline) {
        if (today == null || baseline.size() < MIN_BASELINE) { return null; }
        var ms = meanSd(baseline);
        return hrvFromStats(today, ms[0], ms[1]);
    }

    function rhrScore(today, baseline) {
        if (today == null || baseline.size() < MIN_BASELINE) { return null; }
        var ms = meanSd(baseline);
        return rhrFromStats(today, ms[0], ms[1]);
    }

    function hrvFromStats(today, mean, sd) {
        var floor = mean * 0.05;
        if (sd < floor) { sd = floor; }
        if (sd <= 0.0) { return null; }
        var z = (today - mean) / sd;
        return clamp(85.0 + 25.0 * z, 5.0, 100.0);
    }

    function rhrFromStats(today, mean, sd) {
        if (sd < 1.0) { sd = 1.0; }
        var z = (today - mean) / sd;
        return clamp(85.0 - 25.0 * z, 5.0, 100.0);
    }

    // Skore z klzaveho okna: w = [pocet, sucet, sucet stvorcov] predoslych dni.
    function windowScore(today, w, isHrv) {
        var n = w[0];
        if (today == null || n < MIN_BASELINE) { return null; }
        var mean = w[1] / n;
        var v = (n > 1) ? (w[2] - w[1] * w[1] / n) / (n - 1) : 0.0;
        var sd = (v > 0.0) ? Math.sqrt(v) : 0.0;
        return isHrv ? hrvFromStats(today, mean, sd) : rhrFromStats(today, mean, sd);
    }

    // Pridanie (sign = 1) / odobratie (sign = -1) hodnoty v klzavom okne.
    function windowAdd(w, v, sign) {
        if (v == null) { return; }
        w[0] = w[0] + sign;
        w[1] = w[1] + sign * v;
        w[2] = w[2] + sign * v * v;
    }

    function sleepScoreFrom(score, secs) {
        if (score != null) { return clamp(score, 0.0, 100.0); }
        if (secs != null && secs > 0) {
            return interp(secs / 3600.0,
                [4.0, 5.0, 6.0, 7.0, 8.0],
                [20.0, 40.0, 65.0, 85.0, 100.0]);
        }
        return null;
    }

    // Hodnota z pola dna; index: 0 hrv, 1 rhr, 2 sleepSecs, 3 sleepScore, 4 ctl, 5 atl
    function field(days, key, idx) {
        if (key == null || !days.hasKey(key)) { return null; }
        return days[key][idx];
    }

    // Najnovsi z dvoch dni (dnes, vcera), ktory ma danu hodnotu.
    function pickDay(days, today, yest, idx) {
        if (field(days, today, idx) != null) { return today; }
        if (field(days, yest, idx) != null) { return yest; }
        return null;
    }

    // Baseline zlozky idx z dni keys[from..to) okrem dna skipKey.
    function baselineWindow(days, keys, from, to, skipKey, idx) {
        var out = [];
        var end = to < keys.size() ? to : keys.size();
        for (var j = from; j < end; j++) {
            var k = keys[j];
            if (skipKey != null && k.equals(skipKey)) { continue; }
            var v = field(days, k, idx);
            if (v != null) { out.add(v); }
        }
        return out;
    }

    // Sviezost RANO dna keys[i] (pred dnesnym treningom): vcerajsie fitness a unava
    // znizene o jeden den rovnako ako v intervals.icu (exponencialny pokles, 42 a 7 dni).
    // Vrati [skore, percento] alebo [null, null].
    function morningForm(days, keys, i) {
        if (i + 1 >= keys.size()) { return [null, null]; }
        var ctl = field(days, keys[i + 1], 4);
        var atl = field(days, keys[i + 1], 5);
        if (ctl == null || atl == null) { return [null, null]; }
        ctl = ctl * K_CTL;
        atl = atl * K_ATL;
        var sc = formScore(ctl, atl);
        if (sc == null) { return [null, null]; }
        return [sc, (ctl - atl) / ctl * 100.0];
    }

    // Rezim rekonvalescencie (nastavenia "recoveryFrom" a "recoveryTo", format RRRR-MM-DD):
    // pre dni v tomto obdobi sa sviezost do skore nepocita (po operacii / chorobe / zraneni
    // bez treningu sviezost stale stupa na maximum a skore by neprimerane zvysovala).
    // Prazdne "od" = rezim vypnuty, prazdne "do" = trva dalej. Plati aj pre historiu.
    function prop(key) {
        try {
            var v = Application.Properties.getValue(key);
            if (v instanceof Lang.String) { return v; }
        } catch (e) {
        }
        return "";
    }

    function recoveryRange() {
        return [prop("recoveryFrom"), prop("recoveryTo")];
    }

    function inRecovery(dateKey, range) {
        var from = range[0] as String;
        var to = range[1] as String;
        if (from.length() != 10 || (dateKey as String).compareTo(from) < 0) { return false; }
        if (to.length() == 10 && (dateKey as String).compareTo(to) > 0) { return false; }
        return true;
    }

    // Vazeny priemer dostupnych zloziek. parts: [[skore alebo null, vaha], ...],
    // prvy prvok musi byt forma. Vrati [celkove skore alebo null, pocet zloziek].
    function combine(parts) {
        var sum = 0.0;
        var wsum = 0.0;
        var count = 0;
        for (var i = 0; i < parts.size(); i++) {
            if (parts[i][0] != null && parts[i][1] > 0) {
                sum += parts[i][0] * parts[i][1];
                wsum += parts[i][1];
                count++;
            }
        }
        if (count >= 2 || (count == 1 && parts[0][0] != null && parts[0][1] > 0)) {
            return [sum / wsum, count];
        }
        return [null, count];
    }

    // Body Battery (ranne maximum) -> skore. Pouziva sa iba ako nahrada HRV.
    function bodyBatteryScore(peak) {
        if (peak == null) { return null; }
        return interp(peak,
            [30.0, 50.0, 70.0, 85.0, 95.0],
            [10.0, 40.0, 70.0, 90.0, 100.0]);
    }

    // days: Dictionary "YYYY-MM-DD" -> [hrv, rhr, sleepSecs, sleepScore, ctl, atl] (Float alebo null)
    // keys: datumy od dnes (keys[0]) dozadu.
    // bbPeak: ranne maximum Body Battery z hodiniek (alebo null).
    // Vrati Dictionary s celkovym skore a zlozkami (vhodne na ulozenie do Storage).
    function compute(days, keys, bbPeak) {
        var today = keys[0];
        var yest = keys[1];
        var rec = inRecovery(today, recoveryRange());
        var wf = rec ? 0.0 : W_FORM;
        // dni v rezime rekonvalescencie (index 0 = dnes) - na podciarknutie v grafoch historie
        var rng0 = recoveryRange();
        var recDays = [];
        for (var q = 0; q < 30 && q < keys.size(); q++) {
            recDays.add(inRecovery(keys[q], rng0));
        }

        // Forma
        var fDay = pickDay(days, today, yest, 4);
        var ctl = field(days, fDay, 4);
        var atl = field(days, fDay, 5);
        var fScore = formScore(ctl, atl);
        var fPct = null;
        if (fScore != null) { fPct = (ctl - atl) / ctl * 100.0; }
        // Sviezost rano (bez dnesnych treningov)
        var mf = morningForm(days, keys, 0);
        if (fDay != today) {   // pickDay vracia ten isty objekt, staci porovnat referenciu
            // dnesny zaznam este nie je - aktualny stav = ranny
            fScore = mf[0];
            fPct = mf[1];
        } else if (fScore != null && fPct != null && mf[0] != null && mf[1] != null) {
            var drop = mf[1] - fPct;
            if (drop > 0) {
                var alt = mf[0] - DROP_PTS * drop;
                if (alt < 5.0) { alt = 5.0; }
                if (alt < fScore) { fScore = alt; }
            }
        }

        // HRV
        var hDay = pickDay(days, today, yest, 0);
        var hVal = field(days, hDay, 0);
        var hBase = baselineWindow(days, keys, 0, BASE_DAYS + 1, hDay, 0);
        var hScore = hrvScore(hVal, hBase);
        var hMean = (hBase.size() > 0) ? meanSd(hBase)[0] : null;

        // Body Battery - iba ak HRV skore chyba (hodinky HRV nemeraju alebo este
        // nie je dost dni). Body Battery sa pocita aj z HRV, preto nikdy oboje naraz.
        var bScore = null;
        if (hScore == null) { bScore = bodyBatteryScore(bbPeak); }

        // Pokojovy tep
        var rDay = pickDay(days, today, yest, 1);
        var rVal = field(days, rDay, 1);
        var rBase = baselineWindow(days, keys, 0, BASE_DAYS + 1, rDay, 1);
        var rScore = rhrScore(rVal, rBase);
        var rMean = (rBase.size() > 0) ? meanSd(rBase)[0] : null;

        // Spanok (iba z poslednej noci = dnesny zaznam, pripadne vcerajsi)
        var sDay = pickDay(days, today, yest, 2);
        if (sDay == null) { sDay = pickDay(days, today, yest, 3); }
        var sSecs = field(days, sDay, 2);
        var sSc = field(days, sDay, 3);
        var sScore = sleepScoreFrom(sSc, sSecs);

        var c = combine([[fScore, wf], [hScore, W_HRV], [bScore, W_BB],
                         [sScore, W_SLEEP], [rScore, W_RHR]]);
        // Ranne skore: rovnake zlozky, iba sviezost bez dnesnych treningov
        var m = combine([[mf[0], wf], [hScore, W_HRV], [bScore, W_BB],
                         [sScore, W_SLEEP], [rScore, W_RHR]]);

        return {
            "score" => c[0],
            "rec" => rec,
            "recDays" => recDays,
            "n" => c[1],
            "morning" => [m[0], mf[1], mf[0]],   // ranne skore, ranna sviezost %, jej skore
            "form" => [fScore, fPct],
            "hrv" => [hScore, hVal, hMean, hBase.size()],
            "bb" => [bScore, bbPeak],
            "sleep" => [sScore, sSecs, sSc],
            "rhr" => [rScore, rVal, rMean, rBase.size()]
        };
    }

    // RANNE skore za poslednych n dni: index 0 = dnes (volajuci ho nahradi rannym skore
    // z compute()). Pre kazdy den: sviezost rano toho dna, spanok, HRV a tep toho dna
    // porovnane s 27 predchadzajucimi dnami. bbPeaks: datum -> ranne maximum Body Battery
    // (pouzije sa, iba ak chyba HRV skore).
    // Baseline sa pocita klzavym oknom (sucty), nie opakovane pre kazdy den - inak by
    // vypocet na hodinkach trval prilis dlho (Watchdog Tripped Error).
    function history(days, keys, n, bbPeaks) {
        var total = keys.size();
        var rng = recoveryRange();
        var hv = new [total];
        var rv = new [total];
        for (var k = 0; k < total; k++) {
            hv[k] = field(days, keys[k], 0);
            rv[k] = field(days, keys[k], 1);
        }
        // okno pre den 0: indexy 1 .. BASE_DAYS
        var hw = [0, 0.0, 0.0];
        var rw = [0, 0.0, 0.0];
        for (var m = 1; m <= BASE_DAYS && m < total; m++) {
            windowAdd(hw, hv[m], 1);
            windowAdd(rw, rv[m], 1);
        }
        var out = [];
        for (var i = 0; i < n; i++) {
            if (i > 0) {
                // posun okna: odober den i, pridaj den i + BASE_DAYS
                windowAdd(hw, hv[i], -1);
                windowAdd(rw, rv[i], -1);
                var add = i + BASE_DAYS;
                if (add < total) {
                    windowAdd(hw, hv[add], 1);
                    windowAdd(rw, rv[add], 1);
                }
            }
            var d = keys[i];
            var wf = inRecovery(d, rng) ? 0.0 : W_FORM;
            var mf = morningForm(days, keys, i);
            var hScore = windowScore(hv[i], hw, true);
            var rScore = windowScore(rv[i], rw, false);
            var sScore = sleepScoreFrom(field(days, d, 3), field(days, d, 2));
            var bScore = (hScore == null) ? bodyBatteryScore(bbPeaks.get(d)) : null;
            out.add(combine([[mf[0], wf], [hScore, W_HRV], [bScore, W_BB],
                             [sScore, W_SLEEP], [rScore, W_RHR]])[0]);
        }
        return out;
    }
}
