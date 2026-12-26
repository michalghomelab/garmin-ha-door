import Toybox.Communications;
import Toybox.Lang;

// Runs while the watch has its Wi-Fi up for our "sync": one request, then done.
class DoorSyncDelegate extends Communications.SyncDelegate {
    function initialize() {
        SyncDelegate.initialize();
    }

    function isSyncNeeded() as Boolean {
        return true;
    }

    function onStartSync() as Void {
        var p = Net.pendingSync;
        if (p == null) {
            Communications.notifySyncComplete("?");
            return;
        }
        Net.post(p[:action] as Symbol, p[:cfg] as Dictionary, method(:onResponse));
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        var r = Outcome.classify(code, data);
        Communications.notifySyncProgress(100);
        // A non-null message is shown on the system sync screen.
        Communications.notifySyncComplete((r[:ok] as Boolean) ? null : r[:label] as String);
        finish(code, data);
    }

    // The system aborted the sync (e.g. no known Wi-Fi in range).
    function onStopSync() as Void {
        Communications.cancelAllRequests();
        if (Net.pendingSync != null) {
            finish(Communications.REQUEST_CANCELLED, null);
            Communications.notifySyncComplete(Communications.REQUEST_CANCELLED.toString());
        }
    }

    private function finish(code as Number, data as Object?) as Void {
        var p = Net.pendingSync;
        Net.pendingSync = null;
        if (p != null) {
            (p[:done] as Method).invoke(code, data);
        }
    }
}
