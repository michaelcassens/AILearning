import Toybox.Activity;
import Toybox.ActivityMonitor;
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
    // Each row: leather, ink, seam, arch, river. All from the 64-color palette.
    private const WAYS = [
        [0xFFFFFF, 0x000055, 0xAA0000, 0xAAAAAA, 0xAAAAFF], // Classic White
        [0xAAAAAA, 0x000055, 0xAA0000, 0xFFFFFF, 0xFFFFFF], // Road Gray
        [0x000055, 0xFFFFFF, 0xFF0000, 0x0055AA, 0x0055AA], // Navy
        [0xFFFFAA, 0x000055, 0xAA0000, 0xAAAAAA, 0xAAAAFF], // Cream Throwback
        [0xAAFFFF, 0x000055, 0xAA0000, 0xAAAAAA, 0x55FFFF], // Powder Blue
        [0x000000, 0xFFFFFF, 0xAA0000, 0x555555, 0x000055]  // Midnight
    ];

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
        drawCity(dc, cx, cy, r, way[3], way[4]);
        if (readSetting("Style", 2) == 1) {
            drawBoat(dc, cx, cy, r, way[3], bg);
        }
        drawSeam(dc, cx - r * 1.55, cy, r, 90, accent);
        drawSeam(dc, cx + r * 1.55, cy, r, 270, accent);
        var analog = readSetting("Style", 2) == 0;
        drawDial(dc, cx, cy, r, ink, accent, analog);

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

    private function drawDial(dc as Dc, cx, cy, r, ink, accent, ticks) as Void {
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 25);
        dc.drawCircle(cx, cy, r - r / 30);

        for (var i = 0; ticks && i < 60; i++) {
            var major = (i % 5 == 0);
            var from = point(cx, cy, i * 6, r * 0.90);
            var to = point(cx, cy, i * 6, r * (major ? 0.82 : 0.87));
            dc.setColor(major ? accent : ink, Graphics.COLOR_TRANSPARENT);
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

    // Pale Gateway Arch and river, drawn first so everything sits on top.
    private function drawCity(dc as Dc, cx, cy, r, arch as Number, river as Number) as Void {
        dc.setColor(river, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 90 + 1);
        for (var row = 0; row < 2; row++) {
            for (var i = 0; i < 24; i++) {
                var x = -0.66 + 0.055 * i;
                var from = 0.205 + 0.030 * row + ((i % 2 == 0) ? 0.0 : 0.018);
                var to = 0.205 + 0.030 * row + ((i % 2 == 0) ? 0.018 : 0.0);
                dc.drawLine(cx + r * x, cy + r * from, cx + r * (x + 0.055), cy + r * to);
            }
        }

        // The Arch: a flattened catenary, 0.74 of the radius tall.
        dc.setColor(arch, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 36 + 1);
        var edge = Math.pow(Math.E, 2.4);
        var top = (edge + 1 / edge) / 2;
        var lastX = cx - r * 0.60;
        var lastY = cy + r * 0.19;
        for (var i = 1; i <= 30; i++) {
            var u = i / 15.0 - 1;
            var e = Math.pow(Math.E, 2.4 * u);
            var height = (top - (e + 1 / e) / 2) / (top - 1);
            var x = cx + r * 0.60 * u;
            var y = cy + r * (0.19 - 0.74 * height);
            dc.drawLine(lastX, lastY, x, y);
            lastX = x;
            lastY = y;
        }
    }

    // Paddlewheel riverboat, bow to the right. Fractions of the dial radius.
    private const BOAT = [
        [[-0.22, 0.150], [0.27, 0.150], [0.19, 0.215], [-0.19, 0.215]], // hull
        [[-0.17, 0.108], [0.16, 0.108], [0.16, 0.142], [-0.17, 0.142]], // main deck
        [[-0.12, 0.072], [0.07, 0.072], [0.07, 0.100], [-0.12, 0.100]], // upper deck
        [[-0.04, 0.045], [0.02, 0.045], [0.02, 0.072], [-0.04, 0.072]], // pilot house
        [[0.090, 0.020], [0.115, 0.020], [0.115, 0.108], [0.090, 0.108]], // stacks
        [[0.135, 0.020], [0.160, 0.020], [0.160, 0.108], [0.135, 0.108]]
    ];

    private function drawBoat(dc as Dc, cx, cy, r, color as Number, bg as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < BOAT.size(); i++) {
            var shape = BOAT[i];
            var points = new [shape.size()];
            for (var j = 0; j < shape.size(); j++) {
                points[j] = [cx + r * shape[j][0], cy + r * shape[j][1]];
            }
            dc.fillPolygon(points);
        }

        // Paddle wheel at the stern.
        var x = cx - r * 0.245;
        var y = cy + r * 0.170;
        dc.setPenWidth(r / 90 + 1);
        dc.drawCircle(x, y, r * 0.052);
        for (var i = 0; i < 4; i++) {
            var from = point(x, y, i * 45, r * 0.052);
            var to = point(x, y, i * 45 + 180, r * 0.052);
            dc.drawLine(from[0], from[1], to[0], to[1]);
        }

        // Windows along the main deck.
        dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 7; i++) {
            dc.fillRectangle(cx + r * (-0.145 + 0.043 * i), cy + r * 0.117, r * 0.018, r * 0.017);
        }
    }

    // The whole dial is a baseball: a stitched seam curving down each side.
    private function drawSeam(dc as Dc, x, y, r, facing, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 90 + 1);
        var last = point(x, y, facing - 40, r * 0.80);
        for (var i = -5; i < 5; i++) {
            var at = point(x, y, facing + (i + 1) * 8, r * 0.80);
            dc.drawLine(last[0], last[1], at[0], at[1]);
            var inner = point(x, y, facing + i * 8 + 4, r * 0.755);
            var outer = point(x, y, facing + i * 8 + 4, r * 0.845);
            dc.drawLine(inner[0], inner[1], outer[0], outer[1]);
            last = at;
        }
    }

    // Date, then temperature and battery, then heart rate and steps.
    private function drawStats(dc as Dc, cx, y, gap, color as Number) as Void {
        var font = Graphics.FONT_XTINY;
        var side = gap * 1.6; // how far each column sits from the middle
        text(dc, cx, y, font, dateLine(), color);
        text(dc, cx - side, y + gap, font, temperatureLine(), color);
        text(dc, cx + side, y + gap, font, batteryLine(), color);

        var row = y + gap * 2;
        drawIconValue(dc, cx - side, row, gap, heartText(), true, color);
        drawIconValue(dc, cx + side, row, gap, stepsText(), false, color);
    }

    // A small heart or pair of footprints followed by the number, centred on x.
    private function drawIconValue(dc as Dc, x, y, gap, value as String, heart as Boolean, color as Number) as Void {
        var font = Graphics.FONT_XTINY;
        var size = gap * 0.55;
        var width = dc.getTextWidthInPixels(value, font);
        var left = x - (size * 1.4 + width) / 2;
        var mid = left + size / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (heart) {
            dc.fillCircle(mid - size * 0.23, y - size * 0.14, size * 0.27);
            dc.fillCircle(mid + size * 0.23, y - size * 0.14, size * 0.27);
            dc.fillPolygon([
                [mid - size * 0.49, y - size * 0.06],
                [mid + size * 0.49, y - size * 0.06],
                [mid, y + size * 0.48]
            ]);
        } else {
            dc.fillEllipse(mid - size * 0.24, y + size * 0.08, size * 0.17, size * 0.30);
            dc.fillCircle(mid - size * 0.24, y + size * 0.50, size * 0.12);
            dc.fillEllipse(mid + size * 0.24, y - size * 0.24, size * 0.17, size * 0.30);
            dc.fillCircle(mid + size * 0.24, y + size * 0.18, size * 0.12);
        }
        text(dc, left + size * 1.4 + width / 2, y, font, value, color);
    }

    // Live heart rate, else the latest stored sample, else "--".
    private function heartText() as String {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate.toString();
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate.toString();
        }
        return "--";
    }

    private function stepsText() as String {
        var steps = ActivityMonitor.getInfo().steps;
        return (steps == null) ? "--" : steps.toString();
    }

    private function drawAnalog(dc as Dc, cx, cy, r, clock, ink, accent, bg) as Void {
        var numbers = ["12", "3", "6", "9"];
        for (var i = 0; i < 4; i++) {
            var at = point(cx, cy, i * 90, r * 0.64);
            text(dc, at[0], at[1], Graphics.FONT_MEDIUM, numbers[i], ink);
        }
        drawBadge(dc, cx, cy - r * 0.34, r, 0.34, ink);
        drawStats(dc, cx, cy + r * 0.18, r * 0.15, ink);

        drawHand(dc, cx, cy, (clock.hour % 12) * 30 + clock.min / 2.0, r * 0.48, r * 0.070, ink);
        drawHand(dc, cx, cy, clock.min * 6, r * 0.74, r * 0.045, ink);

        // Seconds only while the watch is awake, when it redraws every second.
        if (!_asleep) {
            var tip = point(cx, cy, clock.sec * 6, r * 0.80);
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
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
        drawStats(dc, cx, cy + r * 0.34, r * 0.16, ink);
    }

    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 6;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, dc.getWidth() / 2 + shift, dc.getHeight() / 2 + shift,
            Graphics.FONT_NUMBER_MEDIUM, timeString(clock), 0xAAAAAA);
    }
}
