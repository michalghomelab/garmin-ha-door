import Toybox.Lang;
import Toybox.Math;

// Screen geometry, ported from docs/mockups/gen_confirm.py. All sizes are
// designed on the FR955's 260x260 screen; px() scales them to the round screen
// set with fit().
module Geometry {
    const BASE = 260;       // the design's screen size
    const INSET = 6;        // halves inset from the bezel
    const GAP = 8;          // gap between the halves
    const FILLET = 18;      // radius rounding both ends of each flat cut
    const ICON_DY = 56;     // icon centre distance from the centre line
    const DISC_R = 64;      // confirmation disc radius
    const RIM = 3;          // white rim around the disc
    const RING_R = 78;      // countdown ring radius
    const RING_W = 7;       // countdown ring width
    const OUTLINE_W = 3;    // halves drawn as outlines in the bubble state

    const FILLET_STEPS = 6;
    const ARC_STEPS = 44;   // 7 + 44 + 6 = 57 points, fillPolygon allows 64

    var _size as Number = BASE;
    var _top as Array<[Number, Number]>? = null;
    var _bottom as Array<[Number, Number]>? = null;

    // Sets the screen size (width = height); called once at start-up.
    function fit(size as Number) as Void {
        if (size != _size) {
            _size = size;
            _top = null;
            _bottom = null;
        }
    }

    // A design length (>= 0) in pixels of this screen.
    function px(v as Number) as Number {
        return (v * _size + BASE / 2) / BASE;
    }

    function centre() as Number {
        return _size / 2;
    }

    // Outline of the top or bottom half as integer points (polygon closes by
    // itself along the flat cut). Computed once and cached.
    function halfPolygon(top as Boolean) as Array<[Number, Number]> {
        if (_top == null) {
            _top = buildTop();
            var b = [] as Array<[Number, Number]>;
            for (var i = 0; i < _top.size(); i++) {
                b.add([_top[i][0], _size - _top[i][1]] as [Number, Number]);
            }
            _bottom = b;
        }
        return (top ? _top : _bottom) as Array<[Number, Number]>;
    }

    // Screen coordinates, y grows downwards: a point at angle t on a circle is
    // (cx + r cos t, cy + r sin t), so t = -90 deg is 12 o'clock.
    function buildTop() as Array<[Number, Number]> {
        var c = centre();
        var r = (c - px(INSET)).toFloat();
        var h = px(GAP) / 2.0;
        var rc = px(FILLET).toFloat();
        var dx = Math.sqrt((r - rc) * (r - rc) - (h + rc) * (h + rc));
        var fcy = c - (h + rc);
        // Direction from the centre to the right fillet centre (slightly above 3 o'clock).
        var phi = Math.atan2(fcy - c, dx);
        var pts = [] as Array<[Number, Number]>;
        // Right fillet: from its touch point on the flat cut (t = 90 deg) to the bezel arc (t = phi).
        addArc(pts, c + dx, fcy, rc, Math.PI / 2, phi, FILLET_STEPS, true);
        // Bezel arc over the top, to the left fillet's touch point.
        addArc(pts, c, c, r, phi, -Math.PI - phi, ARC_STEPS, false);
        // Left fillet: back down to the flat cut.
        addArc(pts, c - dx, fcy, rc, -Math.PI - phi, -1.5 * Math.PI, FILLET_STEPS, false);
        return pts;
    }

    function addArc(pts as Array<[Number, Number]>, cx as Numeric, cy as Numeric, r as Numeric,
                    t0 as Numeric, t1 as Numeric, steps as Number, withFirst as Boolean) as Void {
        for (var k = withFirst ? 0 : 1; k <= steps; k++) {
            var t = t0 + (t1 - t0) * k / steps;
            pts.add([
                Math.round(cx + r * Math.cos(t)).toNumber(),
                Math.round(cy + r * Math.sin(t)).toNumber()
            ] as [Number, Number]);
        }
    }

    // Which half a tap hit; the gap between the halves hits nothing.
    function zoneAt(x as Number, y as Number) as Symbol {
        if (y < centre() - px(GAP) / 2) {
            return :open;
        }
        if (y > centre() + px(GAP) / 2) {
            return :lock;
        }
        return :none;
    }

    // Tap on the confirmation disc (rim included).
    function inDisc(x as Number, y as Number) as Boolean {
        var dx = x - centre();
        var dy = y - centre();
        var r = px(DISC_R) + px(RIM);
        return dx * dx + dy * dy <= r * r;
    }

    // Countdown ring for Dc.drawArc(..., ARC_CLOCKWISE, start, end): starts at
    // 12 o'clock, frac of a full turn remains. drawArc draws a full circle when
    // start == end, so a full ring is [90, 90] and a ring under 1 degree is null.
    function ringArc(frac as Numeric) as Array<Number>? {
        if (frac >= 1.0) {
            return [90, 90];
        }
        var deg = 360 * frac;
        if (deg < 1) {
            return null;
        }
        return [90, 90 - deg.toNumber()];
    }
}
