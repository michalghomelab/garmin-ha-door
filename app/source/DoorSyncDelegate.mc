import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

// Runs while the watch has its Wi-Fi up for our "sync": one request, then done.
// The command comes from Handoff (taken at most once, never older than 60 s)
// and the result goes back there for the app to show.
class DoorSyncDelegate extends Communications.SyncDelegate {
    private var _cmd as Dictionary? = null;   // the command in flight
    private var _completed as Boolean = false;

    function initialize() {
        SyncDelegate.initialize();
    }

    function isSyncNeeded() as Boolean {
        return Handoff.hasCommand(Handoff.clock());
    }

    function onStartSync() as Void {
        _cmd = Handoff.takeCommand(Handoff.clock());
        if (_cmd == null) {
            complete(WatchUi.loadResource(Rez.Strings.SyncNothing) as String);
            return;
        }
        var action = "open".equals(_cmd["action"]) ? :open : :lock;
        Net.post(action, Settings.read(), null, method(:onResponse));
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        var cmd = _cmd;
        _cmd = null;
        if (cmd == null) {
            return;    // the sync was stopped meanwhile
        }
        var r = Outcome.classify(code, data);
        var ok = r[:ok] as Boolean;
        Handoff.putResult(cmd, ok, r[:label] as String, Handoff.clock());
        Communications.notifySyncProgress(100);
        // A non-null message is shown on the system sync screen.
        complete(ok ? null : r[:label] as String);
    }

    // The system stopped the sync (e.g. no known Wi-Fi in range).
    function onStopSync() as Void {
        Communications.cancelAllRequests();
        var cmd = _cmd;
        _cmd = null;
        if (cmd == null) {
            cmd = Handoff.takeCommand(Handoff.clock());    // stopped before it started: never send it later
        }
        var label = Communications.REQUEST_CANCELLED.toString();
        if (cmd != null) {
            Handoff.putResult(cmd, false, label, Handoff.clock());
        }
        complete(cmd != null ? label : null);
    }

    private function complete(message as String?) as Void {
        if (!_completed) {
            _completed = true;
            Communications.notifySyncComplete(message);
        }
    }
}
