import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Tap the watch face to step through the logo colors: Maroon, Orange, Silver.
// Works for sideloaded copies, whose settings usually don't show in the phone app.
class GrizDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var c = Application.Properties.getValue("LogoColor");
        if (c == null || !(c instanceof Number)) { c = 0; }
        Application.Properties.setValue("LogoColor", (c + 1) % 3);
        WatchUi.requestUpdate();
        return true;
    }
}
