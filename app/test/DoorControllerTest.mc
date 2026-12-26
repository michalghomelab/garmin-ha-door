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
    io.lastDone.invoke(200, [{}]);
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
    ctlCentre(c);
    c.onDone(-104, null);
    T.same(:sending, c.state());
    T.same(1, io.wifiStarts);
    T.same(:open, io.lastAction);
    T.same(:wifi, c.path());
    c.onDone(200, [{}]);
    T.same(true, c.resultOk());
    return true;
}

(:test)
function ctlOpenTimeoutNoRetry(l as Logger) as Boolean {
    var io = new FakeIo();
    var c = new DoorController(io);
    ctlTop(c);
    ctlCentre(c);
    c.onDone(-2, null);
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
    c.onDone(-2, null);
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
    c.onDone(-104, null);
    T.same(1, io.wifiStarts);
    c.onDone(-104, null);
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
    c.onDone(200, [{}]);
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
