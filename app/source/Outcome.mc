import Toybox.Communications;
import Toybox.Lang;

// What a response means, and which network path to take next.
module Outcome {
    const NO_ANSWER = "t/o";    // the app's own watchdog ran out

    // Success only when HA answered 200 with the list of changed states: a
    // real button always appears in it, an unknown entity gives [] (spec), so
    // that is a settings error.
    function classify(code as Number, data) as Dictionary {
        if (code == 200) {
            if (data instanceof Array && data.size() > 0) {
                return {:ok => true, :label => ""};
            }
            return {:ok => false, :label => "cfg"};
        }
        return {:ok => false, :label => code.toString()};
    }

    // True when a failed result means that no answer came back: the command may
    // still have been carried out.
    function unanswered(label as String) as Boolean {
        return isTimeout(label.toNumber())
            || label.equals(Communications.REQUEST_CONNECTION_DROPPED.toString())
            || label.equals(NO_ANSWER);
    }

    // The phone is away and Wi-Fi could not step in; the view says so in words.
    function noPhone(label as String) as Boolean {
        return label.equals(Communications.BLE_CONNECTION_UNAVAILABLE.toString());
    }

    function isTimeout(code as Number?) as Boolean {
        return code == Communications.BLE_HOST_TIMEOUT
            || code == Communications.BLE_SERVER_TIMEOUT
            || code == Communications.NETWORK_REQUEST_TIMED_OUT;
    }

    // :none on a watch without Wi-Fi when the phone is away.
    function firstPath(phoneConnected as Boolean, hasWifi as Boolean) as Symbol {
        return phoneConnected ? :phone : (hasWifi ? :wifi : :none);
    }

    // After a failed phone request: -104 means the request never left the
    // watch, so Wi-Fi is safe for both actions. A timeout may have reached HA,
    // so only the harmless lock is repeated; open is never sent twice.
    function afterPhoneFailure(action as Symbol, code as Number, hasWifi as Boolean) as Symbol {
        if (!hasWifi) {
            return :show;
        }
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return :wifi;
        }
        return (isTimeout(code) && action == :lock) ? :wifi : :show;
    }
}
