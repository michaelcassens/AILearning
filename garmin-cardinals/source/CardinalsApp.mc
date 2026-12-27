import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CardinalsApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [ new CardinalsView() ];
    }

    // On-watch menu, so no phone app is needed to change the look.
    function getSettingsView() {
        return [ new CardinalsMenu(), new CardinalsMenuDelegate() ];
    }

    // Redraw when the colorway or style changes in Garmin Connect.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
