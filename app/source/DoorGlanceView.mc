import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The app's row in the glance loop (the widgets list under DOWN): its name and
// the two padlocks. Runs in the small glance process (64 KB on the FR955), so
// it loads only (:glance) code: no network, no controller.
(:glance)
class DoorGlanceView extends WatchUi.GlanceView {
    private var _name as String = "";
    private var _open as WatchUi.BitmapResource? = null;
    private var _lock as WatchUi.BitmapResource? = null;

    function initialize() {
        GlanceView.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        _name = WatchUi.loadResource(Rez.Strings.AppName) as String;
        _open = WatchUi.loadResource(Rez.Drawables.GlanceOpen) as WatchUi.BitmapResource;
        _lock = WatchUi.loadResource(Rez.Drawables.GlanceLock) as WatchUi.BitmapResource;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var open = _open as WatchUi.BitmapResource;
        var disc = open.getWidth();    // drawn for this screen size, like the gap
        var gap = disc * 6 / 34;
        var h = dc.getHeight();
        var font = (Graphics has :FONT_GLANCE) ? Graphics.FONT_GLANCE : Graphics.FONT_SMALL;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, h / 2, font, _name, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        // Right after the name: the far right of the glance area lies under the
        // round bezel when the glance is not in the middle of the screen.
        var x = dc.getTextWidthInPixels(_name, font) + 2 * gap;
        var y = (h - disc) / 2;
        dc.drawBitmap(x, y, open);
        dc.drawBitmap(x + disc + gap, y, _lock as WatchUi.BitmapResource);
    }
}
