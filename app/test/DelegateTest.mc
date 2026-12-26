import Toybox.Lang;
import Toybox.Test;

// On the FR955 a screen tap is offered to onSelect first and reaches onTap
// only if onSelect does not consume it (found on the watch, 2026-12-26).
(:test)
function delegateLetsTapsReachOnTap(l as Logger) as Boolean {
    var d = new DoorDelegate(new DoorController(new FakeIo()));
    T.same(false, d.onSelect());
    return true;
}
