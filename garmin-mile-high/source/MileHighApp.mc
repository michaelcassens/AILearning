import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class MileHighApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [ new MileHighView() ];
    }

    // Redraw when the colorway or style changes in Garmin Connect.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
