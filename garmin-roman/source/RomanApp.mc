import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RomanApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [ new RomanView() ];
    }

    // On-watch menu, so no phone app is needed.
    function getSettingsView() {
        return [ new RomanMenu(), new RomanMenuDelegate() ];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
