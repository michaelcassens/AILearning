import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// Aloha: a Hawaii watch face for the Fenix 8 Pro (454 x 454 AMOLED).
// All coordinates are authored on a 454 x 454 grid and scaled to the real screen.
//
// Palette order: bg, sky top, sky mid, horizon glow, sea near horizon, sea deep, foam,
//                far ridge, land, cloud, board, text, muted text, accent
const PALETTES = [
    // 0: Kona Dusk
    [0x0E151A, 0x101B23, 0x3B4650, 0xB9876F, 0x3A4F57, 0x14252D, 0xD9D2C4, 0x3A4A4B, 0x1F2F2C, 0xD8CDC0, 0x0F1A1F, 0xEFE9DC, 0xA8AEA8, 0xCF9F86],
    // 1: Trade Wind
    [0x0D1218, 0x111B26, 0x3D4F60, 0x94A8B8, 0x3B566A, 0x132532, 0xDEE6EC, 0x3C4E5B, 0x1C2B35, 0xDFE5EA, 0x0E1720, 0xE9EEF2, 0xA3B0BB, 0x8EA8BC]
];

const HORIZON = 318;

class AlohaView extends WatchUi.WatchFace {

    private var _s as Float = 1.0;
    private var _sleeping as Boolean = false;

    private var _giantFar as Array = [];
    private var _giant as Array = [];
    private var _headFar as Array = [];
    private var _head as Array = [];
    private var _board as Array = [];

    private var _fTime = Graphics.FONT_NUMBER_HOT;
    private var _fAmpm = Graphics.FONT_SMALL;
    private var _fData = Graphics.FONT_SMALL;
    private var _fUnit = Graphics.FONT_XTINY;
    private var _fDate = Graphics.FONT_XTINY;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _s = dc.getWidth() / 454.0;

        if (Graphics has :getVectorFont) {
            var face = ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"];
            var fTime = Graphics.getVectorFont({:face => face, :size => px(140)});
            var fAmpm = Graphics.getVectorFont({:face => face, :size => px(34)});
            var fData = Graphics.getVectorFont({:face => face, :size => px(26)});
            var fUnit = Graphics.getVectorFont({:face => face, :size => px(16)});
            var fDate = Graphics.getVectorFont({:face => face, :size => px(21)});
            if (fTime != null) { _fTime = fTime; }
            if (fAmpm != null) { _fAmpm = fAmpm; }
            if (fData != null) { _fData = fData; }
            if (fUnit != null) { _fUnit = fUnit; }
            if (fDate != null) { _fDate = fDate; }
        }

        // Sleeping Giant (Kauai): a distant ridge and the giant lying on his back.
        _giantFar = smoothPoly([20, 322, 80, 298, 160, 268, 240, 250, 320, 252, 390, 268, 454, 284], 346);
        _giant = smoothPoly([50, 324, 80, 310, 100, 292, 118, 276, 136, 272, 148, 284, 160, 296, 176, 286, 206, 268, 236, 262, 256, 274, 272, 284, 298, 266, 330, 256, 356, 268, 382, 284, 410, 292, 436, 304, 454, 314], 346);

        // Diamond Head (Honolulu): the Koolau ridge behind, then the crater with its long left slope.
        _headFar = smoothPoly([0, 324, 70, 296, 150, 274, 230, 282, 290, 300, 330, 320], 346);
        _head = smoothPoly([90, 326, 150, 320, 210, 306, 262, 288, 316, 264, 362, 246, 396, 238, 412, 246, 428, 244, 442, 256, 454, 274], 346);

        buildBoard();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var pi = Application.Properties.getValue("Palette");
        if (pi == null || !(pi instanceof Number) || pi < 0 || pi >= PALETTES.size()) { pi = 0; }
        var sc = Application.Properties.getValue("Scene");
        if (sc == null || !(sc instanceof Number) || sc < 0 || sc > 1) { sc = 0; }
        var p = PALETTES[pi] as Array;

        var clock = System.getClockTime();
        var h12 = clock.hour % 12;
        if (h12 == 0) { h12 = 12; }
        var timeStr = Lang.format("$1$:$2$", [h12.format("%02d"), clock.min.format("%02d")]);
        var ampm = clock.hour < 12 ? "AM" : "PM";

        if (_sleeping) {
            drawSleep(dc, p, timeStr);
            return;
        }

        // Seconds since midnight drive the clouds (slow) and the water (while awake).
        var secs = clock.hour * 3600 + clock.min * 60 + clock.sec;

        dc.setColor(p[0], p[0]);
        dc.clear();
        drawSky(dc, p);
        drawClouds(dc, p, secs);
        drawLand(dc, p, sc);
        drawSea(dc, p, secs);
        drawBezel(dc, p);
        drawTime(dc, p, timeStr, ampm);
        drawBoard(dc, p);
    }

    // ---------------------------------------------------------------- helpers

    private function px(v as Numeric) as Number {
        return (v * _s).toNumber();
    }

    private function pt(x as Numeric, y as Numeric) as Array {
        return [px(x), px(y)];
    }

    private function lerpColor(a as Number, b as Number, t as Numeric) as Number {
        var ar = (a >> 16) & 0xFF; var ag = (a >> 8) & 0xFF; var ab = a & 0xFF;
        var br = (b >> 16) & 0xFF; var bg = (b >> 8) & 0xFF; var bb = b & 0xFF;
        var r = (ar + (br - ar) * t).toNumber();
        var g = (ag + (bg - ag) * t).toNumber();
        var bl = (ab + (bb - ab) * t).toNumber();
        return (r << 16) | (g << 8) | bl;
    }

    // Closed polygon through the points, with rounded corners (quadratic curves between midpoints).
    private function smoothPoly(flat as Array, closeY as Numeric) as Array {
        var n = flat.size() / 2;
        var out = [];
        out.add(pt(flat[0], closeY));
        out.add(pt(flat[0], flat[1]));
        var sx = flat[0].toFloat();
        var sy = flat[1].toFloat();
        for (var i = 1; i < n - 1; i++) {
            var cx = flat[i * 2].toFloat();
            var cy = flat[i * 2 + 1].toFloat();
            var mx = (cx + flat[(i + 1) * 2]) / 2.0;
            var my = (cy + flat[(i + 1) * 2 + 1]) / 2.0;
            for (var k = 1; k <= 4; k++) {
                var t = k / 4.0;
                var a = (1.0 - t) * (1.0 - t);
                var b = 2.0 * (1.0 - t) * t;
                var c = t * t;
                out.add(pt(a * sx + b * cx + c * mx, a * sy + b * cy + c * my));
            }
            sx = mx;
            sy = my;
        }
        out.add(pt(flat[(n - 1) * 2], flat[(n - 1) * 2 + 1]));
        out.add(pt(flat[(n - 1) * 2], closeY));
        return out;
    }

    // Surfboard outline: rounded tail on the left, pointed nose on the right.
    private function buildBoard() as Void {
        var x0 = 107;
        var w = 240;
        var cy = 384;
        var hh = 44;
        var top = [];
        var bot = [];
        for (var x = x0; x <= x0 + w; x += 6) {
            var u = (x - x0) / w.toFloat();
            var tail = Math.sqrt(u * 8.0);
            if (tail > 1.0) { tail = 1.0; }
            var nose = Math.pow(1.0 - u * u * u, 0.7);
            var h = hh * tail * nose;
            top.add(pt(x, cy - h));
            bot.add(pt(x, cy + h));
        }
        _board = [];
        for (var i = 0; i < top.size(); i++) {
            _board.add(top[i]);
        }
        for (var j = bot.size() - 1; j >= 0; j--) {
            _board.add(bot[j]);
        }
    }

    private function seaAt(p as Array, y as Numeric) as Number {
        var t = (y - HORIZON) / (454.0 - HORIZON);
        if (t < 0.0) { t = 0.0; }
        if (t > 1.0) { t = 1.0; }
        return lerpColor(p[4], p[5], t);
    }

    // Text with a 2px outline so it reads over the scene.
    private function drawOutlined(dc as Dc, x as Number, y as Number, text as String, font, color as Number, edge as Number, just as Number) as Void {
        var o = px(2);
        dc.setColor(edge, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x - o, y - o, font, text, just);
        dc.drawText(x + o, y - o, font, text, just);
        dc.drawText(x - o, y + o, font, text, just);
        dc.drawText(x + o, y + o, font, text, just);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, just);
    }

    // -------------------------------------------------------------------- sky

    private function drawSky(dc as Dc, p as Array) as Void {
        var w = dc.getWidth();
        var horizonSky = lerpColor(p[2], p[3], 0.85);
        for (var y = 0; y < HORIZON; y += 4) {
            var t = y / (HORIZON * 1.0);
            var col;
            if (t < 0.62) {
                col = lerpColor(p[1], p[2], t / 0.62);
            } else {
                col = lerpColor(p[2], horizonSky, (t - 0.62) / 0.38);
            }
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, px(y), w, px(4) + 1);
        }

        // Sun glow at the horizon: stacked ellipses, outer to inner.
        var base = lerpColor(p[2], p[3], 0.5);
        for (var i = 0; i < 5; i++) {
            var f = 1.0 - i * 0.2;
            dc.setColor(lerpColor(base, p[3], 0.15 + 0.12 * i), Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(px(330), px(HORIZON), px(130 * f), px(70 * f));
        }
    }

    private function cloud(dc as Dc, x as Numeric, y as Numeric, w as Numeric, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(px(x), px(y), px(w), px(w * 0.22));
        dc.fillEllipse(px(x - w * 0.35), px(y - w * 0.1), px(w * 0.5), px(w * 0.2));
        dc.fillEllipse(px(x + w * 0.3), px(y - w * 0.06), px(w * 0.42), px(w * 0.17));
    }

    private function cloudX(base as Numeric, speed as Float, secs as Number) as Number {
        var span = 454 + 140;
        var x = (base + secs * speed).toNumber() % span;
        return x - 70;
    }

    private function drawClouds(dc as Dc, p as Array, secs as Number) as Void {
        var near = lerpColor(p[2], p[3], 0.3);
        var colA = lerpColor(near, p[9], 0.22);
        var colB = lerpColor(near, p[9], 0.3);
        // Back layer: slow. Front layer: a little faster. About 1 and 2 pixels per minute.
        cloud(dc, cloudX(90, 0.02, secs), 224, 52, colA);
        cloud(dc, cloudX(300, 0.02, secs), 206, 66, colA);
        cloud(dc, cloudX(190, 0.035, secs), 258, 40, colB);
        cloud(dc, cloudX(400, 0.035, secs), 242, 46, colB);
    }

    // ------------------------------------------------------------------- land

    private function drawLand(dc as Dc, p as Array, scene as Number) as Void {
        if (scene == 0) {
            dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(_giantFar);
            dc.setColor(p[8], Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(_giant);
        } else {
            dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(_headFar);
            // Waikiki skyline, small and muted.
            dc.setColor(p[8], Graphics.COLOR_TRANSPARENT);
            var bx = [112, 122, 131, 143, 153, 166, 177, 189];
            for (var i = 0; i < bx.size(); i++) {
                var h = 8.0 + 11.0 * Math.sin(i * 1.9 + 0.4).abs();
                dc.fillRectangle(px(bx[i]), px(HORIZON + 4 - h), px(7), px(h + 6));
            }
            dc.fillPolygon(_head);
        }
    }

    // -------------------------------------------------------------------- sea

    private function drawSea(dc as Dc, p as Array, secs as Number) as Void {
        var w = dc.getWidth();
        for (var y = HORIZON; y < 454; y += 6) {
            dc.setColor(seaAt(p, y), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, px(y), w, px(6) + 1);
        }
        dc.setColor(lerpColor(p[4], p[6], 0.25), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, px(HORIZON), w, px(HORIZON));

        // Sun glints: a few small ellipses that brighten and fade.
        var gx = [330, 322, 338, 326, 334];
        var gy = [326, 334, 342, 436, 446];
        var gr = [11, 15, 18, 20, 14];
        for (var g = 0; g < gx.size(); g++) {
            var b = (Math.sin(secs * 0.6 + g * 1.3) + 1.0) / 2.0;
            dc.setColor(lerpColor(seaAt(p, gy[g]), p[6], 0.1 + 0.7 * b * b), Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(px(gx[g]), px(gy[g]), px(gr[g]), px(2));
        }

        // Wave lines. Each row slides sideways at its own speed (pixels per second), so deeper rows move faster.
        var wy = [328, 342, 360, 382, 404, 428, 444];
        var amp = [1.6, 2.0, 2.4, 2.6, 3.0, 3.2, 3.4];
        var spd = [2.0, 2.0, 3.0, 3.0, 4.0, 4.0, 4.0];
        var alpha = [0.28, 0.26, 0.34, 0.28, 0.38, 0.34, 0.26];
        for (var r = 0; r < wy.size(); r++) {
            var v = secs * spd[r];
            var off = v - Math.floor(v / 60.0) * 60.0;
            dc.setColor(lerpColor(seaAt(p, wy[r]), p[6], alpha[r]), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(r < 2 ? 1 : 2);
            var px0 = 0;
            var py0 = px(wy[r] + amp[r] * Math.sin(off / 60.0 * 2.0 * Math.PI));
            for (var x = 8; x <= 454; x += 8) {
                var px1 = px(x);
                var py1 = px(wy[r] + amp[r] * Math.sin((x + off) / 60.0 * 2.0 * Math.PI));
                dc.drawLine(px0, py0, px1, py1);
                px0 = px1;
                py0 = py1;
            }
        }
        dc.setPenWidth(1);
    }

    // ----------------------------------------------------------------- bezel

    private function drawBezel(dc as Dc, p as Array) as Void {
        var c = px(227);
        for (var k = 0; k < 60; k++) {
            var a = k * 6 * Math.PI / 180.0;
            var major = (k % 5 == 0);
            var r1 = major ? 203 : 212;
            var r2 = 218;
            var col = (k == 0) ? p[13] : (major ? p[11] : p[12]);
            var sa = Math.sin(a);
            var ca = Math.cos(a);
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(major ? 3 : 1);
            dc.drawLine(c + px(r1 * sa), c - px(r1 * ca), c + px(r2 * sa), c - px(r2 * ca));
        }
        dc.setPenWidth(1);
    }

    // ------------------------------------------------------------- digital time

    private function drawTime(dc as Dc, p as Array, timeStr as String, ampm as String) as Void {
        var cx = px(227);
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$  $2$ $3$", [info.day_of_week, info.day.format("%d"), info.month]).toUpper();
        drawOutlined(dc, cx, px(66), dateStr, _fDate, p[12], p[1], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Time with a leading zero (08:42), AM/PM to the right.
        var wT = dc.getTextWidthInPixels(timeStr, _fTime);
        var wA = dc.getTextWidthInPixels(ampm, _fAmpm);
        var gap = px(8);
        var x0 = cx - (wT + gap + wA) / 2;
        drawOutlined(dc, x0, px(135), timeStr, _fTime, p[11], p[1], J);
        drawOutlined(dc, x0 + wT + gap, px(165), ampm, _fAmpm, p[13], p[1], J);
    }

    // ----------------------------------------------------------------- longboard

    private function drawBoard(dc as Dc, p as Array) as Void {
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var cy = 384;
        var c1 = 124;
        var c2 = 222;
        var r1 = cy - 13;
        var r2 = cy + 13;
        var tx = 34;

        // Board body, outline and stringer.
        dc.setColor(p[10], Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(_board);
        dc.setColor(lerpColor(p[10], p[13], 0.55), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        var n = _board.size();
        for (var i = 0; i < n; i++) {
            var a = _board[i] as Array;
            var b = _board[(i + 1) % n] as Array;
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
        dc.setColor(lerpColor(p[10], p[13], 0.3), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(px(117), px(cy), px(331), px(cy));
        dc.setPenWidth(1);

        // Battery
        var bat = System.getSystemStats().battery.toNumber();
        dc.setColor(p[13], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(px(c1), px(r1 - 7), px(24), px(14), px(3));
        dc.drawLine(px(c1 + 27), px(r1 - 3), px(c1 + 27), px(r1 + 3));
        dc.setPenWidth(1);
        dc.fillRectangle(px(c1 + 3.2), px(r1 - 3.8), px(13.0 * bat / 100.0) + 1, px(7.6));
        valueWithUnit(dc, px(c1 + tx), px(r1), bat.format("%d"), "%", p, J);

        // Steps
        var steps = ActivityMonitor.getInfo().steps;
        dc.setColor(p[13], Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(px(c2 + 5.1), px(r1 - 11 + 11.9), px(3.4), px(5.1));
        dc.fillEllipse(px(c2 + 5.1), px(r1 - 11 + 3.1), px(2.4), px(2.6));
        dc.fillEllipse(px(c2 + 15.3), px(r1 - 11 + 8.9), px(3.4), px(5.1));
        dc.fillEllipse(px(c2 + 15.3), px(r1 - 11 + 0.3), px(2.4), px(2.6));
        valueWithUnit(dc, px(c2 + tx), px(r1), steps == null ? "--" : withCommas(steps), "", p, J);

        // UV index: a small sun.
        var uv = uvIndex();
        var sx = c1 + 12;
        dc.setColor(p[13], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(px(sx), px(r2), px(3.6));
        dc.setPenWidth(2);
        for (var k = 0; k < 8; k++) {
            var ang = k * Math.PI / 4.0;
            dc.drawLine(px(sx + 6.2 * Math.cos(ang)), px(r2 + 6.2 * Math.sin(ang)), px(sx + 9.0 * Math.cos(ang)), px(r2 + 9.0 * Math.sin(ang)));
        }
        dc.setPenWidth(1);
        valueWithUnit(dc, px(c1 + tx), px(r2), uv == null ? "--" : uv.format("%d"), " UV", p, J);

        // Temperature (Fahrenheit)
        var temp = temperatureF();
        dc.setColor(p[13], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(px(c2 + 11), px(r2 - 9), px(5), px(11), px(2.5));
        dc.setPenWidth(1);
        dc.fillCircle(px(c2 + 13.5), px(r2 + 3), px(4.3));
        valueWithUnit(dc, px(c2 + tx), px(r2), temp == null ? "--" : temp.format("%d"), "°F", p, J);
    }

    private function valueWithUnit(dc as Dc, x as Number, y as Number, value as String, unit as String, p as Array, just as Number) as Void {
        drawOutlined(dc, x, y, value, _fData, p[11], p[10], just);
        if (unit.length() > 0) {
            var w = dc.getTextWidthInPixels(value, _fData);
            drawOutlined(dc, x + w + px(2), y + px(3), unit, _fUnit, p[12], p[10], just);
        }
    }

    private function withCommas(n as Number) as String {
        var s = n.abs().format("%d");
        var out = "";
        var cnt = 0;
        for (var i = s.length() - 1; i >= 0; i--) {
            out = s.substring(i, i + 1) + out;
            cnt++;
            if (cnt % 3 == 0 && i > 0) { out = "," + out; }
        }
        return n < 0 ? "-" + out : out;
    }

    // UV index from Garmin Weather, when the watch and phone provide it.
    private function uvIndex() as Number or Null {
        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && (cc has :uvIndex) && cc.uvIndex != null) {
                return Math.round(cc.uvIndex.toFloat()).toNumber();
            }
        }
        return null;
    }

    private function temperatureF() as Number or Null {
        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.temperature != null) {
                return Math.round(cc.temperature * 9.0 / 5.0 + 32.0).toNumber();
            }
        }
        return null;
    }

    // ------------------------------------------------------- low power (AMOLED)

    // Only a dim time, to protect the AMOLED and save battery.
    private function drawSleep(dc as Dc, p as Array, timeStr as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(p[12], Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(227), px(227), _fTime, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
