import Toybox.Lang;
import Toybox.Test;

// Comparison helper for unit tests: Numbers, Floats, Strings, Symbols, null and
// (nested) Arrays element by element. A mismatch fails the running test.
module T {
    function same(expected, actual) as Void {
        if (!equal(expected, actual)) {
            Test.assertMessage(false, "expected " + str(expected) + " got " + str(actual));
        }
    }

    function equal(a, b) as Boolean {
        if (a == null || b == null) {
            return a == null && b == null;
        }
        if (a instanceof Array || b instanceof Array) {
            if (!(a instanceof Array) || !(b instanceof Array) || a.size() != b.size()) {
                return false;
            }
            for (var i = 0; i < a.size(); i++) {
                if (!equal(a[i], b[i])) {
                    return false;
                }
            }
            return true;
        }
        return a == b || a.equals(b);
    }

    function str(v) as String {
        return v == null ? "null" : v.toString();
    }
}
