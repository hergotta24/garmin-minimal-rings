import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

//! Draws the face. Positions follow docs/approved-concept.png scaled to the FR265's 416x416 screen.
class MinimalRingsView extends WatchUi.WatchFace {
    private const BG = 0x090807;
    private const CREAM = 0xF1DFC7;
    private const ORANGE = 0xDF7745;
    private const AMBER = 0xE9A65F;
    private const GREEN = 0x83BF72;
    private const CYAN = 0x67B9BD;
    private const RED = 0xE4675C;
    private const DIM = 0x65402F;
    private const FAINT = 0x281913;

    private const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    private const LEFT_EDGE = 71;
    private const RIGHT_EDGE = 345;

    private var _lowPower as Boolean = false;
    private var _timeFont as FontResource;
    private var _largeFont as FontResource;
    private var _textFont as FontResource;
    private var _labelFont as FontResource;

    function initialize() {
        WatchFace.initialize();
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
        _largeFont = WatchUi.loadResource(Rez.Fonts.LargeFont) as FontResource;
        _textFont = WatchUi.loadResource(Rez.Fonts.TextFont) as FontResource;
        _labelFont = WatchUi.loadResource(Rez.Fonts.LabelFont) as FontResource;
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        // Always-on mode needs true black: any other colour counts as lit for burn-in protection.
        var background = _lowPower ? Graphics.COLOR_BLACK : BG;
        dc.setColor(background, background);
        dc.clear();

        var cx = dc.getWidth() / 2;
        var clock = System.getClockTime();
        var shift = _lowPower ? ((clock.min % 3) - 1) * 4 : 0;

        _drawDate(dc, cx + shift);
        _drawTime(dc, cx + shift, clock);
        _drawStatusLine(dc, shift);

        if (_lowPower) {
            return;
        }

        var activity = ActivityMonitor.getInfo();
        var stepsProgress = Metrics.ratio(activity.steps, activity.stepGoal);
        var activeProgress = _activeMinutesProgress(activity);
        var bodyBattery = _getBodyBattery();

        _drawHeartRate(dc, cx, Activity.getActivityInfo().currentHeartRate);
        _drawGauge(dc, 112, 286, stepsProgress, ORANGE, Metrics.percentText(stepsProgress), "STEPS");
        _drawGauge(dc, 208, 286, activeProgress, GREEN, Metrics.percentText(activeProgress), "ACTIVE");
        _drawGauge(dc, 304, 286, Metrics.ratio(bodyBattery, 100), CYAN, Metrics.numberText(bodyBattery), "BODY");
        _drawSleepScore(dc, cx);
        _drawText(dc, cx, 393, _labelFont, DIM, "// DAILY OVERVIEW", CENTER);
    }

    private function _drawText(dc as Dc, x as Number, y as Number, font as FontResource, color as Number,
                               text as String, justify as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, justify as Graphics.TextJustification);
    }

    private function _drawDate(dc as Dc, cx as Number) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
        var months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
        var value = Lang.format("$1$ • $2$ $3$", [
            days[(now.day_of_week as Number) - 1],
            months[(now.month as Number) - 1],
            now.day
        ]);
        _drawText(dc, cx, 39, _textFont, AMBER, value, CENTER);
    }

    private function _drawTime(dc as Dc, cx as Number, clock as System.ClockTime) as Void {
        var hours = Metrics.hourText(clock.hour, System.getDeviceSettings().is24Hour);
        _drawText(dc, cx, 99, _timeFont, CREAM, hours + ":" + clock.min.format("%02d"), CENTER);
    }

    private function _drawStatusLine(dc as Dc, shift as Number) as Void {
        var conditions = Weather.getCurrentConditions();
        var units = System.getDeviceSettings().temperatureUnits;
        var weather = Metrics.temperatureText(null, units);
        if (conditions != null) {
            weather = Metrics.temperatureText(conditions.temperature, units) + " " +
                Metrics.conditionLabel(conditions.condition);
        }
        var battery = System.getSystemStats().battery.format("%d") + "%";
        var left = LEFT_EDGE + shift;
        var right = RIGHT_EDGE + shift;

        _drawText(dc, left, 143, _textFont, DIM, weather, LEFT);
        _drawText(dc, right, 143, _textFont, CREAM, battery, RIGHT);
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(left + dc.getTextWidthInPixels(weather, _textFont) + 12, 143,
                    right - dc.getTextWidthInPixels(battery, _textFont) - 12, 143);
    }

    private function _drawHeartRate(dc as Dc, cx as Number, heartRate as Number?) as Void {
        var value = Metrics.numberText(heartRate);
        _drawPixelHeart(dc, 72, 183);
        _drawText(dc, 106, 195, _largeFont, CREAM, value, LEFT);
        _drawText(dc, 111 + dc.getTextWidthInPixels(value, _largeFont), 201, _labelFont, ORANGE, "BPM", LEFT);
        _drawWaveform(dc, 201, 199, heartRate != null);
        _drawText(dc, cx, 234, _labelFont, DIM, "LIVE HEART RATE", CENTER);
    }

    private function _drawPixelHeart(dc as Dc, x as Number, y as Number) as Void {
        var blocks = [[1,0],[2,0],[4,0],[5,0],[0,1],[3,1],[6,1],[0,2],[6,2],
                      [1,3],[5,3],[2,4],[4,4],[3,5]];
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < blocks.size(); i += 1) {
            dc.fillRectangle(x + blocks[i][0] * 4, y + blocks[i][1] * 4, 4, 4);
        }
    }

    //! Decorative two-beat trace; it goes flat when there is no reading, so it never implies a pulse.
    private function _drawWaveform(dc as Dc, x as Number, y as Number, beating as Boolean) as Void {
        var beat = [0, 0, -1, 0, -6, 8, -22, 26, -9, 3, -2, 3, 0, 0];
        var step = 5;
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        if (!beating) {
            dc.drawLine(x, y, x + 2 * beat.size() * step, y);
        } else {
            var previous = 0;
            for (var i = 1; i <= 2 * beat.size(); i += 1) {
                var next = beat[i % beat.size()];
                dc.drawLine(x + (i - 1) * step, y + previous, x + i * step, y + next);
                previous = next;
            }
        }
        dc.setPenWidth(1);
    }

    private function _drawGauge(dc as Dc, cx as Number, cy as Number, progress as Float?, color as Number,
                                value as String, label as String) as Void {
        var radius = 24;
        dc.setPenWidth(5);
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, radius);
        // drawArc paints a full circle when start == end, so an empty ring must skip it.
        var sweep = Metrics.sweepDegrees(progress);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (sweep >= 360) {
            dc.drawCircle(cx, cy, radius);
        } else if (sweep > 0) {
            dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, 90, (450 - sweep) % 360);
        }
        dc.setPenWidth(1);
        _drawText(dc, cx, cy, _textFont, CREAM, value, CENTER);
        _drawText(dc, cx, cy + 41, _labelFont, DIM, label, CENTER);
    }

    private function _drawSleepScore(dc as Dc, cx as Number) as Void {
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(91, 347, 325, 347);

        // Manual setting only: the sleep-score complication needs API 6.0.2, above the FR265's 5.2.
        var score = Metrics.validSleepScore(Application.Properties.getValue("SleepScore"));
        var title = "SLEEP SCORE";
        var value = Metrics.numberText(score);
        var rating = Metrics.sleepRating(score);

        // Centre the whole row, because the rating's length varies and the round screen is narrow here.
        var gap = 8;
        var moonWidth = 20;
        var titleWidth = dc.getTextWidthInPixels(title, _labelFont);
        var valueWidth = dc.getTextWidthInPixels(value, _textFont);
        var ratingWidth = rating.length() == 0 ? 0 : gap + dc.getTextWidthInPixels(rating, _labelFont);
        var x = cx - (moonWidth + gap + titleWidth + gap + valueWidth + ratingWidth) / 2;

        _drawMoon(dc, x + moonWidth / 2, 368);
        x += moonWidth + gap;
        _drawText(dc, x, 368, _labelFont, DIM, title, LEFT);
        x += titleWidth + gap;
        _drawText(dc, x, 368, _textFont, CREAM, value, LEFT);
        _drawText(dc, x + valueWidth + gap, 368, _labelFont, GREEN, rating, LEFT);
    }

    private function _drawMoon(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 10);
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx + 5, cy - 4, 9);
    }

    private function _activeMinutesProgress(info as ActivityMonitor.Info) as Float? {
        var week = info.activeMinutesWeek;
        return Metrics.ratio(week == null ? null : week.total, info.activeMinutesWeekGoal);
    }

    private function _getBodyBattery() as Number? {
        var sample = SensorHistory.getBodyBatteryHistory({
            :period => 1,
            :order => SensorHistory.ORDER_NEWEST_FIRST
        }).next();
        if (sample == null) {
            return null;
        }
        var level = sample.data;
        return level == null ? null : level.toNumber();
    }
}
