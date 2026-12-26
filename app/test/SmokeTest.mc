import Toybox.Lang;
import Toybox.Test;

(:test)
function smokeSame(logger as Logger) as Boolean {
    T.same(4, 2 + 2);
    T.same("ab", "a" + "b");
    T.same([1, [2]], [1, [2]]);
    return true;
}
