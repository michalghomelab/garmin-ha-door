import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

// Throwaway spike. No token: any HTTP status (401 expected) proves the TLS
// handshake with the server worked on that path.
const TEST_URL = "https://ha.example.com/api/";

class SpikeApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new SpikeView();
        return [view, new SpikeDelegate()];
    }

    // Called by the system when the app starts a sync (Wi-Fi/LTE path).
    function getSyncDelegate() as Communications.SyncDelegate? {
        return new SpikeSyncDelegate();
    }
}

function describe(code as Number) as String {
    if (code > 0) {
        return "HTTP " + code + " OK";
    }
    return "error " + code;
}
