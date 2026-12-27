import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class CardinalsView extends WatchUi.WatchFace {
    // Each row: background, ink, accent. All from the 64-color palette.
    private const WAYS = [
        [0xAA0000, 0xFFFFFF, 0x000055], // Home Red
        [0xAAAAAA, 0x000055, 0xAA0000], // Road Gray
        [0x000055, 0xFFFFFF, 0xFF0000], // Navy
        [0xFFFFAA, 0xAA0000, 0x000055], // Cream Throwback
        [0x55AAFF, 0x000055, 0xAA0000], // Powder Blue
        [0x000000, 0xFFFFFF, 0xAA0000]  // Midnight
    ];

    // Two-tone dial, in the same order as WAYS: lower color, ink on it, trim.
    private const LOWER = [
        [0x000055, 0xFFFFFF, 0xFFFFFF],
        [0xAA0000, 0xFFFFFF, 0xFFFFFF],
        [0xAA0000, 0xFFFFFF, 0xFFFFFF],
        [0xAA0000, 0xFFFFFF, 0x000055],
        [0xAA0000, 0xFFFFFF, 0xFFFFFF],
        [0xAA0000, 0xFFFFFF, 0xFFFFFF]
    ];
    private const SPLIT = 0.18; // of the radius, below center

    private var _lowInk = 0;
    private var _trim = 0;
    private var _asleep as Boolean = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var clock = System.getClockTime();
        var device = System.getDeviceSettings();

        // AMOLED always-on: dim, mostly black, and moved each minute to avoid burn-in.
        if (_asleep && (device has :requiresBurnInProtection) && device.requiresBurnInProtection) {
            drawAlwaysOn(dc, clock);
            return;
        }

        var way = WAYS[readSetting("Colorway", WAYS.size())];
        var bg = way[0];
        var ink = way[1];
        var accent = way[2];
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var r = (cx < cy) ? cx : cy;

        dc.setColor(ink, bg);
        dc.clear();
        var lower = LOWER[readSetting("Colorway", LOWER.size())];
        _lowInk = lower[1];
        _trim = lower[2];
        dc.setColor(lower[0], Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, cy + r * SPLIT, w, dc.getHeight());
        dc.setColor(_trim, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, cy + r * SPLIT, w, r * 0.035);
        drawDial(dc, cx, cy, r, ink, accent);

        if (readSetting("Style", 2) == 0) {
            drawAnalog(dc, cx, cy, r, clock, ink, accent, bg);
        } else {
            drawDigital(dc, cx, cy, r, clock, ink, accent, bg);
        }
    }

    // A missing or out-of-range setting falls back to the first choice.
    private function readSetting(key as String, count as Number) as Number {
        var value = Application.Properties.getValue(key);
        if (value instanceof Number && value >= 0 && value < count) {
            return value;
        }
        return 0;
    }

    private function text(dc as Dc, x, y, font, str as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The team name on two lines.
    private function drawBadge(dc as Dc, cx, y, r, size, color as Number) as Void {
        var font = Graphics.FONT_XTINY;
        var half = dc.getFontHeight(font) * 0.4;
        text(dc, cx, y - half, font, "ST. LOUIS", color);
        text(dc, cx, y + half, font, "CARDINALS", color);
    }

    // Point at a clock angle (degrees from 12) and a distance from the center.
    private function point(cx, cy, degrees, distance) {
        var a = Math.toRadians(degrees);
        return [cx + distance * Math.sin(a), cy - distance * Math.cos(a)];
    }

    private function drawDial(dc as Dc, cx, cy, r, ink, accent) as Void {
        dc.setColor(_trim, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 25);
        dc.drawCircle(cx, cy, r - r / 30);

        for (var i = 0; i < 60; i++) {
            var major = (i % 5 == 0);
            var from = point(cx, cy, i * 6, r * 0.90);
            var to = point(cx, cy, i * 6, r * (major ? 0.82 : 0.87));
            var below = from[1] > cy + r * SPLIT;
            dc.setColor(below ? _lowInk : (major ? accent : ink), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(major ? r / 40 + 1 : 1);
            dc.drawLine(from[0], from[1], to[0], to[1]);
        }
    }

    private function dateLine() as String {
        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        return today.day_of_week.toUpper() + " " + today.day;
    }

    private function batteryLine() as String {
        return System.getSystemStats().battery.toNumber().toString() + "%";
    }

    // Outdoor temperature from the watch's weather data, synced from the phone.
    private function temperatureLine() as String {
        var celsius = null;
        if (Toybox has :Weather) {
            var now = Weather.getCurrentConditions();
            if (now != null) {
                celsius = now.temperature;
            }
        }
        var fahrenheit = System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
        var unit = fahrenheit ? "°F" : "°C";
        if (celsius == null) {
            return "--" + unit;
        }
        var value = Math.round(fahrenheit ? celsius * 1.8 + 32 : celsius * 1.0).toNumber();
        return value.toString() + unit;
    }

    // A baseball with the date, temperature and battery between the seams.
    private function drawBall(dc as Dc, cx, cy, r) as Void {
        var y = cy + r * 0.45;
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, y, r * 0.35);
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 80 + 1);
        dc.drawCircle(cx, y, r * 0.35);

        drawSeam(dc, cx - r * 0.56, y, r, 90);
        drawSeam(dc, cx + r * 0.56, y, r, 270);

        var font = Graphics.FONT_XTINY;
        text(dc, cx, y - r * 0.16, font, dateLine(), 0x000055);
        text(dc, cx, y, font, temperatureLine(), 0x000055);
        text(dc, cx, y + r * 0.16, font, batteryLine(), 0x000055);
    }

    // Red seam with stitches: part of a circle, centred outside the ball, facing inward.
    private function drawSeam(dc as Dc, x, y, r, facing) as Void {
        dc.setColor(0xAA0000, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 90 + 1);
        var last = point(x, y, facing - 32, r * 0.34);
        for (var i = -4; i <= 4; i++) {
            var angle = facing + i * 8;
            var at = point(x, y, angle, r * 0.34);
            dc.drawLine(last[0], last[1], at[0], at[1]);
            var inner = point(x, y, angle + 3, r * 0.31);
            var outer = point(x, y, angle + 3, r * 0.37);
            if (i < 4) {
                dc.drawLine(inner[0], inner[1], outer[0], outer[1]);
            }
            last = at;
        }
    }

    private function drawAnalog(dc as Dc, cx, cy, r, clock, ink, accent, bg) as Void {
        var numbers = ["12", "3", "", "9"]; // the ball sits at 6
        for (var i = 0; i < 4; i++) {
            var at = point(cx, cy, i * 90, r * 0.68);
            text(dc, at[0], at[1], Graphics.FONT_MEDIUM, numbers[i], (i == 2) ? _lowInk : ink);
        }
        drawBadge(dc, cx, cy - r * 0.34, r, 0.34, ink);
        drawBall(dc, cx, cy, r);

        drawHand(dc, cx, cy, (clock.hour % 12) * 30 + clock.min / 2.0, r * 0.49, r * 0.090, bg);
        drawHand(dc, cx, cy, clock.min * 6, r * 0.75, r * 0.065, bg);
        drawHand(dc, cx, cy, (clock.hour % 12) * 30 + clock.min / 2.0, r * 0.48, r * 0.070, ink);
        drawHand(dc, cx, cy, clock.min * 6, r * 0.74, r * 0.045, ink);

        // Seconds only while the watch is awake, when it redraws every second.
        if (!_asleep) {
            var tip = point(cx, cy, clock.sec * 6, r * 0.80);
            dc.setColor(_trim, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(r / 60 + 1);
            dc.drawLine(cx, cy, tip[0], tip[1]);
        }
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r * 0.055);
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r * 0.020);
    }

    private function drawHand(dc as Dc, cx, cy, degrees, length, half, color) as Void {
        var side = point(0, 0, degrees + 90, half);
        var tail = point(cx, cy, degrees + 180, length * 0.15);
        var tip = point(cx, cy, degrees, length);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [tail[0] + side[0], tail[1] + side[1]],
            [tip[0] + side[0] * 0.5, tip[1] + side[1] * 0.5],
            [tip[0] - side[0] * 0.5, tip[1] - side[1] * 0.5],
            [tail[0] - side[0], tail[1] - side[1]]
        ]);
    }

    private function timeString(clock) as String {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = (hour % 12 == 0) ? 12 : hour % 12;
        }
        return hour.toString() + ":" + clock.min.format("%02d");
    }

    private function drawDigital(dc as Dc, cx, cy, r, clock, ink, accent, bg) as Void {
        drawBadge(dc, cx, cy - r * 0.57, r, 0.44, ink);
        text(dc, cx, cy - r * 0.10, Graphics.FONT_NUMBER_HOT, timeString(clock), ink);
        drawBall(dc, cx, cy, r);
    }

    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 6;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, dc.getWidth() / 2 + shift, dc.getHeight() / 2 + shift,
            Graphics.FONT_NUMBER_MEDIUM, timeString(clock), 0xAAAAAA);
    }
}
