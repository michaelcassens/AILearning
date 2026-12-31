import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class GrizApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [ new GrizView() ];
    }

    // On-watch menu, so no phone app is needed.
    function getSettingsView() {
        return [ new GrizMenu(), new GrizMenuDelegate() ];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
