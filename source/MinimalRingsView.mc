import Toybox.Activity;
import Toybox.ActivityMonitor;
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
    // Label brown: 7.7:1 contrast on the background, bright enough to read outdoors.
    private const LABEL = 0xC4977A;
    private const FAINT = 0x281913;

    private const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    private const LEFT_EDGE = 71;
    private const RIGHT_EDGE = 345;

    private var _lowPower as Boolean = false;
    private var _bodyBattery as BodyBatteryLevel = new BodyBatteryLevel();
    private var _timeFont as FontResource;
    private var _largeFont as FontResource;
    private var _textFont as FontResource;
    private var _labelFont as FontResource;
    private var _smallFont as FontResource;

    function initialize() {
        WatchFace.initialize();
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
        _largeFont = WatchUi.loadResource(Rez.Fonts.LargeFont) as FontResource;
        _textFont = WatchUi.loadResource(Rez.Fonts.TextFont) as FontResource;
        _labelFont = WatchUi.loadResource(Rez.Fonts.LabelFont) as FontResource;
        _smallFont = WatchUi.loadResource(Rez.Fonts.SmallFont) as FontResource;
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
        var bodyBattery = _bodyBattery.update(_readBodyBattery());

        _drawHeartRate(dc, cx, Activity.getActivityInfo().currentHeartRate);
        _drawGauge(dc, 112, 286, stepsProgress, ORANGE, Metrics.percentText(stepsProgress), "STEPS");
        _drawGauge(dc, 208, 286, activeProgress, GREEN, Metrics.percentText(activeProgress), "ACTIVE");
        _drawGauge(dc, 304, 286, Metrics.ratio(bodyBattery, 100), CYAN, Metrics.numberText(bodyBattery), "BODY");
        _drawRecovery(dc, activity.timeToRecovery);
        _drawText(dc, cx, 388, _smallFont, LABEL, "// DAILY OVERVIEW", CENTER);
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

        _drawText(dc, left, 143, _textFont, LABEL, weather, LEFT);
        _drawText(dc, right, 143, _textFont, CREAM, battery, RIGHT);
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(left + dc.getTextWidthInPixels(weather, _textFont) + 12, 143,
                    right - dc.getTextWidthInPixels(battery, _textFont) - 12, 143);
    }

    private function _drawHeartRate(dc as Dc, cx as Number, heartRate as Number?) as Void {
        var value = Metrics.numberText(heartRate);
        _drawPixelHeart(dc, 72, 183);
        _drawText(dc, 104, 195, _largeFont, CREAM, value, LEFT);
        _drawText(dc, 109 + dc.getTextWidthInPixels(value, _largeFont), 201, _smallFont, ORANGE, "BPM", LEFT);
        _drawWaveform(dc, 205, 199, heartRate != null);
        _drawText(dc, cx, 238, _labelFont, LABEL, "LIVE HEART RATE", CENTER);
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
        _drawText(dc, cx, cy + 43, _labelFont, LABEL, label, CENTER);
    }

    //! Spans the divider's full width: icon and title on the left, hours and status on the right.
    private function _drawRecovery(dc as Dc, hours as Number?) as Void {
        var left = 84;
        var right = 332;
        var y = 365;
        dc.setColor(FAINT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(left, 347, right, 347);

        _drawRecoveryIcon(dc, left + 9, y);
        _drawText(dc, left + 24, y, _smallFont, LABEL, "RECOVERY TIME", LEFT);

        var status = Metrics.recoveryStatus(hours);
        if (status.length() > 0) {
            _drawText(dc, right, y, _smallFont, hours == 0 ? GREEN : AMBER, status, RIGHT);
            right -= dc.getTextWidthInPixels(status, _smallFont) + 6;
        }
        _drawText(dc, right, y, _textFont, CREAM, Metrics.recoveryText(hours), RIGHT);
    }

    //! A single arrow looping back to the top.
    private function _drawRecoveryIcon(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawArc(cx, cy, 8, Graphics.ARC_CLOCKWISE, 40, 90);
        dc.setPenWidth(1);
        dc.fillPolygon([[cx - 1, cy - 13], [cx - 1, cy - 3], [cx + 5, cy - 8]]);
    }

    private function _activeMinutesProgress(info as ActivityMonitor.Info) as Float? {
        var week = info.activeMinutesWeek;
        return Metrics.ratio(week == null ? null : week.total, info.activeMinutesWeekGoal);
    }

    //! Newest sensor reading, or null when the history is empty or has a gap.
    private function _readBodyBattery() as Numeric? {
        var sample = SensorHistory.getBodyBatteryHistory({
            :period => 1,
            :order => SensorHistory.ORDER_NEWEST_FIRST
        }).next();
        return sample == null ? null : sample.data;
    }
}
