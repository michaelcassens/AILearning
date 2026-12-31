import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

class GrizView extends WatchUi.WatchFace {
    // Each row: dial, subdial, ink, accent, bezel, bezel ink.
    private const WAYS = [
        [0x70002E, 0x480020, 0xFFFFFF, 0xC0C4C8, 0x101010, 0xC0C4C8], // Maroon and Silver
        [0xC0C4C8, 0xE6E8EA, 0x141414, 0x70002E, 0x70002E, 0xFFFFFF], // Silver Dial
        [0xFFFFFF, 0xEDEEF0, 0x70002E, 0x70002E, 0x70002E, 0xFFFFFF], // White and Maroon
        [0x000000, 0x161616, 0xFFFFFF, 0xC02860, 0x222222, 0xC0C4C8], // Blackout
        [0x480020, 0x2E0014, 0xF4E3CF, 0xD08A50, 0x101010, 0xD08A50]  // Copper Throwback
    ];

    // Tachymeter scale: label and its angle in degrees from 12.
    private const SCALE = [
        ["60", 0], ["400", 54], ["300", 72], ["200", 108], ["150", 144],
        ["120", 180], ["100", 216], ["80", 270], ["70", 309]
    ];

    private var _asleep as Boolean = false;
    // The shiny dial never changes, so it is drawn once per colorway and reused.
    private var _backdrop as BufferedBitmap?;
    private var _backdropWay as Number = -1;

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
        if (_asleep && (device has :requiresBurnInProtection) && device.requiresBurnInProtection) {
            drawAlwaysOn(dc, clock);
            return;
        }

        var way = WAYS[Colorway.current()];
        var ink = way[2];
        var accent = way[3];
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = (cx < cy) ? cx : cy;

        if (_backdrop == null || _backdropWay != Colorway.current()) {
            var bitmap = Graphics.createBufferedBitmap({ :width => dc.getWidth(), :height => dc.getHeight() }).get() as BufferedBitmap;
            drawBackdrop(bitmap.getDc(), cx, cy, r, way);
            _backdrop = bitmap;
            _backdropWay = Colorway.current();
        }
        dc.drawBitmap(0, 0, _backdrop);

        text(dc, cx, cy - r * 0.55, Graphics.FONT_XTINY, "MONTANA", ink);
        text(dc, cx, cy - r * 0.41, Graphics.FONT_SMALL, "GRIZ", accent);
        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        text(dc, cx, cy - r * 0.26, Graphics.FONT_XTINY,
            today.day_of_week.toUpper() + " " + today.day + "   " + temperatureLine(), ink);

        // Left: battery. Right: heart rate. Bottom: steps against the daily goal.
        var battery = System.getSystemStats().battery;
        drawSubdial(dc, cx - r * 0.46, cy + r * 0.02, r, way, battery / 100.0,
            battery.toNumber().toString() + "%", 0);

        var heart = heartText();
        var beats = heart.toNumber();
        var share = (beats == null) ? 0.0 : (beats - 40) / 160.0;
        drawSubdial(dc, cx + r * 0.46, cy + r * 0.02, r, way, share, heart, 1);

        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;
        var progress = 0.0;
        if (steps != null && goal != null && goal > 0) {
            progress = steps.toFloat() / goal;
        }
        drawSubdial(dc, cx, cy + r * 0.48, r, way, progress,
            (steps == null) ? "--" : steps.toString(), 2);

        drawHands(dc, cx, cy, r, clock, way);
    }

    private function text(dc as Dc, x, y, font, str as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function point(cx, cy, degrees, distance) {
        var a = Math.toRadians(degrees);
        return [cx + distance * Math.sin(a), cy - distance * Math.cos(a)];
    }

    // Mixes a color toward white (amount above 0) or black (amount below 0).
    private function shade(color as Number, amount) as Number {
        var target = amount > 0 ? 255 : 0;
        var t = amount.abs();
        if (t > 1) {
            t = 1;
        }
        var red = (color >> 16) & 0xFF;
        var green = (color >> 8) & 0xFF;
        var blue = color & 0xFF;
        red = (red + (target - red) * t).toNumber();
        green = (green + (target - green) * t).toNumber();
        blue = (blue + (target - blue) * t).toNumber();
        return (red << 16) | (green << 8) | blue;
    }

    // Brushed sunray metal: thin wedges, brightest toward the light and opposite it.
    private function sunray(dc as Dc, x, y, radius, color as Number, high, low, step as Number) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(false);
        }
        for (var a = 0; a < 360; a += step) {
            var c = Math.cos(Math.toRadians(2 * (a - 40)));
            var light = c > 0 ? high * c * c * c : -low * c * c;
            light += ((a / step) % 2 == 0) ? 0.025 : -0.025;
            dc.setColor(shade(color, light), Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x, y], point(x, y, a, radius), point(x, y, a + step + 0.6, radius)]);
        }
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
    }

    private function drawBackdrop(dc as Dc, cx, cy, r, way) as Void {
        var light = isLight(way[0]);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        sunray(dc, cx, cy, r + 1, way[4], 0.22, 0.35, 3);
        sunray(dc, cx, cy, r * 0.85, way[0], light ? 0.75 : 0.30, light ? 0.16 : 0.45, 2);
        drawBezel(dc, cx, cy, r, way[5], way[3]);
        drawMarkers(dc, cx, cy, r, way[2], way[3]);

        var spots = [[cx - r * 0.46, cy + r * 0.02], [cx + r * 0.46, cy + r * 0.02], [cx, cy + r * 0.48]];
        for (var i = 0; i < spots.size(); i++) {
            drawSubdialFace(dc, spots[i][0], spots[i][1], r, way);
        }

        // A soft reflection across the top of the crystal.
        if (dc has :setFill) {
            var glare = [];
            for (var a = -62; a <= 62; a += 8) {
                glare.add(point(cx, cy, a, r * 0.97));
            }
            for (var a = 62; a >= -62; a -= 8) {
                glare.add(point(cx, cy + r * 0.20, a, r * 0.97));
            }
            dc.setFill(Graphics.createColor(22, 255, 255, 255));
            dc.fillPolygon(glare);
        }
    }

    private function isLight(color as Number) as Boolean {
        return ((color >> 8) & 0xFF) > 0x80;
    }

    private function drawBezel(dc as Dc, cx, cy, r, color as Number, accent as Number) as Void {
        for (var i = 0; i < SCALE.size(); i++) {
            var at = point(cx, cy, SCALE[i][1], r * 0.92);
            text(dc, at[0], at[1], Graphics.FONT_XTINY, SCALE[i][0], color);
        }
        polishedRing(dc, cx, cy, r * 0.85, r / 45 + 1, accent);
    }

    private function polishedRing(dc as Dc, x, y, radius, width as Number, color as Number) as Void {
        dc.setPenWidth(width);
        dc.setColor(shade(color, -0.35), Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, radius);
        // drawArc counts degrees counterclockwise from 3 o'clock.
        dc.setColor(shade(color, 0.55), Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x, y, radius, Graphics.ARC_COUNTER_CLOCKWISE, 20, 90);
        dc.drawArc(x, y, radius, Graphics.ARC_COUNTER_CLOCKWISE, 200, 270);
    }

    private function drawMarkers(dc as Dc, cx, cy, r, ink as Number, accent as Number) as Void {
        for (var i = 0; i < 60; i++) {
            var major = (i % 5 == 0);
            var from = point(cx, cy, i * 6, r * 0.83);
            var to = point(cx, cy, i * 6, r * (major ? 0.72 : 0.79));
            if (!major) {
                dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(1);
                dc.drawLine(from[0], from[1], to[0], to[1]);
                continue;
            }
            // Raised marker: shadow, metal, then a bright ridge.
            dc.setColor(0x101010, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(r / 26);
            dc.drawLine(from[0] + 3, from[1] + 3, to[0] + 3, to[1] + 3);
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(from[0], from[1], to[0], to[1]);
            dc.setColor(shade(accent, 0.65), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(r / 90);
            dc.drawLine(from[0], from[1], to[0], to[1]);
        }
    }

    // The fixed part of a subdial, drawn into the backdrop.
    private function drawSubdialFace(dc as Dc, x, y, r, way) as Void {
        var size = r * 0.24;
        var light = isLight(way[1]);
        sunray(dc, x, y, size, way[1], light ? 0.70 : 0.22, light ? 0.12 : 0.35, 6);
        polishedRing(dc, x, y, size, r / 55 + 1, way[3]);
        dc.setColor(way[2], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var i = 0; i <= 10; i++) {
            var degrees = -135 + i * 27;
            var from = point(x, y, degrees, size * 0.92);
            var to = point(x, y, degrees, size * 0.80);
            dc.drawLine(from[0], from[1], to[0], to[1]);
        }
    }

    // A chronograph subdial. The pointer rides the rim so it never covers the number.
    private function drawSubdial(dc as Dc, x, y, r, way, share, value as String, icon as Number) as Void {
        var size = r * 0.24;
        var ink = way[2];
        var accent = way[3];

        if (share < 0) {
            share = 0.0;
        } else if (share > 1) {
            share = 1.0;
        }
        var angle = -135 + share * 270;
        var tip = point(x, y, angle, size * 0.95);
        var base = point(x, y, angle, size * 0.62);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(r / 40 + 1);
        dc.drawLine(base[0], base[1], tip[0], tip[1]);

        drawIcon(dc, x, y - size * 0.38, size * 0.34, icon, ink);
        text(dc, x, y + size * 0.20, Graphics.FONT_XTINY, value, ink);
    }

    // 0 is a battery, 1 a heart, 2 footprints.
    private function drawIcon(dc as Dc, x, y, size, icon as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (icon == 0) {
            dc.setPenWidth(2);
            dc.drawRectangle(x - size * 0.55, y - size * 0.30, size, size * 0.60);
            dc.fillRectangle(x + size * 0.45, y - size * 0.13, size * 0.14, size * 0.26);
            dc.fillRectangle(x - size * 0.42, y - size * 0.17, size * 0.55, size * 0.34);
        } else if (icon == 1) {
            dc.fillCircle(x - size * 0.23, y - size * 0.14, size * 0.27);
            dc.fillCircle(x + size * 0.23, y - size * 0.14, size * 0.27);
            dc.fillPolygon([
                [x - size * 0.49, y - size * 0.06],
                [x + size * 0.49, y - size * 0.06],
                [x, y + size * 0.48]
            ]);
        } else {
            dc.fillEllipse(x - size * 0.24, y + size * 0.08, size * 0.17, size * 0.30);
            dc.fillCircle(x - size * 0.24, y + size * 0.50, size * 0.12);
            dc.fillEllipse(x + size * 0.24, y - size * 0.24, size * 0.17, size * 0.30);
            dc.fillCircle(x + size * 0.24, y + size * 0.18, size * 0.12);
        }
    }

    // A faceted hand: one long half catches the light, the other sits in shade.
    private function hand(dc as Dc, cx, cy, degrees, length, half, color as Number) as Void {
        var side = point(0, 0, degrees + 90, half);
        var tail = point(cx, cy, degrees + 180, length * 0.14);
        var tip = point(cx, cy, degrees, length);
        for (var i = 0; i < 2; i++) {
            var f = (i == 0) ? 1 : -1;
            dc.setColor(shade(color, (i == 0) ? 0.45 : -0.22), Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([
                tail,
                [tail[0] + side[0] * f, tail[1] + side[1] * f],
                [tip[0] + side[0] * 0.3 * f, tip[1] + side[1] * 0.3 * f],
                tip
            ]);
        }
    }

    private function drawHands(dc as Dc, cx, cy, r, clock, way) as Void {
        var hours = (clock.hour % 12) * 30 + clock.min / 2.0;
        var minutes = clock.min * 6;
        // A dark edge first keeps the hands clear of the subdials.
        hand(dc, cx, cy, hours, r * 0.50, r * 0.052, way[4]);
        hand(dc, cx, cy, minutes, r * 0.76, r * 0.040, way[4]);
        hand(dc, cx, cy, hours, r * 0.48, r * 0.038, way[2]);
        hand(dc, cx, cy, minutes, r * 0.74, r * 0.027, way[2]);

        // Sweep seconds only while awake, when the face redraws every second.
        if (!_asleep) {
            var tip = point(cx, cy, clock.sec * 6, r * 0.80);
            var tail = point(cx, cy, clock.sec * 6 + 180, r * 0.18);
            dc.setColor(way[3], Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(r / 80 + 1);
            dc.drawLine(tail[0], tail[1], tip[0], tip[1]);
        }
        dc.setColor(way[3], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r * 0.045);
        dc.setColor(way[4], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r * 0.016);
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

    // AMOLED always-on: two thin dim hands, moved each minute to avoid burn-in.
    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 3;
        var cx = dc.getWidth() / 2 + shift;
        var cy = dc.getHeight() / 2 + shift;
        var r = dc.getWidth() / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        hand(dc, cx, cy, (clock.hour % 12) * 30 + clock.min / 2.0, r * 0.48, r * 0.018, 0xAAAAAA);
        hand(dc, cx, cy, clock.min * 6, r * 0.74, r * 0.012, 0xAAAAAA);
    }
}
