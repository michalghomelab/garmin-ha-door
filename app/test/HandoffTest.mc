import Toybox.Lang;
import Toybox.Test;

(:test)
function handoffCommandConsumedOnce(l as Logger) as Boolean {
    Handoff.putCommand(:open, 3, 1000);
    T.same(true, Handoff.hasCommand(1010));
    var cmd = Handoff.takeCommand(1010);
    T.same("open", cmd["action"]);
    T.same(3, cmd["seq"]);
    T.same(null, Handoff.takeCommand(1010));
    T.same(false, Handoff.hasCommand(1010));
    return true;
}

(:test)
function handoffStaleCommandRefused(l as Logger) as Boolean {
    Handoff.putCommand(:lock, 1, 1000);
    T.same(false, Handoff.hasCommand(1061));
    T.same(null, Handoff.takeCommand(1061));
    T.same(null, Handoff.takeCommand(1000));   // refused commands are gone, not kept for later
    return true;
}

(:test)
function handoffDropCommand(l as Logger) as Boolean {
    Handoff.putCommand(:open, 5, 1000);
    Handoff.dropCommand();
    T.same(null, Handoff.takeCommand(1000));
    return true;
}

(:test)
function handoffResultRoundTrip(l as Logger) as Boolean {
    Handoff.putResult({"action" => "lock", "seq" => 2}, false, "401", 1000);
    var r = Handoff.takeResult(1005);
    T.same("lock", r["action"]);
    T.same(2, r["seq"]);
    T.same(false, r["ok"]);
    T.same("401", r["label"]);
    T.same(null, Handoff.takeResult(1005));
    Handoff.putResult({"action" => "open", "seq" => 4}, true, "", 1000);
    T.same(null, Handoff.takeResult(1121));    // older than 2 minutes: dropped
    return true;
}
