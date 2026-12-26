import Toybox.Communications;
import Toybox.Lang;

// Builds the Home Assistant request: POST {url}/api/services/button/press.
module Command {
    const SERVICE_PATH = "/api/services/button/press";

    // Strips spaces, tabs and line breaks at both ends (values pasted into
    // Garmin Connect often carry a trailing space or newline).
    function trim(s as String) as String {
        var chars = s.toCharArray();
        var a = 0;
        var b = chars.size();
        while (a < b && isSpace(chars[a])) {
            a++;
        }
        while (b > a && isSpace(chars[b - 1])) {
            b--;
        }
        return s.substring(a, b) as String;
    }

    function isSpace(c as Char) as Boolean {
        var n = c.toNumber();
        return n == 32 || n == 9 || n == 10 || n == 13;
    }

    function endsWith(s as String, suffix as String) as Boolean {
        var n = s.length();
        var k = suffix.length();
        return n >= k && (s.substring(n - k, n) as String).equals(suffix);
    }

    // Accepts the base URL with or without a trailing "/" or "/api".
    function serviceUrl(base as String) as String {
        var u = trim(base);
        while (endsWith(u, "/")) {
            u = u.substring(0, u.length() - 1) as String;
        }
        if (endsWith(u, "/api")) {
            u = u.substring(0, u.length() - 4) as String;
        }
        return u + SERVICE_PATH;
    }

    function body(entity as String) as Dictionary {
        return {"entity_id" => trim(entity)};
    }

    function headers(token as String) as Dictionary {
        return {
            "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON,
            "Authorization" => "Bearer " + trim(token)
        };
    }

    function entityFor(action as Symbol, cfg as Dictionary) as String {
        return text(action == :open ? cfg[:open] : cfg[:lock]);
    }

    // "cfg" when the settings cannot make a valid request for this action.
    function validate(cfg as Dictionary, action as Symbol) as String? {
        var url = trim(text(cfg[:url]));
        if (url.find("https://") != 0
                || trim(text(cfg[:token])).length() == 0
                || trim(entityFor(action, cfg)).length() == 0) {
            return "cfg";
        }
        return null;
    }

    function text(v) as String {
        return v == null ? "" : v.toString();
    }
}
