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

    private var _lowPower = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
    }

    function onShow() as Void {
    }

    function onHide() as Void {
    }

    function onEnterSleep() as Void {
        _lowPower = true;
    }

    function onExitSleep() as Void {
        _lowPower = false;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(BG, BG);
        dc.clear();

        var width = dc.getWidth();
        var cx = width / 2;
        var clock = System.getClockTime();
        var shift = _lowPower ? ((clock.min % 3) - 1) : 0;

        _drawDate(dc, cx + shift);
        _drawTime(dc, cx + shift, clock);
        _drawStatusLine(dc);

        if (_lowPower) {
            return;
        }

        var activity = ActivityMonitor.getInfo();
        _drawHeartRate(dc, Activity.getActivityInfo().currentHeartRate);

        var stepsProgress = _safeRatio(activity.steps, activity.stepGoal);
        var activeProgress = _activeMinutesProgress(activity);
        var bodyBattery = _getBodyBattery();

        _drawGauge(dc, 112, 286, stepsProgress, ORANGE, _percentText(stepsProgress), "STEPS");
        _drawGauge(dc, 208, 286, activeProgress, GREEN, _percentText(activeProgress), "ACTIVE");
        _drawGauge(dc, 304, 286, bodyBattery == null ? null : bodyBattery / 100.0, CYAN,
            bodyBattery == null ? "--" : bodyBattery.format("%d"), "BODY");

        _drawSleepScore(dc);
        _drawFooter(dc, cx);
    }

    private function _drawDate(dc as Dc, cx as Number) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
        var months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
        var dayIndex = now.day_of_week.toNumber() - 1;
        var monthIndex = now.month.toNumber() - 1;
        var value = Lang.format("$1$  //  $2$ $3$", [days[dayIndex], months[monthIndex], now.day]);

        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 31, Graphics.FONT_XTINY, value, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _drawTime(dc as Dc, cx as Number, clock) as Void {
        var hours = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hours = hours % 12;
            if (hours == 0) {
                hours = 12;
            }
        }
        var value = Lang.format("$1$:$2$", [hours.format("%02d"), clock.min.format("%02d")]);
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 65, Graphics.FONT_NUMBER_THAI_HOT, value, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _drawStatusLine(dc as Dc) as Void {
        var weatherText = "--°  WEATHER";
        if (Toybox has :Weather) {
            var conditions = Weather.getCurrentConditions();
            if (conditions != null && conditions.temperature != null) {
                // CurrentConditions temperature is Celsius. This face currently defaults to US units.
                var fahrenheit = ((conditions.temperature * 9.0 / 5.0) + 32.0).toNumber();
                weatherText = fahrenheit.format("%d") + "°  WEATHER";
            }
        }

        var battery = System.getSystemStats().battery.toNumber();
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(71, 139, Graphics.FONT_XTINY, weatherText, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(345, 139, Graphics.FONT_XTINY, battery.format("%d") + "%", Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(158, 145, 258, 145);
    }

    private function _drawHeartRate(dc as Dc, heartRate) as Void {
        _drawPixelHeart(dc, 72, 180);
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        var value = heartRate == null ? "--" : heartRate.format("%d");
        dc.drawText(108, 174, Graphics.FONT_LARGE, value, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(157, 198, Graphics.FONT_XTINY, "BPM", Graphics.TEXT_JUSTIFY_LEFT);
        _drawWaveform(dc, 194, 203);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(208, 229, Graphics.FONT_XTINY, "LIVE HEART RATE", Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _drawPixelHeart(dc as Dc, x as Number, y as Number) as Void {
        var blocks = [[1,0],[2,0],[4,0],[5,0],[0,1],[3,1],[6,1],[0,2],[6,2],
                      [1,3],[5,3],[2,4],[4,4],[3,5]];
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < blocks.size(); i += 1) {
            dc.fillRectangle(x + blocks[i][0] * 4, y + blocks[i][1] * 4, 4, 4);
        }
    }

    private function _drawWaveform(dc as Dc, x as Number, y as Number) as Void {
        var pattern = [0,0,-2,2,0,-8,16,-28,34,-12,5,0,0,-4,6,0,0];
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        var previousX = x;
        var previousY = y;
        for (var i = 1; i < pattern.size(); i += 1) {
            var nextX = x + i * 9;
            var nextY = y + pattern[i];
            dc.drawLine(previousX, previousY, nextX, nextY);
            previousX = nextX;
            previousY = nextY;
        }
        dc.setPenWidth(1);
    }

    private function _drawGauge(dc as Dc, cx as Number, cy as Number, progress, color as Number,
                                value as String, label as String) as Void {
        var radius = 25;
        dc.setPenWidth(5);
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, radius);
        if (progress != null) {
            var bounded = progress;
            if (bounded < 0.0) { bounded = 0.0; }
            if (bounded > 1.0) { bounded = 1.0; }
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, radius, Graphics.ARC_COUNTER_CLOCKWISE, 90, 90 + (360 * bounded).toNumber());
        }
        dc.setPenWidth(1);
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 7, Graphics.FONT_XTINY, value, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 34, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _drawSleepScore(dc as Dc) as Void {
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(91, 346, 325, 346);
        _drawMoon(dc, 129, 369);

        var configured = Application.getApp().getProperty("SleepScore");
        var value = (configured != null && configured >= 0) ? configured.format("%d") : "--";
        var rating = _sleepRating(configured);

        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(158, 361, Graphics.FONT_XTINY, "SLEEP SCORE", Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(249, 356, Graphics.FONT_MEDIUM, value, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(287, 361, Graphics.FONT_XTINY, rating, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function _drawMoon(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 10);
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx + 6, cy - 5, 9);
    }

    private function _drawFooter(dc as Dc, cx as Number) as Void {
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 390, Graphics.FONT_XTINY, "// DAILY OVERVIEW", Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _safeRatio(value, goal) {
        if (value == null || goal == null || goal <= 0) {
            return null;
        }
        return value.toFloat() / goal.toFloat();
    }

    private function _activeMinutesProgress(info) {
        if (info.activeMinutesWeek == null || info.activeMinutesWeekGoal == null || info.activeMinutesWeekGoal <= 0) {
            return null;
        }
        return info.activeMinutesWeek.total.toFloat() / info.activeMinutesWeekGoal.toFloat();
    }

    private function _getBodyBattery() {
        if (!(Toybox has :SensorHistory) || !(Toybox.SensorHistory has :getBodyBatteryHistory)) {
            return null;
        }
        var iterator = SensorHistory.getBodyBatteryHistory({ :order => SensorHistory.ORDER_NEWEST_FIRST });
        var sample = iterator.next();
        if (sample == null || sample.data == null) {
            return null;
        }
        return sample.data.toNumber();
    }

    private function _percentText(progress) as String {
        if (progress == null) {
            return "--";
        }
        var percent = (progress * 100.0).toNumber();
        if (percent > 999) { percent = 999; }
        return percent.format("%d");
    }

    private function _sleepRating(score) as String {
        if (score == null || score < 0) { return ""; }
        if (score >= 90) { return "EXCELLENT"; }
        if (score >= 80) { return "GOOD"; }
        if (score >= 60) { return "FAIR"; }
        return "LOW";
    }
}
