import Toybox.Activity;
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

// Griz Esports: a Fenix 8 Pro (454 x 454 AMOLED) watch face.
// The dimmed Griz Esports logo is a background picture (one per color); the time sits on top of it,
// and battery %, heart rate and temperature (F) live on a game controller at the bottom.
// Coordinates are authored on a 454 x 454 grid and scaled to the real screen.
//
// Palette order: accent, text, muted text, controller body
const PALETTES = [
    [0xC0476E, 0xF2EEE8, 0xA9A6A2, 0x16120F],  // 0: Maroon
    [0xE08A33, 0xF2EEE8, 0xA9A6A2, 0x16120F],  // 1: Orange
    [0xB9BBC2, 0xF2EEE8, 0xA9A6A2, 0x16120F]   // 2: Silver
];

class GrizView extends WatchUi.WatchFace {

    private var _s as Float = 1.0;
    private var _sleeping as Boolean = false;

    private var _logo = null;
    private var _logoIndex as Number = -1;

    private var _leftGrip as Array = [];
    private var _rightGrip as Array = [];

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
            var fTime = Graphics.getVectorFont({:face => face, :size => px(136)});
            var fAmpm = Graphics.getVectorFont({:face => face, :size => px(34)});
            var fData = Graphics.getVectorFont({:face => face, :size => px(25)});
            var fUnit = Graphics.getVectorFont({:face => face, :size => px(15)});
            var fDate = Graphics.getVectorFont({:face => face, :size => px(21)});
            if (fTime != null) { _fTime = fTime; }
            if (fAmpm != null) { _fAmpm = fAmpm; }
            if (fData != null) { _fData = fData; }
            if (fUnit != null) { _fUnit = fUnit; }
            if (fDate != null) { _fDate = fDate; }
        }

        var lg = [96, 374, 98, 396, 110, 408, 138, 408, 152, 394, 152, 374];
        _leftGrip = [];
        _rightGrip = [];
        for (var i = 0; i < lg.size(); i += 2) {
            _leftGrip.add(pt(lg[i], lg[i + 1]));
            _rightGrip.add(pt(454 - lg[i], lg[i + 1]));
        }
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
        var ci = Application.Properties.getValue("LogoColor");
        if (ci == null || !(ci instanceof Number) || ci < 0 || ci >= PALETTES.size()) { ci = 0; }
        var p = PALETTES[ci] as Array;

        var clock = System.getClockTime();
        var h12 = clock.hour % 12;
        if (h12 == 0) { h12 = 12; }
        var timeStr = Lang.format("$1$:$2$", [h12.format("%02d"), clock.min.format("%02d")]);
        var ampm = clock.hour < 12 ? "AM" : "PM";

        if (_sleeping) {
            drawSleep(dc, p, timeStr);
            return;
        }

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        drawLogo(dc, ci);
        drawRing(dc, p);
        drawTime(dc, p, timeStr, ampm);
        drawController(dc, p);
    }

    // ---------------------------------------------------------------- helpers

    private function px(v as Numeric) as Number {
        return (v * _s).toNumber();
    }

    private function pt(x as Numeric, y as Numeric) as Array {
        return [px(x), px(y)];
    }

    // Text with a 2px black outline so it reads over the logo.
    private function drawOutlined(dc as Dc, x as Number, y as Number, text as String, font, color as Number, just as Number) as Void {
        var o = px(2);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x - o, y - o, font, text, just);
        dc.drawText(x + o, y - o, font, text, just);
        dc.drawText(x - o, y + o, font, text, just);
        dc.drawText(x + o, y + o, font, text, just);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, just);
    }

    // ------------------------------------------------------------------- logo

    // The logo is pre-drawn (dim, on black) as a full-screen picture, one per color.
    private function drawLogo(dc as Dc, ci as Number) as Void {
        if (_logo == null || _logoIndex != ci) {
            _logo = null;
            if (ci == 1) {
                _logo = WatchUi.loadResource(Rez.Drawables.LogoOrange);
            } else if (ci == 2) {
                _logo = WatchUi.loadResource(Rez.Drawables.LogoSilver);
            } else {
                _logo = WatchUi.loadResource(Rez.Drawables.LogoMaroon);
            }
            _logoIndex = ci;
        }
        var off = (dc.getWidth() - px(454)) / 2;
        dc.drawBitmap(off, off, _logo);
    }

    private function drawRing(dc as Dc, p as Array) as Void {
        dc.setColor(lerpColor(0x000000, p[0], 0.55), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(px(227), px(227), px(222));
        dc.setPenWidth(1);
    }

    private function lerpColor(a as Number, b as Number, t as Numeric) as Number {
        var ar = (a >> 16) & 0xFF; var ag = (a >> 8) & 0xFF; var ab = a & 0xFF;
        var br = (b >> 16) & 0xFF; var bg = (b >> 8) & 0xFF; var bb = b & 0xFF;
        var r = (ar + (br - ar) * t).toNumber();
        var g = (ag + (bg - ag) * t).toNumber();
        var bl = (ab + (bb - ab) * t).toNumber();
        return (r << 16) | (g << 8) | bl;
    }

    // ------------------------------------------------------------- digital time

    private function drawTime(dc as Dc, p as Array, timeStr as String, ampm as String) as Void {
        var cx = px(227);
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$  $2$ $3$", [info.day_of_week, info.day.format("%d"), info.month]).toUpper();
        drawOutlined(dc, cx, px(30), dateStr, _fDate, p[2], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Time with a leading zero (08:42), AM/PM to the right.
        var wT = dc.getTextWidthInPixels(timeStr, _fTime);
        var wA = dc.getTextWidthInPixels(ampm, _fAmpm);
        var gap = px(8);
        var x0 = cx - (wT + gap + wA) / 2;
        drawOutlined(dc, x0, px(150), timeStr, _fTime, p[1], J);
        drawOutlined(dc, x0 + wT + gap, px(180), ampm, _fAmpm, p[0], J);
    }

    // --------------------------------------------------------------- controller

    // Draws a filled polygon with a 2-3px accent outline.
    private function outlinedPoly(dc as Dc, pts as Array, p as Array) as Void {
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
        dc.setPenWidth(px(5));
        var n = pts.size();
        for (var i = 0; i < n; i++) {
            var a = pts[i] as Array;
            var b = pts[(i + 1) % n] as Array;
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
        dc.setPenWidth(1);
        dc.setColor(p[3], Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    private function outlinedRound(dc as Dc, x as Number, y as Number, w as Number, h as Number, r as Number, p as Array) as Void {
        var e = 3;
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(x - e), px(y - e), px(w + 2 * e), px(h + 2 * e), px(r + e));
        dc.setColor(p[3], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(x), px(y), px(w), px(h), px(r));
    }

    private function drawController(dc as Dc, p as Array) as Void {
        // Shoulder bumpers, grips, then the body (accent outline first, dark fill on top of each).
        outlinedRound(dc, 108, 326, 64, 16, 8, p);
        outlinedRound(dc, 282, 326, 64, 16, 8, p);
        outlinedPoly(dc, _leftGrip, p);
        outlinedPoly(dc, _rightGrip, p);
        outlinedRound(dc, 88, 336, 278, 58, 28, p);
        // Re-cover the seams where the grips meet the body.
        dc.setColor(p[3], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(88), px(336), px(278), px(58), px(28));
        dc.fillRectangle(px(112), px(380), px(30), px(24));
        dc.fillRectangle(px(312), px(380), px(30), px(24));

        // D-pad (left) and face buttons (right).
        dc.setColor(p[2], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(112.5), px(351), px(9), px(28), px(2));
        dc.fillRoundedRectangle(px(103), px(360.5), px(28), px(9), px(2));
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.fillCircle(px(336), px(353), px(5));
        dc.drawCircle(px(336), px(377), px(5));
        dc.drawCircle(px(324), px(365), px(5));
        dc.drawCircle(px(348), px(365), px(5));
        dc.setPenWidth(1);

        // Readouts: icon on top, value below.
        var bat = System.getSystemStats().battery.toNumber();
        drawBatteryIcon(dc, 161, 350, bat, p);
        readout(dc, 161, 374, bat.format("%d"), "%", p);

        var hr = heartRate();
        drawHeartIcon(dc, 227, 350, p);
        readout(dc, 227, 374, hr == null ? "--" : hr.format("%d"), "", p);

        var temp = temperatureF();
        drawThermoIcon(dc, 293, 350, p);
        readout(dc, 293, 374, temp == null ? "--" : temp.format("%d"), "°F", p);
    }

    private function readout(dc as Dc, cx as Number, y as Number, value as String, unit as String, p as Array) as Void {
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var wv = dc.getTextWidthInPixels(value, _fData);
        var wu = 0;
        if (unit.length() > 0) { wu = dc.getTextWidthInPixels(unit, _fUnit) + px(2); }
        var x = px(cx) - (wv + wu) / 2;
        drawOutlined(dc, x, px(y), value, _fData, p[1], J);
        if (unit.length() > 0) {
            drawOutlined(dc, x + wv + px(2), px(y + 3), unit, _fUnit, p[2], J);
        }
    }

    private function drawBatteryIcon(dc as Dc, x as Number, y as Number, bat as Number, p as Array) as Void {
        var l = x - 12;
        var t = y - 7;
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(px(l), px(t), px(21), px(13), px(3));
        dc.setPenWidth(1);
        dc.fillRectangle(px(l + 22.5), px(t + 4), px(2.5), px(5));
        dc.fillRectangle(px(l + 3), px(t + 3), px(15.0 * bat / 100.0) + 1, px(7));
    }

    private function drawHeartIcon(dc as Dc, x as Number, y as Number, p as Array) as Void {
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(px(x - 3.7), px(y - 2.5), px(4.4));
        dc.fillCircle(px(x + 3.7), px(y - 2.5), px(4.4));
        dc.fillPolygon([pt(x - 7.8, y - 1.2), pt(x + 7.8, y - 1.2), pt(x, y + 8.5)]);
    }

    private function drawThermoIcon(dc as Dc, x as Number, y as Number, p as Array) as Void {
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(px(x - 2.5), px(y - 9), px(5), px(12), px(2.5));
        dc.setPenWidth(1);
        dc.fillCircle(px(x), px(y + 4.5), px(4.4));
    }

    // ------------------------------------------------------------------- data

    // Current heart rate: live value when available, otherwise the most recent history sample.
    private function heartRate() as Number or Null {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var sample = it.next();
                if (sample != null && sample.heartRate != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return sample.heartRate;
                }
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
        dc.setColor(p[2], Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(227), px(227), _fTime, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
