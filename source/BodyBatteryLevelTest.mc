import Toybox.Lang;
import Toybox.Test;

(:test)
function bodyBatteryIsUnknownBeforeFirstReading(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    Test.assert(battery.update(null) == null);
    Test.assertEqual("--", Metrics.numberText(battery.update(null)));
    return true;
}

(:test)
function bodyBatteryShowsValidReading(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    battery.update(null);
    Test.assertEqual(67, battery.update(67) as Number);
    Test.assertEqual(66, battery.update(66.9) as Number);
    return true;
}

(:test)
function bodyBatteryKeepsLastReadingThroughGaps(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    battery.update(67);
    Test.assertEqual(67, battery.update(null) as Number);
    Test.assertEqual(67, battery.update(null) as Number);
    Test.assertEqual(65, battery.update(65) as Number);
    Test.assertEqual(65, battery.update(null) as Number);
    return true;
}

(:test)
function bodyBatteryStaysWithinRange(logger as Test.Logger) as Boolean {
    var battery = new BodyBatteryLevel();
    Test.assertEqual(0, battery.update(-5) as Number);
    Test.assertEqual(0, battery.update(null) as Number);
    Test.assertEqual(100, battery.update(140) as Number);
    return true;
}
