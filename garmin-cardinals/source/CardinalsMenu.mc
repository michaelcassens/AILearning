import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Names in the same order as the setting values.
module Choices {
    function names(key as String) as Array<String> {
        if (key.equals("Colorway")) {
            return ["Classic White", "Road Gray", "Navy", "Cream Throwback", "Powder Blue", "Midnight"];
        }
        return ["Analog", "Digital"];
    }

    function current(key as String) as Number {
        var value = Application.Properties.getValue(key);
        if (value instanceof Number && value >= 0 && value < names(key).size()) {
            return value;
        }
        return 0;
    }
}

class CardinalsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => "Look" });
        var keys = ["Colorway", "Style"];
        for (var i = 0; i < keys.size(); i++) {
            var key = keys[i];
            addItem(new WatchUi.MenuItem(key, Choices.names(key)[Choices.current(key)], key, {}));
        }
    }
}

class CardinalsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    // Each press moves to the next choice and saves it.
    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        var names = Choices.names(key);
        var next = (Choices.current(key) + 1) % names.size();
        Application.Properties.setValue(key, next);
        item.setSubLabel(names[next]);
        WatchUi.requestUpdate();
    }
}
