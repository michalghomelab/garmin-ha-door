import Toybox.Application;
import Toybox.Lang;

// The four app settings (Garmin Connect, or property defaults in a dev build).
module Settings {
    function read() as Dictionary {
        return {
            :url => get("ha_url"),
            :token => get("ha_token"),
            :open => get("open_entity"),
            :lock => get("lock_entity")
        };
    }

    // Missing or null values read as "" so the command check can reject them.
    function get(key as String) as String {
        try {
            var v = Application.Properties.getValue(key);
            return v == null ? "" : v.toString();
        } catch (e) {
            return "";
        }
    }
}
