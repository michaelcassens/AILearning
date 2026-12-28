import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class GrizApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new GrizView(), new GrizDelegate()];
    }

    // On-watch settings: shows up as "Customize" when you long-press the face, even for sideloaded copies.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var current = Application.Properties.getValue("LogoColor");
        if (current == null || !(current instanceof Number)) { current = 3; }

        var names = ["Maroon", "Orange", "Black and Silver", "Auto (changes daily)"];
        var menu = new WatchUi.Menu2({:title => "Colorway"});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], (i == current) ? "Selected" : null, i, {}));
        }
        return [menu, new GrizSettingsDelegate()];
    }

    // Called when the colorway is changed in the Connect IQ / Garmin Connect settings.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
