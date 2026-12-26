import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class SpikeView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, h / 2, w, h / 2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var bt = Application.Storage.getValue("bt");
        var wifi = Application.Storage.getValue("wifi");
        var font = Graphics.FONT_XTINY;
        var c = Graphics.TEXT_JUSTIFY_CENTER;

        dc.drawText(w / 2, h * 0.18, font, "TAP: test via phone", c);
        dc.drawText(w / 2, h * 0.30, font, "BT: " + (bt == null ? "-" : bt), c);
        dc.drawText(w / 2, h * 0.56, font, "TAP: test via Wi-Fi", c);
        dc.drawText(w / 2, h * 0.68, font, "WiFi: " + (wifi == null ? "-" : wifi), c);
        dc.drawText(w / 2, h * 0.80, font, "wifi radio: " + wifiState(), c);
    }

    private function wifiState() as String {
        var info = System.getDeviceSettings().connectionInfo;
        var wifi = info[:wifi];
        if (wifi == null) {
            return "n/a";
        }
        switch (wifi.state) {
            case System.CONNECTION_STATE_NOT_INITIALIZED:
                return "not init";
            case System.CONNECTION_STATE_NOT_CONNECTED:
                return "not connected";
            case System.CONNECTION_STATE_CONNECTED:
                return "connected";
        }
        return "?";
    }
}
