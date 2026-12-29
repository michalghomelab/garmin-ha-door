import Toybox.Communications;
import Toybox.Lang;

// The app's state machine. It reaches the outside world only through `io`
// (RealIo on the watch, FakeIo in tests):
//   now() as Number, phoneConnected() as Boolean, hasWifi() as Boolean,
//   readSettings() as Dictionary,
//   sendPhone(action, cfg, seq, done)  done.invoke(seq, code, data) = onDone
//   startWifi(action, seq), cancelWifi(), takeWifiResult() as Dictionary?
//     (result: {"action" => "open"|"lock", "seq", "ok", "label"})
//   vibrateOk()
//
// States: :idle, :confirm (bubble shown), :sending, :result.
// Every attempt gets a new sequence number; an answer carrying another number
// belongs to an older attempt and is ignored.
class DoorController {
    const CONFIRM_MS = 5000;
    const MIN_CONFIRM_MS = 500;   // a disc tap sooner than this is a bounce or double tap
    const RESULT_MS = 3000;
    const WATCHDOG_MS = 60000;

    private var _io;
    private var _state as Symbol = :idle;
    private var _action as Symbol? = null;
    private var _path as Symbol? = null;
    private var _seq as Number = 0;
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
    // Failed without an answer: the command may still have reached the door.
    function resultUnsure() as Boolean { return !_ok && Outcome.unanswered(_label); }
    function needsTimer() as Boolean { return _state != :idle; }

    // Remaining part of the bubble's countdown, 1.0 → 0.0.
    function confirmFraction() as Float {
        if (_state != :confirm) {
            return 0.0;
        }
        var f = 1.0 - (_io.now() - _since).toFloat() / CONFIRM_MS;
        return f < 0.0 ? 0.0 : (f > 1.0 ? 1.0 : f);
    }

    // The view became visible again (app start, back from the sync screen,
    // a notification or menu closed).
    function onShown() as Void {
        if (_state == :confirm) {
            enter(:idle);              // never accept a tap on a bubble shown long ago
        } else if (_state == :result) {
            _since = _io.now();        // the result gets its full time on screen
        }
        pollWifi();
    }

    function onTap(x as Number, y as Number) as Void {
        if (_state == :sending) {
            return;    // one command at a time
        }
        if (_state == :confirm) {
            var age = _io.now() - _since;
            if (age >= CONFIRM_MS) {
                enter(:idle);
            } else if (Geometry.inDisc(x, y)) {
                if (age >= MIN_CONFIRM_MS) {
                    send(:open);
                }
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
        if (_state == :sending && _path == :wifi) {
            pollWifi();
        }
        var elapsed = _io.now() - _since;
        if (_state == :confirm && elapsed >= CONFIRM_MS) {
            enter(:idle);
        } else if (_state == :result && elapsed >= RESULT_MS) {
            enter(:idle);
        } else if (_state == :sending && elapsed >= WATCHDOG_MS) {
            if (_path == :wifi) {
                _io.cancelWifi();      // a sync that starts later must not send it
            }
            showResult(false, Outcome.NO_ANSWER);
        }
    }

    // Answer to a phone request.
    function onDone(seq as Number, code as Number, data as Object?) as Void {
        if (seq != _seq || _state != :sending || _path != :phone) {
            return;    // an older attempt, or a late answer after the watchdog
        }
        var r = Outcome.classify(code, data);
        if (r[:ok] as Boolean) {
            finish(true, "");
        } else if (Outcome.afterPhoneFailure(_action as Symbol, code, _io.hasWifi()) == :wifi) {
            _path = :wifi;
            _seq++;
            _since = _io.now();
            _io.startWifi(_action, _seq);
        } else {
            finish(false, r[:label] as String);
        }
    }

    // A result stored by the Wi-Fi sync. While idle it can only come from a
    // sync that relaunched the app, so it is shown for the action it names.
    private function pollWifi() as Void {
        var r = _io.takeWifiResult() as Dictionary?;
        if (r == null) {
            return;
        }
        if (_state == :sending && _path == :wifi) {
            if ((r["seq"] as Number) != _seq) {
                return;
            }
        } else if (_state == :idle) {
            _action = "open".equals(r["action"]) ? :open : :lock;
        } else {
            return;
        }
        finish(r["ok"] as Boolean, r["label"] as String);
    }

    private function send(action as Symbol) as Void {
        _action = action;
        var cfg = _io.readSettings();
        var err = Command.validate(cfg, action);
        if (err != null) {
            showResult(false, err);
            return;
        }
        var path = Outcome.firstPath(_io.phoneConnected(), _io.hasWifi());
        if (path == :none) {
            showResult(false, Communications.BLE_CONNECTION_UNAVAILABLE.toString());
            return;
        }
        _seq++;
        _path = path;
        enter(:sending);
        if (_path == :phone) {
            _io.sendPhone(action, cfg, _seq, method(:onDone));
        } else {
            _io.startWifi(action, _seq);
        }
    }

    private function finish(ok as Boolean, label as String) as Void {
        showResult(ok, label);
        if (ok) {
            _io.vibrateOk();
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
