import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Weather;

//! Pure value and formatting rules, kept apart from drawing so they can be unit tested.
module Metrics {
    const MISSING = "--";

    function ratio(value as Number?, goal as Number?) as Float? {
        if (value == null || goal == null || goal <= 0) {
            return null;
        }
        return value.toFloat() / goal.toFloat();
    }

    function percentText(progress as Float?) as String {
        if (progress == null) {
            return MISSING;
        }
        var percent = (progress * 100.0).toNumber();
        return (percent > 999 ? 999 : percent).format("%d");
    }

    function numberText(value as Number?) as String {
        return value == null ? MISSING : value.format("%d");
    }

    //! Degrees of ring to fill, 0 to 360.
    function sweepDegrees(progress as Float?) as Number {
        if (progress == null || progress <= 0.0) {
            return 0;
        }
        return progress >= 1.0 ? 360 : (progress * 360.0).toNumber();
    }

    function hourText(hour as Number, is24Hour as Boolean) as String {
        var shown = hour;
        if (!is24Hour) {
            shown = hour % 12;
            if (shown == 0) {
                shown = 12;
            }
        }
        return shown.format("%02d");
    }

    //! Connect IQ always reports Celsius; the caller passes the watch's own unit setting.
    function temperatureText(celsius as Numeric?, units as System.UnitsSystem) as String {
        if (celsius == null) {
            return MISSING + "°";
        }
        var degrees = celsius.toFloat();
        if (units == System.UNIT_STATUTE) {
            degrees = degrees * 9.0 / 5.0 + 32.0;
        }
        return Math.round(degrees).toNumber().format("%d") + "°";
    }

    //! Uncommon conditions return "" so the face shows the temperature alone, not a wrong label.
    function conditionLabel(condition as Number?) as String {
        if (condition == null) {
            return "";
        }
        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return "CLEAR";
            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_MOSTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_THIN_CLOUDS:
                return "CLOUDY";
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_DRIZZLE:
                return "RAIN";
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_FLURRIES:
                return "SNOW";
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
                return "STORM";
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
                return "FOG";
            case Weather.CONDITION_WINDY:
                return "WINDY";
            default:
                return "";
        }
    }

    //! Accepts only a real 0-100 score from the manual setting; anything else is "no score".
    function validSleepScore(setting as Object?) as Number? {
        if (setting instanceof Number && setting >= 0 && setting <= 100) {
            return setting;
        }
        return null;
    }

    function sleepRating(score as Number?) as String {
        if (score == null) { return ""; }
        if (score >= 90) { return "EXCELLENT"; }
        if (score >= 80) { return "GOOD"; }
        if (score >= 60) { return "FAIR"; }
        return "LOW";
    }
}
