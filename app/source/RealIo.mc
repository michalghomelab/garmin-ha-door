import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The one Home Assistant request, shared by the phone and Wi-Fi paths.
module Net {
    // Command waiting for the Wi-Fi sync: {:action, :cfg, :done}. The sync
    // delegate runs in the same app process (house-of-abbey relies on this too).
    var pendingSync as Dictionary? = null;

    function post(action as Symbol, cfg as Dictionary, callback as Method) as Void {
        Communications.makeWebRequest(
            Command.serviceUrl(cfg[:url] as String),
            Command.body(Command.entityFor(action, cfg)),
            {
                :method => Communications.HTTP_REQUEST_METHOD_POST,
                :headers => Command.headers(cfg[:token] as String),
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            },
            callback
        );
    }
}

// The controller's io on the watch.
class RealIo {
    private var _done as Method? = null;

    function initialize() {}

    function now() as Number {
        return System.getTimer();
    }

    function phoneConnected() as Boolean {
        return System.getDeviceSettings().phoneConnected;
    }

    function readSettings() as Dictionary {
        return Settings.read();
    }

    function vibrateOk() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 200)]);
        }
    }

    function sendPhone(action as Symbol, cfg as Dictionary, done as Method) as Void {
        _done = done;
        Net.post(action, cfg, method(:onPhoneResponse));
    }

    function onPhoneResponse(code as Number, data as Dictionary or String or Null) as Void {
        var done = _done;
        _done = null;
        if (done != null) {
            done.invoke(code, data);
        }
    }

    // Hands the command to DoorSyncDelegate and asks the watch to bring up its
    // own Wi-Fi; the system shows its sync screen with our message meanwhile.
    function startWifi(action as Symbol, cfg as Dictionary, done as Method) as Void {
        Net.pendingSync = {:action => action, :cfg => cfg, :done => done};
        var msg = WatchUi.loadResource(action == :open ? Rez.Strings.SyncOpen : Rez.Strings.SyncLock) as String;
        if (Communications has :startSync2) {
            Communications.startSync2({:message => msg});
        } else {
            Communications.startSync();
        }
    }
}
