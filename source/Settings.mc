import Toybox.Application;
import Toybox.Lang;

// Ustawienia trzymane w pamięci zegarka.
module Settings {

    const KEY_TIMER = "set_timer";
    const KEY_INSPECTION = "set_inspection";

    // true: scramble + timer, false: tylko scramble.
    function timerEnabled() as Boolean {
        return readBool(KEY_TIMER, true);
    }

    function setTimerEnabled(value as Boolean) as Void {
        Application.Storage.setValue(KEY_TIMER, value);
    }

    function inspectionEnabled() as Boolean {
        return readBool(KEY_INSPECTION, false);
    }

    function setInspectionEnabled(value as Boolean) as Void {
        Application.Storage.setValue(KEY_INSPECTION, value);
    }

    function readBool(key as String, fallback as Boolean) as Boolean {
        var value = Application.Storage.getValue(key);
        return (value instanceof Boolean) ? value : fallback;
    }
}
