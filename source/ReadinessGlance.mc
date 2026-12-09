import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Glance (riadok v zozname widgetov na hodinkach s glances, napr. Forerunner 255).
// Vzhlad: nadpis, pod nim ciara ako prstenec na prvej obrazovke (farba pasma, svetlosivy usek
// po ranne skore), pod nou biele skore, "/ranne skore" a slovo pasma vo farbe pasma.
// Nema vlastne stahovanie dat - ukazuje posledne skore, ktore ulozil widget
// (Application.Storage "cache"). Hodinky bez glances (vivoactive 4S) ho nepouziju.
(:glance)
class ReadinessGlance extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    // Rovnake pasma a farby ako ReadinessView.scoreColor (paleta MIP displejov)
    static function colorFor(s) {
        if (s >= 95) { return 0xAA55FF; }
        if (s >= 75) { return 0x00AAFF; }
        if (s >= 50) { return 0x55FF55; }
        if (s >= 25) { return 0xFFAA00; }
        return 0xFF0000;
    }

    static function labelFor(s) {
        if (s >= 95) { return WatchUi.loadResource(Rez.Strings.LblPrime); }
        if (s >= 75) { return WatchUi.loadResource(Rez.Strings.LblHigh); }
        if (s >= 50) { return WatchUi.loadResource(Rez.Strings.LblModerate); }
        if (s >= 25) { return WatchUi.loadResource(Rez.Strings.LblLow); }
        return WatchUi.loadResource(Rez.Strings.LblPoor);
    }

    function onUpdate(dc) {
        var score = null;
        var morning = null;
        var rec = false;
        var cached = Application.Storage.getValue("cache");
        if (cached instanceof Lang.Dictionary) {
            var res = cached["res"];
            if (res instanceof Lang.Dictionary) {
                rec = res["rec"] == true;
                var sv = res["score"];
                if (sv instanceof Lang.Float) {
                    score = (sv + 0.5).toNumber();
                }
                var m = res["morning"];
                if (m instanceof Lang.Array && m.size() > 0) {
                    var m0 = m[0];
                    if (m0 instanceof Lang.Float) {
                        morning = (m0 + 0.5).toNumber();
                    }
                }
            }
        }

        var w = dc.getWidth();
        var h = dc.getHeight();
        var vl = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        // Pismo sa vyberie podla vysky glance (FR255 ma nizsi glance nez Venu 3):
        // nadpis + ciara + riadok so skore sa musia zmestit, inak sa pouzije mensie pismo.
        var barH = (h * 7 / 100 > 3) ? h * 7 / 100 : 3;
        var gap = (h * 4 / 100 > 2) ? h * 4 / 100 : 2;
        var tfont = Graphics.FONT_TINY;
        var sfont = Graphics.FONT_SMALL;
        if (dc.getFontHeight(tfont) + dc.getFontHeight(sfont) + barH + 2 * gap > h) {
            tfont = Graphics.FONT_XTINY;
            sfont = Graphics.FONT_TINY;
        }
        if (dc.getFontHeight(tfont) + dc.getFontHeight(sfont) + barH + 2 * gap > h) {
            sfont = Graphics.FONT_XTINY;
        }
        var th = dc.getFontHeight(tfont);
        var sh = dc.getFontHeight(sfont);
        var top = (h - (th + barH + sh + 2 * gap)) / 2;
        if (top < 0) { top = 0; }
        var titleY = top + th / 2;
        var barY = top + th + gap;
        var lineY = barY + barH + gap + sh / 2;

        // nadpis
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, titleY, tfont, WatchUi.loadResource(rec ? Rez.Strings.TitleRec : Rez.Strings.Title), vl);

        // ciara ako prstenec na prvej obrazovke: tmava stopa na celu sirku,
        // svetlosivy usek po ranne skore (iba ak je vyssie ako aktualne), farebny usek po skore
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, barY, w, barH);

        if (score == null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, lineY, Graphics.FONT_XTINY,
                WatchUi.loadResource(Rez.Strings.LblNoData), vl);
            return;
        }

        var color = colorFor(score);
        var sc = score as Number;
        if (sc > 100) { sc = 100; }
        if (morning != null && morning - score > 2) {
            var mo = morning as Number;
            if (mo > 100) { mo = 100; }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, barY, w * mo / 100, barH);
        }
        if (sc > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, barY, w * sc / 100, barH);
        }

        // "66 /87 Moderate": skore biele, ranne skore (ak sa lisi) bledo, popis vo farbe pasma
        var text = score.format("%d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, lineY, sfont, text, vl);
        var x = dc.getTextWidthInPixels(text, sfont) + 4;

        if (morning != null && (morning - score > 2 || score - morning > 2)) {
            var mText = "/" + morning.format("%d");
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, lineY, Graphics.FONT_XTINY, mText, vl);
            x += dc.getTextWidthInPixels(mText, Graphics.FONT_XTINY) + 6;
        } else {
            x += 4;
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, lineY, Graphics.FONT_XTINY, labelFor(score), vl);
    }
}
