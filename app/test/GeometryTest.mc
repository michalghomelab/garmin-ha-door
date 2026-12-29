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

// Every round screen size in the manifest; 260 (FR955) last, so the size the
// other tests rely on is back at the end.
const GEO_SIZES = [240, 280, 360, 390, 416, 454, 466, 260];

(:test)
function geoScaledHalvesFitTheScreen(l as Logger) as Boolean {
    for (var s = 0; s < GEO_SIZES.size(); s++) {
        var size = GEO_SIZES[s];
        Geometry.fit(size);
        var c = size / 2;
        var r = c - Geometry.px(Geometry.INSET);
        var top = Geometry.halfPolygon(true);
        var bottom = Geometry.halfPolygon(false);
        Test.assertMessage(top.size() <= 64, size + ": too many points");
        var minY = size;
        for (var i = 0; i < top.size(); i++) {
            var dx = top[i][0] - c;
            var dy = top[i][1] - c;
            Test.assertMessage(dx * dx + dy * dy <= (r + 1) * (r + 1), size + ": outside the inset " + top[i]);
            Test.assertMessage(dy < 0, size + ": top half below the centre " + top[i]);
            T.same([top[i][0], size - top[i][1]], bottom[i]);
            if (top[i][1] < minY) {
                minY = top[i][1];
            }
        }
        T.same(Geometry.px(Geometry.INSET), minY);
    }
    return true;
}

(:test)
function geoScaledZonesAndDisc(l as Logger) as Boolean {
    for (var s = 0; s < GEO_SIZES.size(); s++) {
        var size = GEO_SIZES[s];
        Geometry.fit(size);
        var c = size / 2;
        var disc = Geometry.px(Geometry.DISC_R) + Geometry.px(Geometry.RIM);
        T.same(:open, Geometry.zoneAt(c, size / 4));
        T.same(:none, Geometry.zoneAt(c, c));
        T.same(:lock, Geometry.zoneAt(c, size * 3 / 4));
        T.same(true, Geometry.inDisc(c, c - disc));
        T.same(false, Geometry.inDisc(c, c - disc - 1));
    }
    return true;
}

(:test)
function geoPxScalesFromTheFr955(l as Logger) as Boolean {
    T.same(64, Geometry.px(64));
    Geometry.fit(454);
    T.same(112, Geometry.px(64));      // 111.75
    Geometry.fit(240);
    T.same(59, Geometry.px(64));       // 59.08
    Geometry.fit(260);
    T.same(64, Geometry.px(64));
    return true;
}
