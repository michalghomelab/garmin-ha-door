import Toybox.Lang;
import Toybox.Test;

const CMD_H = "https://ha.example";
const CMD_S = "/api/services/button/press";

(:test)
function cmdUrlVariants(l as Logger) as Boolean {
    T.same(CMD_H + CMD_S, Command.serviceUrl(CMD_H));
    T.same(CMD_H + CMD_S, Command.serviceUrl(CMD_H + "/"));
    T.same(CMD_H + CMD_S, Command.serviceUrl(CMD_H + "/api"));
    T.same(CMD_H + CMD_S, Command.serviceUrl(CMD_H + "/api/"));
    T.same(CMD_H + CMD_S, Command.serviceUrl(" " + CMD_H + "\n"));
    return true;
}

(:test)
function cmdTrimmed(l as Logger) as Boolean {
    T.same("button.x", Command.body(" button.x\n")["entity_id"]);
    T.same("Bearer abc", Command.headers("abc \n")["Authorization"]);
    T.same("", Command.trim(" \t\r\n"));
    T.same("a b", Command.trim("\ta b "));
    return true;
}

(:test)
function cmdEntityFor(l as Logger) as Boolean {
    var cfg = {:url => CMD_H, :token => "t", :open => "button.o", :lock => "button.l"};
    T.same("button.o", Command.entityFor(:open, cfg));
    T.same("button.l", Command.entityFor(:lock, cfg));
    return true;
}

(:test)
function cmdValidate(l as Logger) as Boolean {
    var ok = {:url => CMD_H, :token => "t", :open => "button.o", :lock => "button.l"};
    T.same(null, Command.validate(ok, :open));
    T.same("cfg", Command.validate({:url => CMD_H, :token => " ", :open => "button.o", :lock => "button.l"}, :open));
    T.same("cfg", Command.validate({:url => "http://ha.example", :token => "t", :open => "o", :lock => "l"}, :lock));
    T.same("cfg", Command.validate({:url => CMD_H, :token => "t", :open => "", :lock => "button.l"}, :open));
    T.same(null, Command.validate({:url => CMD_H, :token => "t", :open => "", :lock => "button.l"}, :lock));
    return true;
}

(:test)
function settingsReadReleaseDefaults(l as Logger) as Boolean {
    // The test build uses resources-release, where every setting is empty.
    var s = Settings.read();
    T.same("", s[:url]);
    T.same("", s[:token]);
    T.same("", s[:open]);
    T.same("", s[:lock]);
    return true;
}
