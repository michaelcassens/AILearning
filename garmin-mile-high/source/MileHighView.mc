import Toybox.Activity;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class MileHighView extends WatchUi.WatchFace {
    // Each row: background, ink, accent, mountain outline. Values stick to the 64-color
    // palette so memory-in-pixel screens show them without dithering.
    private const WAYS = [
        [0x000055, 0xFFFFFF, 0xFF5500, 0x0055AA], // Home Navy
        [0xFF5500, 0x000055, 0xFFFFFF, 0xAA0000], // Orange Crush
        [0xFFFFFF, 0x000055, 0xFF5500, 0xAAAAFF], // Road White
        [0x0055AA, 0xFFFFFF, 0xFF5500, 0x55AAFF], // Royal Throwback
        [0x000000, 0xFFFFFF, 0xFF5500, 0x555555], // Midnight
        [0xAAFFFF, 0x000055, 0xAA5500, 0x55AAAA]  // Snowcap
    ];

    // Mountain ridge and snow caps as fractions of the dial radius from center.
    private const RIDGE = [
        [-0.80, 0.08], [-0.56, -0.20], [-0.47, -0.12], [-0.28, -0.36],
        [-0.08, -0.14], [0.05, -0.25], [0.12, -0.20], [0.34, -0.38],
        [0.52, -0.16], [0.60, -0.22], [0.80, 0.08]
    ];
    private const SNOW = [
        [[-0.36, -0.27], [-0.31, -0.29], [-0.27, -0.25], [-0.23, -0.30], [-0.21, -0.28]],
        [[0.25, -0.29], [0.30, -0.31], [0.34, -0.27], [0.38, -0.32], [0.41, -0.29]]
    ];

    // Two-tone dial, in the same order as WAYS: lower color, ink on it, trim.
    private const LOWER = [
        [0xFF5500, 0x000055, 0xFFFFFF],
        [0x000055, 0xFFFFFF, 0xFFFFFF],
        [0x000055, 0xFFFFFF, 0xFF5500],
        [0xFF5500, 0x000055, 0xFFFFFF],
        [0xFF5500, 0x000000, 0xFFFFFF],
        [0x000055, 0xFFFFFF, 0xFF5500]
    ];
    private const SPLIT = 0.11; // of the radius, below center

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
        drawMountains(dc, cx, cy, r, way[3]);
        drawDial(dc, cx, cy, r, ink, accent);

        if (readSetting("Style", 2) == 0) {
            drawAnalog(dc, cx, cy, r, clock, ink, accent, bg);
        } else {
            drawDigital(dc, cx, cy, r, clock, ink, accent);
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

    // One line if it fits inside the dial, otherwise two. Font sizes differ by watch.
    private function drawTeamName(dc as Dc, cx, y, r, color as Number) as Void {
        var font = Graphics.FONT_XTINY;
        if (dc.getTextWidthInPixels("DENVER BRONCOS", font) <= r * 1.2) {
            text(dc, cx, y, font, "DENVER BRONCOS", color);
            return;
        }
        var half = dc.getFontHeight(font) * 0.4;
        text(dc, cx, y - half, font, "DENVER", color);
        text(dc, cx, y + half, font, "BRONCOS", color);
    }

    // Point at a clock angle (degrees from 12) and a distance from the center.
    private function point(cx, cy, degrees, distance) {
        var a = Math.toRadians(degrees);
        return [cx + distance * Math.sin(a), cy - distance * Math.cos(a)];
    }

    // Drawn first, so the time and text sit on top.
    private function drawMountains(dc as Dc, cx, cy, r, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 70 + 1);
        drawPath(dc, cx, cy, r, RIDGE);
        for (var i = 0; i < SNOW.size(); i++) {
            drawPath(dc, cx, cy, r, SNOW[i]);
        }
    }

    private function drawPath(dc as Dc, cx, cy, r, points) as Void {
        for (var i = 1; i < points.size(); i++) {
            var from = points[i - 1];
            var to = points[i];
            dc.drawLine(cx + r * from[0], cy + r * from[1], cx + r * to[0], cy + r * to[1]);
        }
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

    // Watch altitude in meters, or null if the watch has no reading yet.
    private function altitudeMeters() {
        var info = Activity.getActivityInfo();
        if (info != null && info.altitude != null) {
            return info.altitude;
        }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getElevationHistory)) {
            var sample = SensorHistory.getElevationHistory({ :period => 1 }).next();
            if (sample != null) {
                return sample.data;
            }
        }
        return null;
    }

    // Feet or meters, following the watch's elevation units, with a thousands comma.
    private function elevationText(meters) as String {
        var feet = System.getDeviceSettings().elevationUnits == System.UNIT_STATUTE;
        var unit = feet ? " FT" : " M";
        if (meters == null) {
            return "--" + unit;
        }
        var value = Math.round(feet ? meters * 3.28084 : meters * 1.0).toNumber();
        var sign = "";
        if (value < 0) {
            sign = "-";
            value = -value;
        }
        var digits = value.toString();
        if (value >= 1000) {
            digits = (value / 1000).toString() + "," + (value % 1000).format("%03d");
        }
        return sign + digits + unit;
    }

    private function hereLine() as String {
        return "ELEVATION " + elevationText(altitudeMeters());
    }

    // The Mile High City: 5,280 ft.
    private function denverLine() as String {
        return elevationText(1609.344);
    }

    private function batteryLine() as String {
        return "BATT " + System.getSystemStats().battery.toNumber().toString() + "%";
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

    private function drawAnalog(dc as Dc, cx, cy, r, clock, ink, accent, bg) as Void {
        var numbers = ["12", "3", "6", "9"];
        for (var i = 0; i < 4; i++) {
            var at = point(cx, cy, i * 90, r * 0.68);
            text(dc, at[0], at[1], Graphics.FONT_MEDIUM, numbers[i], (i == 2) ? _lowInk : ink);
        }
        drawTeamName(dc, cx, cy - r * 0.36, r, ink);
        text(dc, cx, cy - r * 0.18, Graphics.FONT_XTINY, denverLine(), ink);
        text(dc, cx, cy + r * 0.18, Graphics.FONT_XTINY, dateLine(), _lowInk);
        text(dc, cx, cy + r * 0.32, Graphics.FONT_XTINY, hereLine(), _lowInk);
        text(dc, cx, cy + r * 0.47, Graphics.FONT_XTINY, temperatureLine() + "  " + batteryLine(), _lowInk);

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

    private function drawDigital(dc as Dc, cx, cy, r, clock, ink, accent) as Void {
        drawTeamName(dc, cx, cy - r * 0.60, r, ink);
        text(dc, cx, cy - r * 0.41, Graphics.FONT_XTINY, denverLine(), ink);
        text(dc, cx, cy - r * 0.13, Graphics.FONT_NUMBER_HOT, timeString(clock), ink);
        text(dc, cx, cy + r * 0.24, Graphics.FONT_XTINY, dateLine(), _lowInk);
        text(dc, cx, cy + r * 0.39, Graphics.FONT_XTINY, hereLine(), _lowInk);
        text(dc, cx, cy + r * 0.53, Graphics.FONT_XTINY, temperatureLine(), _lowInk);
        text(dc, cx, cy + r * 0.67, Graphics.FONT_XTINY, batteryLine(), _lowInk);
    }

    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 6;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, dc.getWidth() / 2 + shift, dc.getHeight() / 2 + shift,
            Graphics.FONT_NUMBER_MEDIUM, timeString(clock), 0xAAAAAA);
    }
}
