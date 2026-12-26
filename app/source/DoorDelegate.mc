import Toybox.Lang;
import Toybox.WatchUi;

// Touch only. On the FR955 a screen tap also fires onSelect, so no key or
// behaviour carries an action of its own; BACK exits.
class DoorDelegate extends WatchUi.BehaviorDelegate {
    private var _c as DoorController;

    function initialize(controller as DoorController) {
        BehaviorDelegate.initialize();
        _c = controller;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var xy = evt.getCoordinates();
        _c.onTap(xy[0], xy[1]);
        WatchUi.requestUpdate();
        return true;
    }

    function onSelect() as Boolean { return true; }
    function onNextPage() as Boolean { return true; }
    function onPreviousPage() as Boolean { return true; }
    function onMenu() as Boolean { return true; }
    function onBack() as Boolean { return false; }
}
