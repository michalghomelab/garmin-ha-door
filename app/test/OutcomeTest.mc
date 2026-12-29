import Toybox.Lang;
import Toybox.Test;

(:test)
function outClassify(l as Logger) as Boolean {
    T.same(true, Outcome.classify(200, [{"entity_id" => "button.x"}])[:ok]);
    T.same("cfg", Outcome.classify(200, [])[:label]);
    T.same("cfg", Outcome.classify(200, null)[:label]);
    T.same("cfg", Outcome.classify(200, {"a" => 1})[:label]);
    T.same(false, Outcome.classify(200, [])[:ok]);
    T.same("401", Outcome.classify(401, null)[:label]);
    T.same("-104", Outcome.classify(-104, null)[:label]);
    T.same(false, Outcome.classify(401, null)[:ok]);
    return true;
}

(:test)
function outPaths(l as Logger) as Boolean {
    T.same(:phone, Outcome.firstPath(true, true));
    T.same(:wifi, Outcome.firstPath(false, true));
    T.same(:wifi, Outcome.afterPhoneFailure(:open, -104, true));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -104, true));
    T.same(:show, Outcome.afterPhoneFailure(:open, -2, true));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -2, true));
    T.same(:show, Outcome.afterPhoneFailure(:open, -3, true));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -3, true));
    T.same(:show, Outcome.afterPhoneFailure(:open, -300, true));
    T.same(:wifi, Outcome.afterPhoneFailure(:lock, -300, true));
    T.same(:show, Outcome.afterPhoneFailure(:lock, 401, true));
    T.same(:show, Outcome.afterPhoneFailure(:open, 500, true));
    return true;
}

(:test)
function outPathsWithoutWifi(l as Logger) as Boolean {
    T.same(:phone, Outcome.firstPath(true, false));
    T.same(:none, Outcome.firstPath(false, false));
    T.same(:show, Outcome.afterPhoneFailure(:open, -104, false));
    T.same(:show, Outcome.afterPhoneFailure(:lock, -104, false));
    T.same(:show, Outcome.afterPhoneFailure(:lock, -2, false));
    return true;
}

// No answer came back, so the command may still have reached HA.
(:test)
function outUnanswered(l as Logger) as Boolean {
    var unsure = ["-2", "-3", "-300", "-1004", "t/o"];
    for (var i = 0; i < unsure.size(); i++) {
        Test.assertMessage(Outcome.unanswered(unsure[i]), unsure[i] + " means no answer");
    }
    var sure = ["", "cfg", "-104", "-1003", "401", "500"];
    for (var i = 0; i < sure.size(); i++) {
        Test.assertMessage(!Outcome.unanswered(sure[i]), sure[i] + " is a definite result");
    }
    return true;
}

// Shown as words instead of the code: the phone is away and there is no Wi-Fi.
(:test)
function outNoPhone(l as Logger) as Boolean {
    T.same(true, Outcome.noPhone("-104"));
    T.same(false, Outcome.noPhone("-2"));
    T.same(false, Outcome.noPhone("cfg"));
    T.same(false, Outcome.noPhone(""));
    return true;
}
