import Toybox.Lang;

// Test double for the controller's io: a settable clock and phone state,
// valid settings by default, and counters for every side effect.
class FakeIo {
    var t as Number = 1000;
    var phone as Boolean = true;
    var cfg as Dictionary = {};
    var phoneSends as Number = 0;
    var wifiStarts as Number = 0;
    var vibrations as Number = 0;
    var lastAction as Symbol? = null;
    var lastDone as Method? = null;

    function initialize() {
        cfg = {:url => "https://ha.example", :token => "t", :open => "button.o", :lock => "button.l"};
    }

    function now() as Number { return t; }
    function phoneConnected() as Boolean { return phone; }
    function readSettings() as Dictionary { return cfg; }

    function sendPhone(action as Symbol, settings as Dictionary, done as Method) as Void {
        phoneSends++;
        lastAction = action;
        lastDone = done;
    }

    function startWifi(action as Symbol, settings as Dictionary, done as Method) as Void {
        wifiStarts++;
        lastAction = action;
        lastDone = done;
    }

    function vibrateOk() as Void { vibrations++; }
}
