import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Tap the watch face to step through the four looks on the watch itself:
// Sleeping Giant / Kona Dusk, Sleeping Giant / Trade Wind, Diamond Head / Kona Dusk, Diamond Head / Trade Wind.
// This works even when the app was sideloaded and its settings do not show in the phone app.
class AlohaDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var scene = Application.Properties.getValue("Scene");
        var palette = Application.Properties.getValue("Palette");
        if (scene == null || !(scene instanceof Number)) { scene = 0; }
        if (palette == null || !(palette instanceof Number)) { palette = 0; }

        var next = (scene * 2 + palette + 1) % 4;
        Application.Properties.setValue("Scene", next / 2);
        Application.Properties.setValue("Palette", next % 2);
        WatchUi.requestUpdate();
        return true;
    }
}
