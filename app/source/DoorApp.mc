import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class DoorApp extends Application.AppBase {
    private var _controller as DoorController;

    function initialize() {
        AppBase.initialize();
        _controller = new DoorController(new RealIo());
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new DoorView(_controller), new DoorDelegate(_controller)];
    }

    // Called by the system when our Wi-Fi sync starts.
    function getSyncDelegate() as Communications.SyncDelegate? {
        return new DoorSyncDelegate();
    }
}
