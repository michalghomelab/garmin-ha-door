import Toybox.Lang;

// The app's state machine. It reaches the outside world only through `io`
// (RealIo on the watch, FakeIo in tests):
//   now() as Number, phoneConnected() as Boolean, readSettings() as Dictionary,
//   sendPhone(action, cfg, done), startWifi(action, cfg, done), vibrateOk()
// where done is this controller's onDone.
//
// States: :idle, :confirm (bubble shown), :sending, :result.
class DoorController {
    const CONFIRM_MS = 5000;
    const RESULT_MS = 3000;
    const WATCHDOG_MS = 60000;

    private var _io;
    private var _state as Symbol = :idle;
    private var _action as Symbol? = null;
    private var _path as Symbol? = null;
    private var _cfg as Dictionary? = null;
    private var _ok as Boolean = false;
    private var _label as String = "";
    // When the current state began; for :sending, when the current attempt began.
    private var _since as Number = 0;

    function initialize(io) {
        _io = io;
    }

    function state() as Symbol { return _state; }
    function action() as Symbol? { return _action; }
    function path() as Symbol? { return _path; }
    function resultOk() as Boolean { return _ok; }
    function resultLabel() as String { return _label; }
    function needsTimer() as Boolean { return _state != :idle; }

    // Remaining part of the bubble's countdown, 1.0 → 0.0.
    function confirmFraction() as Float {
        if (_state != :confirm) {
            return 0.0;
        }
        var f = 1.0 - (_io.now() - _since).toFloat() / CONFIRM_MS;
        return f < 0.0 ? 0.0 : (f > 1.0 ? 1.0 : f);
    }

    function onTap(x as Number, y as Number) as Void {
        if (_state == :sending) {
            return;    // one command at a time
        }
        if (_state == :confirm) {
            if (Geometry.inDisc(x, y)) {
                send(:open);
            } else {
                enter(:idle);
            }
            return;
        }
        var zone = Geometry.zoneAt(x, y);
        if (zone == :open) {
            enter(:confirm);
        } else if (zone == :lock) {
            send(:lock);
        }
    }

    function onTick() as Void {
        var elapsed = _io.now() - _since;
        if (_state == :confirm && elapsed >= CONFIRM_MS) {
            enter(:idle);
        } else if (_state == :result && elapsed >= RESULT_MS) {
            enter(:idle);
        } else if (_state == :sending && elapsed >= WATCHDOG_MS) {
            showResult(false, "t/o");
        }
    }

    // Answer to the request in flight (phone or Wi-Fi).
    function onDone(code as Number, data as Object?) as Void {
        if (_state != :sending) {
            return;    // e.g. a late answer after the watchdog
        }
        var r = Outcome.classify(code, data);
        if (r[:ok] as Boolean) {
            showResult(true, "");
            _io.vibrateOk();
            return;
        }
        if (_path == :phone && Outcome.afterPhoneFailure(_action as Symbol, code) == :wifi) {
            _path = :wifi;
            _since = _io.now();
            _io.startWifi(_action, _cfg, method(:onDone));
            return;
        }
        showResult(false, r[:label] as String);
    }

    private function send(action as Symbol) as Void {
        _action = action;
        var cfg = _io.readSettings();
        var err = Command.validate(cfg, action);
        if (err != null) {
            showResult(false, err);
            return;
        }
        _cfg = cfg;
        _path = Outcome.firstPath(_io.phoneConnected());
        enter(:sending);
        if (_path == :phone) {
            _io.sendPhone(action, cfg, method(:onDone));
        } else {
            _io.startWifi(action, cfg, method(:onDone));
        }
    }

    private function showResult(ok as Boolean, label as String) as Void {
        _ok = ok;
        _label = label;
        enter(:result);
    }

    private function enter(s as Symbol) as Void {
        _state = s;
        _since = _io.now();
        if (s == :idle) {
            _action = null;
            _path = null;
        }
    }
}
