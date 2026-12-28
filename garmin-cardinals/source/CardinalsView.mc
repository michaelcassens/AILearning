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
    // Each row: leather, ink, seam, stadium. All from the 64-color palette.
    private const WAYS = [
        [0xFFFFFF, 0x000055, 0xAA0000, 0xC0C0C0], // Classic White
        [0xAAAAAA, 0x000055, 0xAA0000, 0x787878], // Road Gray
        [0x000055, 0xFFFFFF, 0xFF0000, 0x606060], // Navy
        [0xFFFFAA, 0x000055, 0xAA0000, 0xC0C0C0], // Cream Throwback
        [0xAAFFFF, 0x000055, 0xAA0000, 0x9E9E9E], // Powder Blue
        [0x000000, 0xFFFFFF, 0xAA0000, 0x505050]  // Midnight
    ];

    // The Busch Stadium front and sign as line paths, in fractions of the dial radius.
    private const STADIUM = [
        [[-0.460, -0.250], [-0.350, -0.271], [-0.230, -0.287], [-0.120, -0.297], [0.000, -0.300], [0.120, -0.297], [0.230, -0.287], [0.350, -0.271], [0.460, -0.250]],
        [[-0.460, -0.222], [-0.350, -0.243], [-0.230, -0.259], [-0.120, -0.269], [0.000, -0.272], [0.120, -0.269], [0.230, -0.259], [0.350, -0.243], [0.460, -0.222]],
        [[-0.338, 0.080], [-0.338, -0.160], [-0.333, -0.186], [-0.318, -0.208], [-0.296, -0.223], [-0.270, -0.228], [-0.244, -0.223], [-0.222, -0.208], [-0.207, -0.186], [-0.202, -0.160], [-0.202, 0.080]],
        [[-0.338, -0.140], [-0.202, -0.140]],
        [[-0.338, -0.065], [-0.202, -0.065]],
        [[-0.338, 0.010], [-0.202, 0.010]],
        [[-0.270, -0.140], [-0.270, 0.080]],
        [[-0.158, 0.080], [-0.158, -0.160], [-0.153, -0.186], [-0.138, -0.208], [-0.116, -0.223], [-0.090, -0.228], [-0.064, -0.223], [-0.042, -0.208], [-0.027, -0.186], [-0.022, -0.160], [-0.022, 0.080]],
        [[-0.158, -0.140], [-0.022, -0.140]],
        [[-0.158, -0.065], [-0.022, -0.065]],
        [[-0.158, 0.010], [-0.022, 0.010]],
        [[-0.090, -0.140], [-0.090, 0.080]],
        [[0.022, 0.080], [0.022, -0.160], [0.027, -0.186], [0.042, -0.208], [0.064, -0.223], [0.090, -0.228], [0.116, -0.223], [0.138, -0.208], [0.153, -0.186], [0.158, -0.160], [0.158, 0.080]],
        [[0.022, -0.140], [0.158, -0.140]],
        [[0.022, -0.065], [0.158, -0.065]],
        [[0.022, 0.010], [0.158, 0.010]],
        [[0.090, -0.140], [0.090, 0.080]],
        [[0.202, 0.080], [0.202, -0.160], [0.207, -0.186], [0.222, -0.208], [0.244, -0.223], [0.270, -0.228], [0.296, -0.223], [0.318, -0.208], [0.333, -0.186], [0.338, -0.160], [0.338, 0.080]],
        [[0.202, -0.140], [0.338, -0.140]],
        [[0.202, -0.065], [0.338, -0.065]],
        [[0.202, 0.010], [0.338, 0.010]],
        [[0.270, -0.140], [0.270, 0.080]],
        [[-0.437, 0.080], [-0.437, -0.140], [-0.435, -0.152], [-0.428, -0.163], [-0.417, -0.170], [-0.405, -0.172], [-0.393, -0.170], [-0.382, -0.163], [-0.375, -0.152], [-0.373, -0.140], [-0.373, 0.080]],
        [[-0.437, -0.065], [-0.373, -0.065]],
        [[-0.437, 0.010], [-0.373, 0.010]],
        [[0.373, 0.080], [0.373, -0.140], [0.375, -0.152], [0.382, -0.163], [0.393, -0.170], [0.405, -0.172], [0.417, -0.170], [0.428, -0.163], [0.435, -0.152], [0.437, -0.140], [0.437, 0.080]],
        [[0.373, -0.065], [0.437, -0.065]],
        [[0.373, 0.010], [0.437, 0.010]],
        [[-0.600, 0.190], [-0.600, -0.250], [-0.470, -0.250], [-0.470, 0.190]],
        [[-0.612, -0.280], [-0.458, -0.280], [-0.458, -0.250], [-0.612, -0.250], [-0.612, -0.280]],
        [[-0.509, -0.190], [-0.512, -0.177], [-0.522, -0.167], [-0.535, -0.164], [-0.548, -0.167], [-0.558, -0.177], [-0.561, -0.190], [-0.558, -0.203], [-0.548, -0.213], [-0.535, -0.216], [-0.522, -0.213], [-0.512, -0.203], [-0.509, -0.190]],
        [[-0.600, -0.150], [-0.735, -0.085], [-0.735, 0.150], [-0.600, 0.190]],
        [[-0.630, -0.100], [-0.630, 0.140]],
        [[-0.668, -0.082], [-0.668, 0.132]],
        [[-0.704, -0.066], [-0.704, 0.125]],
        [[0.470, 0.190], [0.470, -0.250], [0.600, -0.250], [0.600, 0.190]],
        [[0.458, -0.280], [0.612, -0.280], [0.612, -0.250], [0.458, -0.250], [0.458, -0.280]],
        [[0.561, -0.190], [0.558, -0.177], [0.548, -0.167], [0.535, -0.164], [0.522, -0.167], [0.512, -0.177], [0.509, -0.190], [0.512, -0.203], [0.522, -0.213], [0.535, -0.216], [0.548, -0.213], [0.558, -0.203], [0.561, -0.190]],
        [[0.600, -0.150], [0.735, -0.085], [0.735, 0.150], [0.600, 0.190]],
        [[0.630, -0.100], [0.630, 0.140]],
        [[0.668, -0.082], [0.668, 0.132]],
        [[0.704, -0.066], [0.704, 0.125]],
        [[-0.430, 0.088], [-0.350, 0.088], [-0.328, 0.125], [-0.452, 0.125], [-0.430, 0.088]],
        [[-0.426, 0.190], [-0.426, 0.135], [-0.354, 0.135], [-0.354, 0.190]],
        [[-0.390, 0.135], [-0.390, 0.190]],
        [[-0.295, 0.088], [-0.215, 0.088], [-0.193, 0.125], [-0.317, 0.125], [-0.295, 0.088]],
        [[-0.291, 0.190], [-0.291, 0.135], [-0.219, 0.135], [-0.219, 0.190]],
        [[-0.255, 0.135], [-0.255, 0.190]],
        [[-0.125, 0.088], [-0.045, 0.088], [-0.023, 0.125], [-0.147, 0.125], [-0.125, 0.088]],
        [[-0.121, 0.190], [-0.121, 0.135], [-0.049, 0.135], [-0.049, 0.190]],
        [[-0.085, 0.135], [-0.085, 0.190]],
        [[0.045, 0.088], [0.125, 0.088], [0.147, 0.125], [0.023, 0.125], [0.045, 0.088]],
        [[0.049, 0.190], [0.049, 0.135], [0.121, 0.135], [0.121, 0.190]],
        [[0.085, 0.135], [0.085, 0.190]],
        [[0.215, 0.088], [0.295, 0.088], [0.317, 0.125], [0.193, 0.125], [0.215, 0.088]],
        [[0.219, 0.190], [0.219, 0.135], [0.291, 0.135], [0.291, 0.190]],
        [[0.255, 0.135], [0.255, 0.190]],
        [[0.350, 0.088], [0.430, 0.088], [0.452, 0.125], [0.328, 0.125], [0.350, 0.088]],
        [[0.354, 0.190], [0.354, 0.135], [0.426, 0.135], [0.426, 0.190]],
        [[0.390, 0.135], [0.390, 0.190]],
        [[-0.735, 0.190], [0.735, 0.190]],
        [[-0.405, -0.340], [-0.405, -0.278], [-0.374, -0.278], [-0.363, -0.286], [-0.363, -0.301], [-0.374, -0.309], [-0.405, -0.309]],
        [[-0.374, -0.309], [-0.363, -0.317], [-0.363, -0.332], [-0.374, -0.340], [-0.405, -0.340]],
        [[-0.341, -0.351], [-0.341, -0.300], [-0.328, -0.289], [-0.312, -0.289], [-0.299, -0.300], [-0.299, -0.351]],
        [[-0.235, -0.352], [-0.246, -0.360], [-0.267, -0.360], [-0.277, -0.352], [-0.277, -0.336], [-0.267, -0.329], [-0.246, -0.329], [-0.235, -0.321], [-0.235, -0.305], [-0.246, -0.298], [-0.267, -0.298], [-0.277, -0.305]],
        [[-0.171, -0.357], [-0.184, -0.366], [-0.200, -0.366], [-0.213, -0.357], [-0.213, -0.314], [-0.200, -0.304], [-0.184, -0.304], [-0.171, -0.314]],
        [[-0.149, -0.371], [-0.149, -0.309]],
        [[-0.107, -0.371], [-0.107, -0.309]],
        [[-0.149, -0.340], [-0.107, -0.340]],
        [[0.021, -0.367], [0.010, -0.375], [-0.011, -0.375], [-0.021, -0.367], [-0.021, -0.352], [-0.011, -0.344], [0.010, -0.344], [0.021, -0.336], [0.021, -0.321], [0.010, -0.313], [-0.011, -0.313], [-0.021, -0.321]],
        [[0.043, -0.374], [0.085, -0.374]],
        [[0.064, -0.374], [0.064, -0.312]],
        [[0.107, -0.309], [0.128, -0.371], [0.149, -0.309]],
        [[0.116, -0.332], [0.140, -0.332]],
        [[0.171, -0.366], [0.196, -0.366], [0.213, -0.352], [0.213, -0.318], [0.196, -0.304], [0.171, -0.304], [0.171, -0.366]],
        [[0.256, -0.360], [0.256, -0.298]],
        [[0.299, -0.351], [0.299, -0.300], [0.312, -0.289], [0.328, -0.289], [0.341, -0.300], [0.341, -0.351]],
        [[0.363, -0.278], [0.363, -0.340], [0.384, -0.309], [0.405, -0.340], [0.405, -0.278]]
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
        drawStadium(dc, cx, cy, r, way[3]);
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

    // Pale Busch Stadium outline, drawn first so everything sits on top.
    private function drawStadium(dc as Dc, cx, cy, r, stadium as Number) as Void {
        // Busch Stadium: light towers, upper deck and the arched brick front.
        dc.setColor(stadium, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 120 + 1);
        for (var i = 0; i < STADIUM.size(); i++) {
            var line = STADIUM[i];
            for (var j = 1; j < line.size(); j++) {
                dc.drawLine(cx + r * line[j - 1][0], cy + r * line[j - 1][1],
                    cx + r * line[j][0], cy + r * line[j][1]);
            }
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
        drawBadge(dc, cx, cy - r * 0.60, r, 0.38, ink);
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
