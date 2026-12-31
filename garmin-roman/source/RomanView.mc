import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;
import Toybox.WatchUi;

class RomanView extends WatchUi.WatchFace {
    private const PICTURES = Pictures.IDS;

    private var _asleep as Boolean = false;
    private var _raises as Number = 0;
    private var _shown as Number = -1;
    private var _bitmap;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        _raises++;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var clock = System.getClockTime();
        var device = System.getDeviceSettings();

        // AMOLED always-on: no picture, a dim time moved each minute to avoid burn-in.
        if (_asleep && (device has :requiresBurnInProtection) && device.requiresBurnInProtection) {
            drawAlwaysOn(dc, clock);
            return;
        }

        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var r = (cx < cy) ? cx : cy;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawBitmap(0, 0, picture(clock));

        shadowed(dc, cx, cy - r * 0.48, Graphics.FONT_NUMBER_MEDIUM, timeString(clock));

        // Picture name, set by picture() above.
        shadowed(dc, cx, cy + r * 0.24, Graphics.FONT_XTINY, Pictures.NAMES[_shown]);

        var gap = r * 0.17;
        var row = cy + r * 0.45;
        shadowed(dc, cx - r * 0.27, row, Graphics.FONT_XTINY, temperatureLine());
        shadowed(dc, cx + r * 0.27, row, Graphics.FONT_XTINY, batteryLine());
        // Black pass first, then white, so the icons stay readable on bright stars.
        for (var pass = 0; pass < 2; pass++) {
            var shift = (pass == 0) ? 2 : 0;
            var color = (pass == 0) ? 0x000000 : 0xFFFFFF;
            drawIconValue(dc, cx - r * 0.27 + shift, row + gap + shift, gap, heartText(), true, color);
            drawIconValue(dc, cx + r * 0.27 + shift, row + gap + shift, gap, stepsText(), false, color);
        }
    }

    // Only one picture is held in memory; it is reloaded when the choice changes.
    private function picture(clock) {
        var mode = Change.current();
        var step = _raises;
        if (mode == 1) {
            step = Time.now().value() / 60;
        } else if (mode == 2) {
            step = Time.now().value() / 300;
        } else if (mode == 3) {
            step = Time.now().value() / 3600;
        }
        var index = step % PICTURES.size();
        if (index != _shown) {
            _bitmap = null;
            _bitmap = WatchUi.loadResource(PICTURES[index]);
            _shown = index;
        }
        return _bitmap;
    }

    private function text(dc as Dc, x, y, font, str as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function shadowed(dc as Dc, x, y, font, str as String) as Void {
        text(dc, x + 2, y + 2, font, str, 0x000000);
        text(dc, x, y, font, str, 0xFFFFFF);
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

    private function timeString(clock) as String {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = (hour % 12 == 0) ? 12 : hour % 12;
        }
        return hour.toString() + ":" + clock.min.format("%02d");
    }

    private function drawAlwaysOn(dc as Dc, clock) as Void {
        var shift = (clock.min % 5 - 2) * 6;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, dc.getWidth() / 2 + shift, dc.getHeight() / 2 + shift,
            Graphics.FONT_NUMBER_MEDIUM, timeString(clock), 0xAAAAAA);
    }
}
