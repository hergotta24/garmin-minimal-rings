import Toybox.Lang;
import Toybox.SensorHistory;

//! The watch's most recent Body Battery readings, newest first.
class BodyBatteryHistory {
    private var _samples as SensorHistoryIterator;

    function initialize() {
        _samples = SensorHistory.getBodyBatteryHistory({
            :period => BodyBatteryLevel.MAX_READINGS,
            :order => SensorHistory.ORDER_NEWEST_FIRST
        });
    }

    function nextReading() as Numeric? {
        var sample = _samples.next();
        return sample == null ? null : sample.data;
    }
}
