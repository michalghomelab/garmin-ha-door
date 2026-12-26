import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class DoorApp extends Application.AppBase {
    private var _controller as DoorController;

    function initialize() {
        AppBase.initialize();
        _controller = new DoorController(new StubIo());
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new DoorView(_controller), new DoorDelegate(_controller)];
    }
}

// Temporary io until the network layer exists: never sends anything.
class StubIo {
    function initialize() {}
    function now() as Number { return System.getTimer(); }
    function phoneConnected() as Boolean { return false; }
    function readSettings() as Dictionary { return Settings.read(); }
    function sendPhone(action as Symbol, cfg as Dictionary, done as Method) as Void {}
    function startWifi(action as Symbol, cfg as Dictionary, done as Method) as Void {}
    function vibrateOk() as Void {}
}
