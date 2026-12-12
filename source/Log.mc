import Toybox.Lang;
import Toybox.System;

// Logi tylko w wersji deweloperskiej (widać je w konsoli symulatora).
module Log {

    (:debug)
    function d(message as String) as Void {
        System.println(message);
    }

    (:release)
    function d(message as String) as Void {
    }
}
