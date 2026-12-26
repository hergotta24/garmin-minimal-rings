import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Weather;

(:test)
function ratioHandlesMissingAndZeroGoal(logger as Test.Logger) as Boolean {
    Test.assert(Metrics.ratio(null, 100) == null);
    Test.assert(Metrics.ratio(10, null) == null);
    Test.assert(Metrics.ratio(10, 0) == null);
    Test.assertEqual("50", Metrics.percentText(Metrics.ratio(5000, 10000)));
    return true;
}

(:test)
function percentTextFallsBackAndCaps(logger as Test.Logger) as Boolean {
    Test.assertEqual("--", Metrics.percentText(null));
    Test.assertEqual("0", Metrics.percentText(0.0));
    Test.assertEqual("999", Metrics.percentText(50.0));
    Test.assertEqual("--", Metrics.numberText(null));
    return true;
}

(:test)
function sweepIsEmptyPartialOrFull(logger as Test.Logger) as Boolean {
    Test.assertEqual(0, Metrics.sweepDegrees(null));
    Test.assertEqual(0, Metrics.sweepDegrees(0.0));
    Test.assertEqual(90, Metrics.sweepDegrees(0.25));
    Test.assertEqual(360, Metrics.sweepDegrees(1.0));
    Test.assertEqual(360, Metrics.sweepDegrees(2.5));
    return true;
}

(:test)
function hourFollowsClockSetting(logger as Test.Logger) as Boolean {
    Test.assertEqual("12", Metrics.hourText(0, false));
    Test.assertEqual("12", Metrics.hourText(12, false));
    Test.assertEqual("01", Metrics.hourText(13, false));
    Test.assertEqual("00", Metrics.hourText(0, true));
    Test.assertEqual("13", Metrics.hourText(13, true));
    return true;
}

(:test)
function temperatureFollowsUnits(logger as Test.Logger) as Boolean {
    Test.assertEqual("64°", Metrics.temperatureText(18, System.UNIT_STATUTE));
    Test.assertEqual("18°", Metrics.temperatureText(18, System.UNIT_METRIC));
    Test.assertEqual("-40°", Metrics.temperatureText(-40, System.UNIT_STATUTE));
    Test.assertEqual("--°", Metrics.temperatureText(null, System.UNIT_STATUTE));
    return true;
}

(:test)
function conditionLabels(logger as Test.Logger) as Boolean {
    Test.assertEqual("CLEAR", Metrics.conditionLabel(Weather.CONDITION_CLEAR));
    Test.assertEqual("RAIN", Metrics.conditionLabel(Weather.CONDITION_HEAVY_RAIN));
    Test.assertEqual("", Metrics.conditionLabel(Weather.CONDITION_UNKNOWN));
    Test.assertEqual("", Metrics.conditionLabel(null));
    return true;
}

(:test)
function sleepScoreIsNeverInvented(logger as Test.Logger) as Boolean {
    Test.assert(Metrics.validSleepScore(-1) == null);
    Test.assert(Metrics.validSleepScore(101) == null);
    Test.assert(Metrics.validSleepScore(null) == null);
    Test.assert(Metrics.validSleepScore("82") == null);
    Test.assertEqual("", Metrics.sleepRating(null));
    Test.assertEqual(82, Metrics.validSleepScore(82) as Number);
    Test.assertEqual("GOOD", Metrics.sleepRating(82));
    return true;
}
