import Toybox.Lang;

enum SolveState {
    STATE_IDLE,
    STATE_INSPECTING,
    STATE_RUNNING
}

enum SolveEvent {
    EVT_NONE,
    EVT_READY,        // przytrzymanie trwa już HOLD_MS: można puszczać
    EVT_STARTED,      // puszczono po gotowości: pomiar ruszył
    EVT_STOPPED,
    EVT_INSPECTION,   // ruszyła inspekcja
    EVT_CALL_8,       // 8 s inspekcji
    EVT_CALL_12       // 12 s inspekcji
}

enum Penalty {
    PENALTY_NONE,
    PENALTY_PLUS2,
    PENALTY_DNF
}

const HOLD_MS = 1000;
const INSPECTION_MS = 15000;
const INSPECTION_DNF_MS = 17000;

// Logika timera bez rysowania i bez zegara systemowego: czas `now` (ms) podaje
// wywołujący, dzięki czemu da się ją testować.
//
// Bez inspekcji: przytrzymaj (czerwony) -> po HOLD_MS gotowe (zielony) -> puść = start.
// Z inspekcją:   tapnij = start inspekcji -> przytrzymaj -> gotowe -> puść = start.
// Puszczenie przed gotowością nic nie robi. Stop: dotknięcie lub przycisk.
class SolveTimer {

    var state as SolveState = STATE_IDLE;
    var inspection as Boolean = false;
    var holding as Boolean = false;
    var ready as Boolean = false;
    var pendingInspection as Boolean = false;
    var lastTime as Number? = null;
    var lastPenalty as Penalty = PENALTY_NONE;

    private var _holdStart as Number = 0;
    private var _inspectStart as Number = 0;
    private var _solveStart as Number = 0;
    private var _penalty as Penalty = PENALTY_NONE;
    private var _called8 as Boolean = false;
    private var _called12 as Boolean = false;

    function initialize() {
    }

    // Palec dotknął ekranu (poza strzałkami).
    function press(now as Number) as Void {
        if (state == STATE_IDLE && inspection) {
            pendingInspection = true;
        } else if (state == STATE_IDLE || state == STATE_INSPECTING) {
            holding = true;
            ready = false;
            _holdStart = now;
        }
    }

    // Palec puścił ekran.
    function release(now as Number) as SolveEvent {
        if (holding) {
            holding = false;
            if (!ready) {
                return EVT_NONE;
            }
            ready = false;
            _penalty = (state == STATE_INSPECTING) ? penaltyFor(now - _inspectStart) : PENALTY_NONE;
            state = STATE_RUNNING;
            _solveStart = now;
            return EVT_STARTED;
        }
        if (pendingInspection) {
            pendingInspection = false;
            state = STATE_INSPECTING;
            _inspectStart = now;
            _called8 = false;
            _called12 = false;
            return EVT_INSPECTION;
        }
        return EVT_NONE;
    }

    // Palec się przesunął (gest zamiast przytrzymania): anuluj.
    function cancelHold() as Void {
        holding = false;
        ready = false;
        pendingInspection = false;
    }

    // Wywoływane cyklicznie, gdy coś trwa. Zwraca najwyżej jedno zdarzenie.
    function tick(now as Number) as SolveEvent {
        if (holding && !ready && now - _holdStart >= HOLD_MS) {
            ready = true;
            return EVT_READY;
        }
        if (state == STATE_INSPECTING) {
            var elapsed = now - _inspectStart;
            if (!_called8 && elapsed >= 8000) {
                _called8 = true;
                return EVT_CALL_8;
            }
            if (!_called12 && elapsed >= 12000) {
                _called12 = true;
                return EVT_CALL_12;
            }
        }
        return EVT_NONE;
    }

    function stop(now as Number) as SolveEvent {
        if (state != STATE_RUNNING) {
            return EVT_NONE;
        }
        lastTime = now - _solveStart;
        lastPenalty = _penalty;
        state = STATE_IDLE;
        holding = false;
        ready = false;
        return EVT_STOPPED;
    }

    function cancelInspection() as Void {
        if (state == STATE_INSPECTING) {
            state = STATE_IDLE;
            cancelHold();
        }
    }

    function isBusy() as Boolean {
        return state != STATE_IDLE || holding || pendingInspection;
    }

    function elapsed(now as Number) as Number {
        return now - _solveStart;
    }

    function inspectionElapsed(now as Number) as Number {
        return now - _inspectStart;
    }

    // WCA: start po ponad 15 s inspekcji = +2, od 17 s = DNF.
    static function penaltyFor(inspectionMs as Number) as Penalty {
        if (inspectionMs >= INSPECTION_DNF_MS) {
            return PENALTY_DNF;
        }
        if (inspectionMs > INSPECTION_MS) {
            return PENALTY_PLUS2;
        }
        return PENALTY_NONE;
    }
}
