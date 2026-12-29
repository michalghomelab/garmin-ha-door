import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The one Home Assistant request, shared by the phone and Wi-Fi paths.
module Net {
    function post(action as Symbol, cfg as Dictionary, context as Dictionary?, callback as Method) as Void {
        var options = {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => Command.headers(cfg[:token] as String),
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
        if (context != null) {
            options[:context] = context;
        }
        Communications.makeWebRequest(
            Command.serviceUrl(cfg[:url] as String),
            Command.body(Command.entityFor(action, cfg)),
            options,
            callback
        );
    }
}

// The controller's io on the watch.
class RealIo {
    function initialize() {}

    function now() as Number {
        return System.getTimer();
    }

    function phoneConnected() as Boolean {
        return System.getDeviceSettings().phoneConnected;
    }

    // Can the watch reach the network without the phone? Models without Wi-Fi
    // or LTE do not list it at all.
    function hasWifi() as Boolean {
        var info = System.getDeviceSettings().connectionInfo;
        return info.hasKey(:wifi) || info.hasKey(:lte);
    }

    function readSettings() as Dictionary {
        return Settings.read();
    }

    function vibrateOk() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 200)]);
        }
    }

    // Each request carries its own sequence number and callback in its
    // context, so a late answer can never be taken for a newer command's.
    function sendPhone(action as Symbol, cfg as Dictionary, seq as Number, done as Method) as Void {
        Net.post(action, cfg, {:seq => seq, :done => done}, method(:onPhoneResponse));
    }

    function onPhoneResponse(code as Number, data as Dictionary or String or Null, context as Object) as Void {
        var c = context as Dictionary;
        (c[:done] as Method).invoke(c[:seq], code, data);
    }

    // Stores the command for DoorSyncDelegate and asks the watch to bring up
    // its own Wi-Fi. The system exits the app, shows its sync screen with our
    // message, and the app picks the result up from Storage when shown again.
    // One neutral message: the FR955 kept showing the first message it was
    // given ("Otwieram drzwi" while locking), so it must not name the action.
    function startWifi(action as Symbol, seq as Number) as Void {
        Handoff.putCommand(action, seq, Handoff.clock());
        var msg = WatchUi.loadResource(Rez.Strings.SyncMessage) as String;
        if (Communications has :startSync2) {
            Communications.startSync2({:message => msg});
        } else {
            Communications.startSync();
        }
    }

    function cancelWifi() as Void {
        Handoff.dropCommand();
    }

    function takeWifiResult() as Dictionary? {
        return Handoff.takeResult(Handoff.clock());
    }
}
