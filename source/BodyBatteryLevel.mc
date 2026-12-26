import Toybox.Lang;

//! Remembers the last valid Body Battery reading while the app runs, because sensor history
//! sometimes has a gap. Memory only: after a restart the level is unknown until the next reading.
class BodyBatteryLevel {
    private var _last as Number? = null;

    //! Takes the newest reading, or null for a gap, and returns the level to show (0-100).
    function update(reading as Numeric?) as Number? {
        if (reading != null) {
            var level = reading.toNumber();
            _last = level < 0 ? 0 : (level > 100 ? 100 : level);
        }
        return _last;
    }
}
