import Toybox.Lang;
import Toybox.Test;

//! Plays back fixed readings, then nulls like an exhausted history, and counts how many were read.
(:test)
class FakeReadings {
    var readCount as Number = 0;
    private var _readings as Array<Numeric?>;

    function initialize(readings as Array<Numeric?>) {
        _readings = readings;
    }

    function nextReading() as Numeric? {
        readCount += 1;
        return readCount <= _readings.size() ? _readings[readCount - 1] : null;
    }
}

(:test)
function bodyBatteryIsUnknownWhenHistoryIsEmptyOrAllNull(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    Test.assert(battery.update(new FakeReadings([])) == null);
    Test.assert(battery.update(new FakeReadings([null, null, null])) == null);
    Test.assertEqual("--", Metrics.numberText(battery.update(new FakeReadings([null]))));
    return true;
}

(:test)
function bodyBatteryUsesNewestValidAndStops(logger as Test.Logger) as Boolean {
    var readings = new FakeReadings([67.0, 50, 40]);
    Test.assertEqual(67, new BodyBatteryLevel().update(readings) as Number);
    Test.assertEqual(1, readings.readCount);
    return true;
}

(:test)
function bodyBatterySkipsNewestNull(logger as Test.Logger) as Boolean {
    Test.assertEqual(66, new BodyBatteryLevel().update(new FakeReadings([null, null, 66, 80])) as Number);
    return true;
}

(:test)
function bodyBatterySkipsOutOfRange(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    Test.assert(battery.update(new FakeReadings([-1, 101, 255, 100.5])) == null);
    Test.assertEqual(42, battery.update(new FakeReadings([255, -1, 42])) as Number);
    Test.assertEqual(0, battery.update(new FakeReadings([0])) as Number);
    Test.assertEqual(100, battery.update(new FakeReadings([100])) as Number);
    return true;
}

(:test)
function bodyBatteryScanIsBounded(logger as Test.Logger) as Boolean {
    var lastAllowed = new FakeReadings([null, null, null, null, null, null, null, null, null, 70]);
    Test.assertEqual(70, new BodyBatteryLevel().update(lastAllowed) as Number);
    var tooOld = new FakeReadings([null, null, null, null, null, null, null, null, null, null, 70]);
    Test.assert(new BodyBatteryLevel().update(tooOld) == null);
    Test.assertEqual(BodyBatteryLevel.MAX_READINGS, tooOld.readCount);
    return true;
}

(:test)
function bodyBatteryKeepsLastValidThroughGaps(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    battery.update(new FakeReadings([67]));
    Test.assertEqual(67, battery.update(new FakeReadings([])) as Number);
    Test.assertEqual(67, battery.update(new FakeReadings([null, null])) as Number);
    Test.assertEqual(67, battery.update(new FakeReadings([255, -1])) as Number);
    Test.assertEqual(65, battery.update(new FakeReadings([null, 65])) as Number);
    return true;
}
