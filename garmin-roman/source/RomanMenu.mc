import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module Change {
    const NAMES = ["Each wrist raise", "Every minute", "Every 5 minutes", "Every hour"];

    function current() as Number {
        var value = Application.Properties.getValue("Change");
        if (value instanceof Number && value >= 0 && value < NAMES.size()) {
            return value;
        }
        return 1;
    }
}

class RomanMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => "Roman Sky" });
        addItem(new WatchUi.MenuItem("Change picture", Change.NAMES[Change.current()], "Change", {}));
    }
}

class RomanMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var next = (Change.current() + 1) % Change.NAMES.size();
        Application.Properties.setValue("Change", next);
        item.setSubLabel(Change.NAMES[next]);
        WatchUi.requestUpdate();
    }
}
