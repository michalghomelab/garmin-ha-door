import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class SpikeDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var y = evt.getCoordinates()[1];
        if (y < System.getDeviceSettings().screenHeight / 2) {
            testViaPhone();
        } else {
            testViaWifi();
        }
        return true;
    }

    private function testViaPhone() as Void {
        Application.Storage.setValue("bt", "...");
        WatchUi.requestUpdate();
        Communications.makeWebRequest(
            TEST_URL,
            null,
            {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_TEXT_PLAIN
            },
            method(:onPhoneResponse)
        );
    }

    function onPhoneResponse(code as Number, data as Dictionary or String or Null) as Void {
        Application.Storage.setValue("bt", describe(code));
        WatchUi.requestUpdate();
    }

    private function testViaWifi() as Void {
        Application.Storage.setValue("wifi", "...");
        WatchUi.requestUpdate();
        if (Communications has :startSync2) {
            Communications.startSync2({:message => "HA WiFi test"});
        } else {
            Communications.startSync();
        }
    }
}
