import Toybox.Communications;
import Toybox.Lang;

// What a response means, and which network path to take next.
module Outcome {
    // Success only when HA answered 200 with the list of changed states: a
    // real button always appears in it, an unknown entity gives [] (spec).
    function classify(code as Number, data) as Dictionary {
        if (code == 200) {
            if (data instanceof Array && data.size() > 0) {
                return {:ok => true, :label => ""};
            }
            return {:ok => false, :label => "?"};
        }
        return {:ok => false, :label => code.toString()};
    }

    function firstPath(phoneConnected as Boolean) as Symbol {
        return phoneConnected ? :phone : :wifi;
    }

    // After a failed phone request: -104 means the request never left the
    // watch, so Wi-Fi is safe for both actions. A timeout may have reached HA,
    // so only the harmless lock is repeated; open is never sent twice.
    function afterPhoneFailure(action as Symbol, code as Number) as Symbol {
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return :wifi;
        }
        var timeout = code == Communications.BLE_HOST_TIMEOUT
                || code == Communications.BLE_SERVER_TIMEOUT
                || code == Communications.NETWORK_REQUEST_TIMED_OUT;
        return (timeout && action == :lock) ? :wifi : :show;
    }
}
