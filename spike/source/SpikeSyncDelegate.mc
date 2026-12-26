import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;

// Runs while the watch has its Wi-Fi up for a "sync": one request, then done.
class SpikeSyncDelegate extends Communications.SyncDelegate {
    function initialize() {
        SyncDelegate.initialize();
    }

    function isSyncNeeded() as Boolean {
        return true;
    }

    function onStartSync() as Void {
        Communications.makeWebRequest(
            TEST_URL,
            null,
            {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_TEXT_PLAIN
            },
            method(:onResponse)
        );
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        var result = describe(code);
        Application.Storage.setValue("wifi", result);
        Communications.notifySyncProgress(100);
        // A non-null message is shown on the system sync screen, so pass the
        // result either way to read it straight off the watch.
        Communications.notifySyncComplete(code > 0 ? null : result);
    }

    function onStopSync() as Void {
        Communications.cancelAllRequests();
        Communications.notifySyncComplete("cancelled");
    }
}
