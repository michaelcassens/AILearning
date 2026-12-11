import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class AlohaApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new AlohaView(), new AlohaDelegate()];
    }

    // Called when the scene or palette is changed in the Connect IQ / Garmin Connect settings.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
