import Toybox.Lang;
import Toybox.Test;

// Taps: top half, bottom half, centre (disc / gap between halves), left of the disc.
function ctlTop(c as DoorController) as Void { c.onTap(130, 60); }
function ctlBottom(c as DoorController) as Void { c.onTap(130, 200); }
function ctlCentre(c as DoorController) as Void { c.onTap(130, 130); }
function ctlOutsideDisc(c as DoorController) as Void { c.onTap(30, 130); }

(:test)
function ctlTapTopOpensBubble(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    T.same(:confirm, c.state());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlDiscSendsOpenViaPhone(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    T.same(:sending, c.state());
    T.same(1, io.phoneSends);
    T.same(0, io.wifiStarts);
    T.same(:open, io.lastAction);
    T.same(:phone, c.path());
    return true;
}

(:test)
function ctlOutsideDiscCancels(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    ctlOutsideDisc(c);
    T.same(:idle, c.state());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlBubbleTimesOut(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 4999;
    c.onTick();
    T.same(:confirm, c.state());
    io.t += 1;
    c.onTick();
    T.same(:idle, c.state());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlTapBottomLocksAtOnce(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    T.same(:sending, c.state());
    T.same(:lock, c.action());
    T.same(1, io.phoneSends);
    T.same(:lock, io.lastAction);
    return true;
}

(:test)
function ctlNoPhoneUsesWifi(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    var c = new DoorController(io);
    ctlBottom(c);
    T.same(0, io.phoneSends);
    T.same(1, io.wifiStarts);
    T.same(:wifi, c.path());
    return true;
}

(:test)
function ctlTapsIgnoredWhileSending(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    ctlCentre(c);
    ctlBottom(c);
    ctlTop(c);
    T.same(:sending, c.state());
    T.same(1, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlSuccessVibratesAndClears(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    // Through the method the controller handed to io, to prove the wiring.
    io.lastDone.invoke(io.lastSeq, 200, [{}]);
    T.same(:result, c.state());
    T.same(true, c.resultOk());
    T.same(1, io.vibrations);
    io.t += 2999;
    c.onTick();
    T.same(:result, c.state());
    io.t += 1;
    c.onTick();
    T.same(:idle, c.state());
    return true;
}

(:test)
function ctlOpen104FallsBackOnce(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    c.onDone(io.lastSeq, -104, null);
    T.same(:sending, c.state());
    T.same(1, io.wifiStarts);
    T.same(:open, io.lastAction);
    T.same(:wifi, c.path());
    io.plantWifiResult(true, "");
    c.onTick();
    T.same(true, c.resultOk());
    return true;
}

(:test)
function ctlOpenTimeoutNoRetry(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    c.onDone(io.lastSeq, -2, null);
    T.same(:result, c.state());
    T.same(false, c.resultOk());
    T.same("-2", c.resultLabel());
    T.same(0, io.wifiStarts);
    return true;
}

(:test)
function ctlLockTimeoutRetriesWifi(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    c.onDone(io.lastSeq, -2, null);
    T.same(:sending, c.state());
    T.same(1, io.wifiStarts);
    T.same(:lock, io.lastAction);
    return true;
}

(:test)
function ctlWifiFailureNoSecondRetry(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    c.onDone(io.lastSeq, -104, null);
    T.same(1, io.wifiStarts);
    io.plantWifiResult(false, "-104");
    c.onTick();
    T.same(:result, c.state());
    T.same("-104", c.resultLabel());
    T.same(1, io.wifiStarts);
    T.same(1, io.phoneSends);
    return true;
}

(:test)
function ctlEmptySettingsCfg(l as Logger) as Boolean {
    var io = new FakeIo();
    io.cfg = {:url => "", :token => "", :open => "", :lock => ""};
    var c = new DoorController(io);
    ctlBottom(c);
    T.same(:result, c.state());
    T.same(false, c.resultOk());
    T.same("cfg", c.resultLabel());
    T.same(:lock, c.action());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlWatchdog(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    io.t += 59999;
    c.onTick();
    T.same(:sending, c.state());
    io.t += 1;
    c.onTick();
    T.same(:result, c.state());
    T.same("t/o", c.resultLabel());
    io.lastDone.invoke(io.lastSeq, 200, [{}]);
    T.same("t/o", c.resultLabel());
    T.same(false, c.resultOk());
    T.same(0, io.vibrations);
    return true;
}

(:test)
function ctlGapTapNothing(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlCentre(c);
    T.same(:idle, c.state());
    T.same(false, c.needsTimer());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

// --- final review fixes ---

(:test)
function ctlDoubleTapDoesNotOpen(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    ctlCentre(c);                 // bounce / double tap at +0 ms
    T.same(:confirm, c.state());
    io.t += 499;
    ctlCentre(c);
    T.same(:confirm, c.state());
    T.same(0, io.phoneSends + io.wifiStarts);
    io.t += 1;
    ctlCentre(c);                 // deliberate tap after 500 ms
    T.same(1, io.phoneSends);
    T.same(:open, io.lastAction);
    return true;
}

(:test)
function ctlExpiredBubbleTapDoesNotOpen(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 6000;                 // no tick arrived (view hidden)
    ctlCentre(c);
    T.same(:idle, c.state());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlBubbleDroppedWhenShownAgain(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    c.onShown();
    T.same(:idle, c.state());
    return true;
}

(:test)
function ctlStaleCallbackIgnored(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);                 // open via phone, hangs
    var oldDone = io.lastDone;
    var oldSeq = io.lastSeq;
    io.t += 60000;
    c.onTick();
    T.same("t/o", c.resultLabel());
    ctlBottom(c);                 // new lock command
    T.same(:sending, c.state());
    oldDone.invoke(oldSeq, -104, null);   // late answer of the old open
    T.same(:sending, c.state());
    T.same(0, io.wifiStarts);
    oldDone.invoke(oldSeq, 200, [{}]);
    T.same(:sending, c.state());
    T.same(0, io.vibrations);
    io.lastDone.invoke(io.lastSeq, 200, [{}]);
    T.same(true, c.resultOk());
    T.same(:lock, c.action());
    return true;
}

(:test)
function ctlFallbackUsesNewSeq(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    var phoneSeq = io.lastSeq;
    c.onDone(phoneSeq, -104, null);
    Test.assertMessage(io.lastSeq != phoneSeq, "Wi-Fi attempt must get its own seq");
    c.onDone(phoneSeq, 200, [{}]);        // the phone attempt can no longer finish the command
    T.same(:sending, c.state());
    return true;
}

(:test)
function ctlResultSurvivesHiddenTime(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    io.lastDone.invoke(io.lastSeq, 200, [{}]);
    io.t += 5000;                 // hidden behind the sync screen / a notification
    c.onShown();
    c.onTick();
    T.same(:result, c.state());
    io.t += 3000;
    c.onTick();
    T.same(:idle, c.state());
    return true;
}

(:test)
function ctlWifiResultOnShown(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    var c = new DoorController(io);
    ctlBottom(c);
    io.plantWifiResult(true, "");
    c.onShown();
    T.same(:result, c.state());
    T.same(true, c.resultOk());
    T.same(1, io.vibrations);
    return true;
}

(:test)
function ctlWifiResultOtherSeqIgnoredWhileSending(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    var c = new DoorController(io);
    ctlBottom(c);
    io.wifiResult = {"action" => "lock", "seq" => io.lastSeq + 7, "ok" => true, "label" => ""};
    c.onTick();
    T.same(:sending, c.state());
    return true;
}

(:test)
function ctlFreshInstanceShowsWifiResult(l as Logger) as Boolean {
    // startSync2 relaunches the app: a new controller finds the stored result.
    var io = new FakeIo();
    io.wifiResult = {"action" => "open", "seq" => 3, "ok" => false, "label" => "401"};
    var c = new DoorController(io);
    c.onShown();
    T.same(:result, c.state());
    T.same(:open, c.action());
    T.same(false, c.resultOk());
    T.same("401", c.resultLabel());
    return true;
}

(:test)
function ctlWatchdogDropsWifiCommand(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    var c = new DoorController(io);
    ctlBottom(c);
    io.t += 60000;
    c.onTick();
    T.same("t/o", c.resultLabel());
    T.same(1, io.wifiCancels);
    return true;
}

// --- no answer / watches without Wi-Fi ---

(:test)
function ctlOpenTimeoutIsUnsure(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    c.onDone(io.lastSeq, -2, null);
    T.same(false, c.resultOk());
    T.same(true, c.resultUnsure());
    T.same(0, io.vibrations);
    return true;
}

(:test)
function ctlWatchdogIsUnsure(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    io.t += 500;
    ctlCentre(c);
    io.t += 60000;
    c.onTick();
    T.same("t/o", c.resultLabel());
    T.same(true, c.resultUnsure());
    return true;
}

(:test)
function ctlWifiTimeoutIsUnsure(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    var c = new DoorController(io);
    ctlBottom(c);
    io.plantWifiResult(false, "-300");
    c.onTick();
    T.same(true, c.resultUnsure());
    return true;
}

(:test)
function ctlAnsweredIsNotUnsure(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlBottom(c);
    c.onDone(io.lastSeq, 401, null);
    T.same(false, c.resultUnsure());
    ctlBottom(c);
    c.onDone(io.lastSeq, 200, [{}]);
    T.same(true, c.resultOk());
    T.same(false, c.resultUnsure());
    return true;
}

(:test)
function ctlNoPhoneNoWifiFailsAtOnce(l as Logger) as Boolean {
    var io = new FakeIo();
    io.phone = false;
    io.wifi = false;
    var c = new DoorController(io);
    ctlBottom(c);
    T.same(:result, c.state());
    T.same(false, c.resultOk());
    T.same(false, c.resultUnsure());
    T.same("-104", c.resultLabel());
    T.same(0, io.phoneSends + io.wifiStarts);
    return true;
}

(:test)
function ctlPhoneFailureNoWifiShowsCode(l as Logger) as Boolean {
    var io = new FakeIo();
    io.wifi = false;
    var c = new DoorController(io);
    ctlBottom(c);
    c.onDone(io.lastSeq, -104, null);
    T.same(:result, c.state());
    T.same("-104", c.resultLabel());
    T.same(0, io.wifiStarts);
    return true;
}
