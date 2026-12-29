import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Draws the controller's state (see docs/mockups: confirm.html, bubble.html V1b).
class DoorView extends WatchUi.View {
    const PLUM = 0x550055;
    const GREEN_MIP = 0x005500;
    // 0x005500 comes out a shade different in a bitmap than in a filled shape on
    // AMOLED watches, which shows the icon's square; this one matches. Same split
    // by screen size as in tools/icons.sh.
    const GREEN_AMOLED = 0x005900;
    const AMOLED_FROM = 360;
    const WHITE = 0xFFFFFF;
    const LILAC = 0xAA55FF;
    const TICK_MS = 100;

    private var _c as DoorController;
    private var _noPhone as String = "";
    private var _green as Number = GREEN_MIP;
    private var _timer as Timer.Timer? = null;
    private var _bmp as Dictionary<Symbol, WatchUi.BitmapResource> = {};

    function initialize(controller as DoorController) {
        View.initialize();
        _c = controller;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        _green = dc.getWidth() < AMOLED_FROM ? GREEN_MIP : GREEN_AMOLED;
        _noPhone = WatchUi.loadResource(Rez.Strings.NoPhone) as String;
        _bmp = {
            :open => WatchUi.loadResource(Rez.Drawables.OpenIcon) as WatchUi.BitmapResource,
            :lock => WatchUi.loadResource(Rez.Drawables.LockIcon) as WatchUi.BitmapResource,
            :bubble => WatchUi.loadResource(Rez.Drawables.BubbleIcon) as WatchUi.BitmapResource,
            :checkOpen => WatchUi.loadResource(Rez.Drawables.CheckOpen) as WatchUi.BitmapResource,
            :checkLock => WatchUi.loadResource(Rez.Drawables.CheckLock) as WatchUi.BitmapResource,
            :crossOpen => WatchUi.loadResource(Rez.Drawables.CrossOpen) as WatchUi.BitmapResource,
            :crossLock => WatchUi.loadResource(Rez.Drawables.CrossLock) as WatchUi.BitmapResource,
            :unsureOpen => WatchUi.loadResource(Rez.Drawables.UnsureOpen) as WatchUi.BitmapResource,
            :unsureLock => WatchUi.loadResource(Rez.Drawables.UnsureLock) as WatchUi.BitmapResource
        };
    }

    function onShow() as Void {
        _c.onShown();
        syncTimer();
    }

    function onHide() as Void {
        stopTimer();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (_c.state() == :confirm) {
            drawBubble(dc);
        } else {
            drawHalf(dc, true);
            drawHalf(dc, false);
        }
        syncTimer();
    }

    // A filled half with whatever its icon slot shows in the current state.
    private function drawHalf(dc as Graphics.Dc, top as Boolean) as Void {
        var c = Geometry.centre();
        var dy = Geometry.px(Geometry.ICON_DY);
        var cy = top ? c - dy : c + dy;
        dc.setColor(top ? PLUM : _green, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(Geometry.halfPolygon(top));

        var mine = _c.action() == (top ? :open : :lock);
        var state = _c.state();
        if (mine && state == :sending) {
            drawSpinner(dc, c, cy);
        } else if (mine && state == :result && _c.resultOk()) {
            drawCentred(dc, _bmp[top ? :checkOpen : :checkLock], c, cy);
        } else if (mine && state == :result) {
            // A question mark when no answer came back: the command may have
            // reached the door, so a cross would be wrong.
            var icon = _c.resultUnsure()
                ? (top ? :unsureOpen : :unsureLock)
                : (top ? :crossOpen : :crossLock);
            var iy = top ? c - Geometry.px(66) : c + Geometry.px(46);
            var ly = top ? c - Geometry.px(30) : c + Geometry.px(82);
            drawCentred(dc, _bmp[icon], c, iy);
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            var label = _c.resultLabel();
            dc.drawText(c, ly, Graphics.FONT_TINY, Outcome.noPhone(label) ? _noPhone : label,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            drawCentred(dc, _bmp[top ? :open : :lock], c, cy);
        }
    }

    // V1b: halves as outlines, lilac countdown ring, plum disc with a white rim.
    private function drawBubble(dc as Graphics.Dc) as Void {
        var c = Geometry.centre();
        var r = Geometry.px(Geometry.DISC_R);
        drawOutline(dc, Geometry.halfPolygon(true), PLUM);
        drawOutline(dc, Geometry.halfPolygon(false), _green);

        var arc = Geometry.ringArc(_c.confirmFraction());
        if (arc != null) {
            dc.setColor(LILAC, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(Geometry.px(Geometry.RING_W));
            dc.drawArc(c, c, Geometry.px(Geometry.RING_R), Graphics.ARC_CLOCKWISE, arc[0], arc[1]);
        }

        dc.setColor(PLUM, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(c, c, r);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Geometry.px(Geometry.RIM));
        dc.drawCircle(c, c, r);
        drawCentred(dc, _bmp[:bubble], c, c - 1);
        dc.setPenWidth(1);
    }

    private function drawOutline(dc as Graphics.Dc, pts as Array<[Number, Number]>, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Geometry.px(Geometry.OUTLINE_W));
        var n = pts.size();
        for (var i = 0; i < n; i++) {
            var a = pts[i];
            var b = pts[(i + 1) % n];
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
        dc.setPenWidth(1);
    }

    // A 270 degree white arc that turns 45 degrees per tick.
    private function drawSpinner(dc as Graphics.Dc, x as Number, y as Number) as Void {
        var start = (System.getTimer() / TICK_MS * 45) % 360;
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Geometry.px(5));
        dc.drawArc(x, y, Geometry.px(26), Graphics.ARC_CLOCKWISE, start, start - 270);
        dc.setPenWidth(1);
    }

    private function drawCentred(dc as Graphics.Dc, bmp as WatchUi.BitmapResource?, x as Number, y as Number) as Void {
        if (bmp != null) {
            dc.drawBitmap(x - bmp.getWidth() / 2, y - bmp.getHeight() / 2, bmp);
        }
    }

    // The timer runs only while something can change on its own
    // (countdown, spinner, result timeout, watchdog).
    private function syncTimer() as Void {
        if (_c.needsTimer()) {
            if (_timer == null) {
                _timer = new Timer.Timer();
                _timer.start(method(:onTimer), TICK_MS, true);
            }
        } else {
            stopTimer();
        }
    }

    private function stopTimer() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function onTimer() as Void {
        _c.onTick();
        WatchUi.requestUpdate();
    }
}
