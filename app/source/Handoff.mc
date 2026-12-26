import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// Hand-off between the app and its Wi-Fi sync. startSync2 "exits the AppBase
// and launches it in sync mode", so nothing in memory survives the switch: the
// command and its result go through Application.Storage (no settings, no token).
module Handoff {
    const CMD_KEY = "wifi_cmd";
    const RESULT_KEY = "wifi_result";
    const CMD_MAX_AGE_S = 60;      // a command is never sent later than this
    const RESULT_MAX_AGE_S = 120;  // an older result is not shown any more

    function clock() as Number {
        return Time.now().value();
    }

    function putCommand(action as Symbol, seq as Number, nowS as Number) as Void {
        Application.Storage.deleteValue(RESULT_KEY);
        Application.Storage.setValue(CMD_KEY,
            {"action" => action == :open ? "open" : "lock", "seq" => seq, "at" => nowS});
    }

    function hasCommand(nowS as Number) as Boolean {
        return fresh(Application.Storage.getValue(CMD_KEY), nowS, CMD_MAX_AGE_S) != null;
    }

    // The pending command, at most once: it is deleted whether fresh or stale.
    function takeCommand(nowS as Number) as Dictionary? {
        var v = Application.Storage.getValue(CMD_KEY);
        Application.Storage.deleteValue(CMD_KEY);
        return fresh(v, nowS, CMD_MAX_AGE_S);
    }

    function dropCommand() as Void {
        Application.Storage.deleteValue(CMD_KEY);
    }

    function putResult(cmd as Dictionary, ok as Boolean, label as String, nowS as Number) as Void {
        Application.Storage.setValue(RESULT_KEY,
            {"action" => cmd["action"], "seq" => cmd["seq"], "ok" => ok, "label" => label, "at" => nowS});
    }

    function takeResult(nowS as Number) as Dictionary? {
        var v = Application.Storage.getValue(RESULT_KEY);
        Application.Storage.deleteValue(RESULT_KEY);
        return fresh(v, nowS, RESULT_MAX_AGE_S);
    }

    function fresh(v, nowS as Number, maxAge as Number) as Dictionary? {
        if (v instanceof Dictionary) {
            var at = v["at"];
            if (at instanceof Number && nowS - at >= 0 && nowS - at <= maxAge) {
                return v;
            }
        }
        return null;
    }
}
