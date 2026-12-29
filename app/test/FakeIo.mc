import Toybox.Lang;

// Test double for the controller's io: a settable clock and phone state,
// valid settings by default, counters for every side effect, and a Wi-Fi
// result the test can plant for takeWifiResult().
class FakeIo {
    var t as Number = 1000;
    var phone as Boolean = true;
    var wifi as Boolean = true;
    var cfg as Dictionary = {};
    var phoneSends as Number = 0;
    var wifiStarts as Number = 0;
    var wifiCancels as Number = 0;
    var vibrations as Number = 0;
    var lastAction as Symbol? = null;
    var lastSeq as Number = -1;
    var lastDone as Method? = null;
    var wifiResult as Dictionary? = null;

    function initialize() {
        cfg = {:url => "https://ha.example", :token => "t", :open => "button.o", :lock => "button.l"};
    }

    function now() as Number { return t; }
    function phoneConnected() as Boolean { return phone; }
    function hasWifi() as Boolean { return wifi; }
    function readSettings() as Dictionary { return cfg; }

    function sendPhone(action as Symbol, settings as Dictionary, seq as Number, done as Method) as Void {
        phoneSends++;
        lastAction = action;
        lastSeq = seq;
        lastDone = done;
    }

    function startWifi(action as Symbol, seq as Number) as Void {
        wifiStarts++;
        lastAction = action;
        lastSeq = seq;
    }

    function cancelWifi() as Void { wifiCancels++; }

    function takeWifiResult() as Dictionary? {
        var r = wifiResult;
        wifiResult = null;
        return r;
    }

    function vibrateOk() as Void { vibrations++; }

    // What the sync delegate would store for the last Wi-Fi command.
    function plantWifiResult(ok as Boolean, label as String) as Void {
        wifiResult = {"action" => lastAction == :open ? "open" : "lock", "seq" => lastSeq, "ok" => ok, "label" => label};
    }
}
