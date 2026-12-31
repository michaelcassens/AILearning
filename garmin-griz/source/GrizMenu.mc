import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module Colorway {
    const NAMES = ["Maroon and Silver", "Silver Dial", "White and Maroon", "Blackout", "Copper Throwback"];

    function current() as Number {
        var value = Application.Properties.getValue("Colorway");
        if (value instanceof Number && value >= 0 && value < NAMES.size()) {
            return value;
        }
        return 0;
    }
}

class GrizMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => "Griz Chrono" });
        addItem(new WatchUi.MenuItem("Colorway", Colorway.NAMES[Colorway.current()], "Colorway", {}));
    }
}

class GrizMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    // Each press moves to the next colorway and saves it.
    function onSelect(item as WatchUi.MenuItem) as Void {
        var next = (Colorway.current() + 1) % Colorway.NAMES.size();
        Application.Properties.setValue("Colorway", next);
        item.setSubLabel(Colorway.NAMES[next]);
        WatchUi.requestUpdate();
    }
}
