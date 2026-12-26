import Toybox.Lang;

//! Supplies readings newest first; null means a gap or the end of the history.
typedef ReadingSource as interface {
    function nextReading() as Numeric?;
};

//! Finds the current Body Battery level and remembers it while the app runs, because sensor
//! history sometimes has gaps. Memory only: after a restart the level is unknown until a valid
//! reading is found.
class BodyBatteryLevel {
    //! Most readings examined per screen update. Enough to step over a short gap, and small
    //! enough to keep updates cheap and avoid showing a much older level as current.
    static const MAX_READINGS = 10;

    private var _last as Number? = null;

    //! Returns the newest valid level (0-100) within the limit, else the last one seen, else null.
    function update(source as ReadingSource) as Number? {
        for (var i = 0; i < MAX_READINGS; i += 1) {
            var reading = source.nextReading();
            if (reading != null && reading >= 0 && reading <= 100) {
                _last = reading.toNumber();
                break;
            }
        }
        return _last;
    }
}
