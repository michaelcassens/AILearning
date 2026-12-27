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

    // Bat outline as fractions of the dial radius: x from center, y from the bat's middle.
    private const BAT = [
        [-0.720, -0.030], [-0.560, -0.030], [-0.508, -0.032], [-0.457, -0.038],
        [-0.405, -0.046], [-0.353, -0.057], [-0.302, -0.069], [-0.250, -0.082],
        [-0.198, -0.096], [-0.147, -0.108], [-0.095, -0.119], [-0.043, -0.127],
        [0.008, -0.133], [0.060, -0.135], [0.640, -0.140], [0.671, -0.135],
        [0.700, -0.121], [0.725, -0.099], [0.744, -0.070], [0.756, -0.036],
        [0.760, 0.000], [0.756, 0.036], [0.744, 0.070], [0.725, 0.099],
        [0.700, 0.121], [0.671, 0.135], [0.640, 0.140], [0.060, 0.135],
        [0.008, 0.133], [-0.043, 0.127], [-0.095, 0.119], [-0.147, 0.108],
        [-0.198, 0.096], [-0.250, 0.082], [-0.302, 0.069], [-0.353, 0.057],
        [-0.405, 0.046], [-0.457, 0.038], [-0.508, 0.032], [-0.560, 0.030],
        [-0.720, 0.030]
    ];
    private const WOOD = 0xFFAA55;
    private const WOOD_INK = 0x000055;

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
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 25);
        dc.drawCircle(cx, cy, r - r / 30);

        for (var i = 0; i < 60; i++) {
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

    private function drawBat(dc as Dc, cx, cy, r) as Void {
        var y = cy + r * 0.32;
        var outline = new [BAT.size()];
        for (var i = 0; i < BAT.size(); i++) {
            outline[i] = [cx + r * BAT[i][0], y + r * BAT[i][1]];
        }
        dc.setColor(WOOD, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(outline);
        dc.fillEllipse(cx - r * 0.73, y, r * 0.035, r * 0.075); // knob

        // Grip tape on the handle and a shine along the barrel.
        dc.setColor(0xAA5500, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 90 + 1);
        for (var i = 0; i < 4; i++) {
            var x = cx + r * (-0.68 + 0.04 * i);
            dc.drawLine(x, y + r * 0.030, x + r * 0.025, y - r * 0.030);
        }
        dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx - r * 0.02, y - r * 0.095, cx + r * 0.66, y - r * 0.095);

        // Date, temperature and battery on the barrel. If a watch's font is too
        // wide for all three, the date moves under the bat.
        var font = Graphics.FONT_XTINY;
        var stats = temperatureLine() + "   " + batteryLine();
        var all = dateLine() + "   " + stats;
        var middle = cx + r * 0.18;
        if (dc.getTextWidthInPixels(all, font) <= r * 1.08) {
            text(dc, middle, y, font, all, WOOD_INK);
        } else {
            text(dc, middle, y, font, stats, WOOD_INK);
            var ink = WAYS[readSetting("Colorway", WAYS.size())][1];
            text(dc, cx, y + r * 0.24, font, dateLine(), ink);
        }
    }

    private function drawAnalog(dc as Dc, cx, cy, r, clock, ink, accent, bg) as Void {
        var numbers = ["12", "3", "6", "9"];
        for (var i = 0; i < 4; i++) {
            var at = point(cx, cy, i * 90, r * 0.68);
            text(dc, at[0], at[1], Graphics.FONT_MEDIUM, numbers[i], ink);
        }
        drawBadge(dc, cx, cy - r * 0.34, r, 0.34, ink);
        drawBat(dc, cx, cy, r);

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
        drawBat(dc, cx, cy, r);
    }

    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 6;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, dc.getWidth() / 2 + shift, dc.getHeight() / 2 + shift,
            Graphics.FONT_NUMBER_MEDIUM, timeString(clock), 0xAAAAAA);
    }
}
