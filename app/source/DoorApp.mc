import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Also loaded by the glance process, hence (:glance). Nothing is built at
// start-up: the glance must not pull in the controller or touch the network.
(:glance)
class DoorApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        Geometry.fit(System.getDeviceSettings().screenWidth);
        var controller = new DoorController(new RealIo());
        return [new DoorView(controller), new DoorDelegate(controller)];
    }

    // The app's row in the glance loop; selecting it opens the main screen.
    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        return [new DoorGlanceView()];
    }

    // Called by the system when our Wi-Fi sync starts.
    function getSyncDelegate() as Communications.SyncDelegate? {
        return new DoorSyncDelegate();
    }
}
