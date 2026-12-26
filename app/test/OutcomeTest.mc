import Toybox.Lang;
import Toybox.Test;

(:test)
function outClassify(l as Logger) as Boolean {
    T.same(true, Outcome.classify(200, [{"entity_id" => "button.x"}])[:ok]);
    T.same("?", Outcome.classify(200, [])[:label]);
    T.same("?", Outcome.classify(200, null)[:label]);
    T.same("?", Outcome.classify(200, {"a" => 1})[:label]);
    T.same(false, Outcome.classify(200, [])[:ok]);
    T.same("401", Outcome.classify(401, null)[:label]);
    T.same("-104", Outcome.classify(-104, null)[:label]);
    T.same(false, Outcome.classify(401, null)[:ok]);
    return true;
}

(:test)
function outPaths(l as Logger) as Boolean {
    T.same(:phone, Outcome.firstPath(true));
    T.same(:wifi, Outcome.firstPath(false));
    T.same(:wifi, Outcome.afterPhoneFailure(:open, -104));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -104));
    T.same(:show, Outcome.afterPhoneFailure(:open, -2));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -2));
    T.same(:show, Outcome.afterPhoneFailure(:open, -3));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -3));
    T.same(:show, Outcome.afterPhoneFailure(:open, -300));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -300));
    T.same(:show, Outcome.afterPhoneFailure(:lock, 401));
    T.same(:show, Outcome.afterPhoneFailure(:open, 500));
    return true;
}
