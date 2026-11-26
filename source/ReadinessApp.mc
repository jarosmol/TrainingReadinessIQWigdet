import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ReadinessApp extends Application.AppBase {

    var _view = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
    }

    function onStop(state) {
    }

    function getInitialView() {
        // udalosti pre aktualizaciu na pozadi (po zobudeni a po aktivite)
        ReadinessSchedule.registerEvents();
        _view = new ReadinessView();
        return [_view, new ReadinessDelegate(_view)];
    }

    // Glance pre hodinky so zoznamom glances (napr. Forerunner 255, Venu 3).
    (:glance)
    function getGlanceView() {
        return [new ReadinessGlance()];
    }

    // Sluzba na pozadi (BackgroundSync.mc): po zobudeni a po aktivite stiahne nove data.
    (:background)
    function getServiceDelegate() {
        return [new ReadinessService()];
    }

    // Pozadie dokoncilo synchronizaciu: ak je widget otvoreny, zobrazi nove skore.
    function onBackgroundData(data) {
        if (_view != null) {
            _view.reloadFromCache();
        }
        WatchUi.requestUpdate();
    }

    // Po zmene nastaveni (napr. API kluca) nacitaj data znova.
    function onSettingsChanged() {
        if (_view != null) {
            _view.refresh(true);
        }
        WatchUi.requestUpdate();
    }
}
