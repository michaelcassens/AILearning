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

// Griz Esports: a Fenix 8 Pro (454 x 454 AMOLED) watch face.
// A solid colorway background, a small Griz Esports logo above the time, and a compact
// game controller under it that holds battery % and heart rate.
// Coordinates are authored on a 454 x 454 grid and scaled to the real screen.
//
// Palette order: background, time, AM/PM, controller body, controller outline, icons, values, muted,
//                texture light, texture dark, ring,
//                lower date, lower background, lower texture light, lower texture dark, lower ring
// The background is two-tone: the top color above the stair-step line, the lower color below it.
const PALETTES = [
    // 0: Maroon over Black
    [0x6D0029, 0xF4EFE9, 0xD9B8C4, 0x2B0011, 0xD0D1D6, 0xD0D1D6, 0xF4EFE9, 0xB7A0A8, 0x7E0A35, 0x5B0022, 0x84103F,
     0xD9B8C4, 0x1C0009, 0x2A0010, 0x120005, 0x6A1033],
    // 1: Orange over Maroon
    [0xE06E0C, 0x141414, 0x4A2606, 0x16120E, 0x16120E, 0xF08A2C, 0xF4EFE9, 0xA9A6A2, 0xEA7C1A, 0xCB610A, 0xB85A0A,
     0xF2C9A4, 0x6D0029, 0x7E0A35, 0x5B0022, 0x9C1649],
    // 2: Black over Charcoal
    [0x000000, 0xE6E7EA, 0x8E9096, 0x1A1A1D, 0x8E9096, 0xC0476E, 0xE6E7EA, 0x8E9096, 0x1B1B21, 0x0B0B0D, 0x34343A,
     0xB4B6BC, 0x26262B, 0x2F2F35, 0x1D1D21, 0x4A4A52]
];

const SPLIT_Y = 267;   // top of the lower color band (grid units)

const CK = 1.0;   // controller scale
const CY = 342;    // controller vertical center on the 454 grid

class GrizView extends WatchUi.WatchFace {

    private var _s as Float = 1.0;
    private var _sleeping as Boolean = false;

    private var _logo = null;
    private var _logoIndex as Number = -1;

    // 8-bit background: blocks on a 16 px grid, stored as flat [x, y, x, y, ...] lists.
    private var _texLight as Array = [];
    private var _texDark as Array = [];
    private var _ring as Array = [];
    private var _texLight2 as Array = [];
    private var _texDark2 as Array = [];
    private var _ring2 as Array = [];
    private var _edge as Array = [];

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
            var fAmpm = Graphics.getVectorFont({:face => face, :size => px(32)});
            var fData = Graphics.getVectorFont({:face => face, :size => px(24)});
            var fUnit = Graphics.getVectorFont({:face => face, :size => px(16)});
            var fDate = Graphics.getVectorFont({:face => face, :size => px(22)});
            if (fTime != null) { _fTime = fTime; }
            if (fAmpm != null) { _fAmpm = fAmpm; }
            if (fData != null) { _fData = fData; }
            if (fUnit != null) { _fUnit = fUnit; }
            if (fDate != null) { _fDate = fDate; }
        }

        buildTexture();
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

        dc.setColor(p[0], p[0]);
        dc.clear();
        dc.setColor(p[12], p[12]);
        dc.fillRectangle(0, px(SPLIT_Y), dc.getWidth(), dc.getHeight() - px(SPLIT_Y));
        fillBlocks(dc, _edge, p[12]);
        fillBlocks(dc, _texLight, p[8]);
        fillBlocks(dc, _texDark, p[9]);
        fillBlocks(dc, _ring, p[10]);
        fillBlocks(dc, _texLight2, p[13]);
        fillBlocks(dc, _texDark2, p[14]);
        fillBlocks(dc, _ring2, p[15]);
        drawLogo(dc, ci, p);
        drawTime(dc, p, timeStr, ampm);
        drawController(dc, p);
    }

    // ---------------------------------------------------------------- helpers

    // Pixel-block texture: scattered lighter and darker blocks, a stepped pixel ring at the edge, and a
    // stair-step line where the two background tones meet. Blocks are skipped where the logo plate sits.
    private function buildTexture() as Void {
        _texLight = [];
        _texDark = [];
        _ring = [];
        _texLight2 = [];
        _texDark2 = [];
        _ring2 = [];
        _edge = [];
        for (var j = 0; j < 29; j++) {
            for (var i = 0; i < 29; i++) {
                var x = -5 + 16 * i;
                var y = -5 + 16 * j;
                var dx = x + 7.5 - 227.0;
                var dy = y + 7.5 - 227.0;
                var d = Math.sqrt(dx * dx + dy * dy);
                if (d > 226.0) { continue; }
                var lower = (y >= SPLIT_Y);
                if (d >= 213.0) {
                    if (lower) {
                        _ring2.add(px(x));
                        _ring2.add(px(y));
                    } else {
                        _ring.add(px(x));
                        _ring.add(px(y));
                    }
                    continue;
                }
                if ((y + 16 == SPLIT_Y && i % 2 == 0) || (y + 32 == SPLIT_Y && i % 4 == 0)) {
                    _edge.add(px(x));
                    _edge.add(px(y));
                    continue;
                }
                if (x + 16 > 155 && x < 299 && y + 16 > 34 && y < 166) { continue; }
                var v = (i * i * 31 + j * j * 17 + i * j * 13 + i * 7 + j * 11) % 53;
                if (v < 3) {
                    if (lower) { _texLight2.add(px(x)); _texLight2.add(px(y)); }
                    else { _texLight.add(px(x)); _texLight.add(px(y)); }
                } else if (v < 6) {
                    if (lower) { _texDark2.add(px(x)); _texDark2.add(px(y)); }
                    else { _texDark.add(px(x)); _texDark.add(px(y)); }
                }
            }
        }
    }

    private function fillBlocks(dc as Dc, list as Array, color as Number) as Void {
        var sz = px(15);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < list.size(); k += 2) {
            dc.fillRectangle(list[k], list[k + 1], sz, sz);
        }
    }

    private function px(v as Numeric) as Number {
        return (v * _s).toNumber();
    }

    // The controller is drawn on its original layout grid, shrunk by CK around its center.
    private function tx(x as Numeric) as Number {
        return px(227 + (x - 227) * CK);
    }

    private function ty(y as Numeric) as Number {
        return px(CY + (y - 342) * CK);
    }

    private function ts(v as Numeric) as Number {
        return px(v * CK);
    }

    private function pt(x as Numeric, y as Numeric) as Array {
        return [px(x), px(y)];
    }

    // ------------------------------------------------------------------- logo

    // Small logo picture (120 x 108), pre-drawn on the colorway's background color.
    private function drawLogo(dc as Dc, ci as Number, p as Array) as Void {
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
        // Framed plate so the logo picture (which has a solid background) sits cleanly on the texture.
        dc.setColor(p[10], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(163), px(42), px(128), px(116), px(8));
        dc.setColor(p[0], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(px(165), px(44), px(124), px(112), px(6));
        dc.drawScaledBitmap(px(167), px(46), px(120), px(108), _logo);
    }

    // ------------------------------------------------------------- digital time

    private function drawTime(dc as Dc, p as Array, timeStr as String, ampm as String) as Void {
        var cx = px(227);
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        // Time with a leading zero (08:42), AM/PM to the right.
        var wT = dc.getTextWidthInPixels(timeStr, _fTime);
        var wA = dc.getTextWidthInPixels(ampm, _fAmpm);
        var gap = px(8);
        var x0 = cx - (wT + gap + wA) / 2;
        dc.setColor(p[1], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, px(218), _fTime, timeStr, J);
        dc.setColor(p[2], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + wT + gap, px(246), _fAmpm, ampm, J);

        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$  $2$ $3$", [info.day_of_week, info.day.format("%d"), info.month]).toUpper();
        dc.setColor(p[11], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, px(284), _fDate, dateStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // --------------------------------------------------------------- controller

    private function roundOutline(dc as Dc, x as Number, y as Number, w as Number, h as Number, r as Number, p as Array) as Void {
        dc.setColor(p[4], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(tx(x) - 2, ty(y) - 2, ts(w) + 4, ts(h) + 4, ts(r) + 2);
    }

    private function roundFill(dc as Dc, x as Number, y as Number, w as Number, h as Number, r as Number, p as Array) as Void {
        dc.setColor(p[3], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(tx(x), ty(y), ts(w), ts(h), ts(r));
    }

    // A wide handheld (Steam Deck style): shoulder bumpers, a long body with grips, a center screen that
    // shows the readouts, d-pad and thumbstick on the left, buttons and thumbstick on the right.
    private function drawController(dc as Dc, p as Array) as Void {
        // Outlines first, then fills, so the parts merge into one shape.
        roundOutline(dc, 106, 304, 56, 10, 5, p);
        roundOutline(dc, 292, 304, 56, 10, 5, p);
        roundOutline(dc, 94, 344, 52, 54, 18, p);
        roundOutline(dc, 308, 344, 52, 54, 18, p);
        roundOutline(dc, 92, 314, 270, 68, 22, p);
        roundFill(dc, 106, 304, 56, 10, 5, p);
        roundFill(dc, 292, 304, 56, 10, 5, p);
        roundFill(dc, 94, 344, 52, 54, 18, p);
        roundFill(dc, 308, 344, 52, 54, 18, p);
        roundFill(dc, 92, 314, 270, 68, 22, p);

        // Center screen.
        dc.setColor(lerpColor(p[3], 0x000000, 0.5), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(tx(170), ty(324), ts(114), ts(50), ts(6));
        dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(tx(170), ty(324), ts(114), ts(50), ts(6));

        // D-pad and left stick.
        dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(tx(120.5), ty(330), ts(7), ts(20), 1);
        dc.fillRoundedRectangle(tx(114), ty(336.5), ts(20), ts(7), 1);
        dc.drawCircle(tx(136), ty(368), ts(10));
        dc.setColor(p[5], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(tx(136), ty(368), ts(5));

        // Face buttons and right stick.
        dc.setColor(p[5], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(tx(330), ty(331), ts(4));
        dc.drawCircle(tx(330), ty(349), ts(4));
        dc.drawCircle(tx(321), ty(340), ts(4));
        dc.drawCircle(tx(339), ty(340), ts(4));
        dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(tx(318), ty(368), ts(10));
        dc.setColor(p[5], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(tx(318), ty(368), ts(5));

        // Readouts on the screen: icons share one column, values share one left edge.
        var bat = System.getSystemStats().battery.toNumber();
        drawBatteryIcon(dc, 189, 337, bat, p);
        readout(dc, 205, 337, bat.format("%d"), "%", p);

        var hr = heartRate();
        drawHeartIcon(dc, 189, 361, p);
        readout(dc, 205, 361, hr == null ? "--" : hr.format("%d"), "", p);
    }

    private function readout(dc as Dc, cx as Number, y as Number, value as String, unit as String, p as Array) as Void {
        var J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var wv = dc.getTextWidthInPixels(value, _fData);
        var x = tx(cx);
        dc.setColor(p[6], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, ty(y), _fData, value, J);
        if (unit.length() > 0) {
            dc.setColor(p[7], Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + wv + 1, ty(y) + 1, _fUnit, unit, J);
        }
    }

    private function drawBatteryIcon(dc as Dc, x as Number, y as Number, bat as Number, p as Array) as Void {
        var l = x - 11;
        var t = y - 6;
        dc.setColor(p[5], Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(tx(l), ty(t), ts(19), ts(12), 2);
        dc.fillRectangle(tx(l + 20.5), ty(t + 3.5), ts(2.5) + 1, ts(5));
        dc.fillRectangle(tx(l + 2.5), ty(t + 2.5), ts(14.0 * bat / 100.0) + 1, ts(7));
    }

    private function drawHeartIcon(dc as Dc, x as Number, y as Number, p as Array) as Void {
        dc.setColor(p[5], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(tx(x - 3.5), ty(y - 3.3), ts(4.1));
        dc.fillCircle(tx(x + 3.5), ty(y - 3.3), ts(4.1));
        dc.fillPolygon([[tx(x - 7.4), ty(y - 2.1)], [tx(x + 7.4), ty(y - 2.1)], [tx(x), ty(y + 7)]]);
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

    // ------------------------------------------------------- low power (AMOLED)

    // Only a dim time on black, to protect the AMOLED and save battery.
    private function drawSleep(dc as Dc, p as Array, timeStr as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(0x8E9096, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(227), px(227), _fTime, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
