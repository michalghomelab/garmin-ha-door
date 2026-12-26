import Toybox.Lang;
import Toybox.Test;

(:test)
function geoPolygonLimit(l as Logger) as Boolean {
    var p = Geometry.halfPolygon(true);
    return p.size() >= 20 && p.size() <= 64;
}

(:test)
function geoTopInside(l as Logger) as Boolean {
    var p = Geometry.halfPolygon(true);
    for (var i = 0; i < p.size(); i++) {
        var dx = p[i][0] - 130;
        var dy = p[i][1] - 130;
        Test.assertMessage(p[i][1] <= 126, "point below the cut: " + p[i]);
        Test.assertMessage(dx * dx + dy * dy <= 125 * 125, "point outside the bezel inset: " + p[i]);
    }
    return true;
}

(:test)
function geoTopReachesBezelInset(l as Logger) as Boolean {
    var p = Geometry.halfPolygon(true);
    var minY = 999;
    for (var i = 0; i < p.size(); i++) {
        if (p[i][1] < minY) {
            minY = p[i][1];
        }
    }
    Test.assertMessage(minY >= 5 && minY <= 7, "min y " + minY);
    return true;
}

(:test)
function geoFlatCutEnds(l as Logger) as Boolean {
    var p = Geometry.halfPolygon(true);
    var left = false;
    var right = false;
    for (var i = 0; i < p.size(); i++) {
        if (p[i][1] == 126) {
            left = left || (p[i][0] >= 26 && p[i][0] <= 27);
            right = right || (p[i][0] >= 233 && p[i][0] <= 234);
        }
    }
    Test.assertMessage(left && right, "flat cut ends missing");
    return true;
}

(:test)
function geoBottomMirrorsTop(l as Logger) as Boolean {
    var top = Geometry.halfPolygon(true);
    var bottom = Geometry.halfPolygon(false);
    T.same(top.size(), bottom.size());
    for (var i = 0; i < top.size(); i++) {
        var ex = top[i][0] - bottom[i][0];
        var ey = (260 - top[i][1]) - bottom[i][1];
        Test.assertMessage(ex >= -1 && ex <= 1 && ey >= -1 && ey <= 1, "not mirrored at " + i);
    }
    return true;
}

(:test)
function geoZones(l as Logger) as Boolean {
    T.same(:open, Geometry.zoneAt(130, 125));
    T.same(:none, Geometry.zoneAt(130, 126));
    T.same(:none, Geometry.zoneAt(130, 134));
    T.same(:lock, Geometry.zoneAt(130, 135));
    return true;
}

(:test)
function geoDisc(l as Logger) as Boolean {
    T.same(true, Geometry.inDisc(130, 130));
    T.same(true, Geometry.inDisc(130, 63));
    T.same(false, Geometry.inDisc(130, 62));
    return true;
}

(:test)
function geoRing(l as Logger) as Boolean {
    T.same([90, 90], Geometry.ringArc(1.0));
    T.same([90, -90], Geometry.ringArc(0.5));
    T.same([90, 0], Geometry.ringArc(0.25));
    T.same([90, 89], Geometry.ringArc(0.003));
    T.same(null, Geometry.ringArc(0.002));
    T.same(null, Geometry.ringArc(0.0));
    return true;
}
