import Toybox.Application;
import Toybox.Lang;
import Toybox.Timer;

const DNF_TIME = 2147483647;  // "czas" DNF: gorszy od każdego prawdziwego

// Średnie jak w WCA: z n czasów odrzucamy najlepszy i najgorszy, z reszty liczymy
// średnią zaokrągloną do setnych. DNF liczy się jako najgorszy, więc dwa DNF = DNF.
module Stats {

    function effective(timeMs as Number, penalty as Number) as Number {
        if (penalty == PENALTY_DNF) {
            return DNF_TIME;
        }
        if (penalty == PENALTY_PLUS2) {
            return timeMs + 2000;
        }
        return timeMs;
    }

    function average(values as Array<Number>) as Number {
        return averageRing(values, values.size() - 1, values.size());
    }

    // Średnia z `n` wartości: ring[newest], ring[newest-1], ... (indeksy modulo rozmiar).
    function averageRing(ring as Array<Number>, newest as Number, n as Number) as Number {
        var size = ring.size();
        var dnf = 0;
        var sum = 0;
        var best = DNF_TIME;
        var worst = 0;
        for (var i = 0; i < n; i++) {
            var v = ring[(newest - i + size) % size];
            if (v == DNF_TIME) {
                dnf++;
            } else {
                sum += v;
                if (v < best) {
                    best = v;
                }
                if (v > worst) {
                    worst = v;
                }
            }
        }
        if (dnf >= 2) {
            return DNF_TIME;
        }
        var kept = sum - best - ((dnf == 1) ? 0 : worst);
        var count = n - 2;
        return ((kept + count * 5) / (count * 10)) * 10;
    }

    // [ao5, ao12] z ostatnich ułożeń; null, gdy ułożeń jest za mało.
    function currentAverages(store as SolveStore) as Array<Number?> {
        var recent = [] as Array<Number>;
        var id = store.latestId();
        while (id != null && recent.size() < 12) {
            recent.add(effective(store.time(id), store.penalty(id)));
            id = store.previousId(id);
        }
        var ao5 = (recent.size() >= 5) ? averageRing(recent, 4, 5) : null;
        var ao12 = (recent.size() >= 12) ? averageRing(recent, 11, 12) : null;
        return [ao5, ao12] as Array<Number?>;
    }

    function better(current as Number?, candidate as Number?) as Number? {
        if (candidate == null) {
            return current;
        }
        if (current == null || candidate < current) {
            return candidate;
        }
        return current;
    }

    // "12.34", "DNF" albo "-".
    function format(value as Number?) as String {
        if (value == null) {
            return "-";
        }
        if (value == DNF_TIME) {
            return "DNF";
        }
        return Util.formatTime(value);
    }
}

// Najlepsze ao5 i ao12 ze wszystkich zapisanych ułożeń.
//
// Nowe ułożenie: wystarczy porównać jego bieżące średnie z najlepszymi. Po zmianie kary
// albo usunięciu trzeba przeliczyć wszystko od nowa; robimy to w kawałkach (po 100 ułożeń
// co 50 ms), bo zegarek przerywa kod, który liczy zbyt długo naraz.
class BestAverages {

    static const STEP_SOLVES = 100;

    var best5 as Number? = null;
    var best12 as Number? = null;
    var ready as Boolean = true;

    private var _store as SolveStore;
    private var _key as String;
    private var _listener as Method? = null;
    private var _timer as Timer.Timer? = null;

    // stan przeliczania
    private var _id as Number = 0;
    private var _ring as Array<Number> = new Array<Number>[12];
    private var _pos as Number = -1;
    private var _count as Number = 0;
    private var _b5 as Number? = null;
    private var _b12 as Number? = null;

    function initialize(store as SolveStore, storageKey as String) {
        _store = store;
        _key = storageKey;
        var saved = Application.Storage.getValue(_key);
        if (saved instanceof Array && saved.size() == 2) {
            best5 = fromSaved(saved[0]);
            best12 = fromSaved(saved[1]);
        } else if (!_store.isEmpty()) {
            recompute();
        }
    }

    // Wywoływane po dopisaniu ułożenia, z jego bieżącymi średnimi.
    function onAdded(ao5 as Number?, ao12 as Number?) as Void {
        if (!ready) {
            return; // trwające przeliczanie i tak obejmie nowe ułożenie
        }
        best5 = Stats.better(best5, ao5);
        best12 = Stats.better(best12, ao12);
        save();
    }

    function recompute() as Void {
        Application.Storage.deleteValue(_key);
        _id = _store.firstId();
        _pos = -1;
        _count = 0;
        _b5 = null;
        _b12 = null;
        ready = false;
        if (_timer == null) {
            var timer = new Timer.Timer();
            timer.start(method(:onTimer), 50, true);
            _timer = timer;
        }
        notify();
    }

    function onTimer() as Void {
        if (step(STEP_SOLVES)) {
            finish();
        }
    }

    // Przelicza do `maxSolves` kolejnych ułożeń. Zwraca true, gdy skończył.
    function step(maxSolves as Number) as Boolean {
        var end = _store.endId();
        var stop = _id + maxSolves;
        if (stop > end) {
            stop = end;
        }
        while (_id < stop) {
            if (_store.contains(_id)) {
                _pos = (_pos + 1) % 12;
                _ring[_pos] = Stats.effective(_store.time(_id), _store.penalty(_id));
                _count++;
                if (_count >= 5) {
                    _b5 = Stats.better(_b5, Stats.averageRing(_ring, _pos, 5));
                }
                if (_count >= 12) {
                    _b12 = Stats.better(_b12, Stats.averageRing(_ring, _pos, 12));
                }
            }
            _id++;
        }
        return _id >= _store.endId();
    }

    function finish() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
        best5 = _b5;
        best12 = _b12;
        ready = true;
        save();
        Log.d("best recomputed: ao5 " + Stats.format(best5) + " ao12 " + Stats.format(best12));
        notify();
    }

    // Do testów: przelicz wszystko od razu.
    function recomputeNow() as Void {
        recompute();
        while (!step(STEP_SOLVES)) {
        }
        finish();
    }

    function reset() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
        best5 = null;
        best12 = null;
        ready = true;
        save();
        notify();
    }

    function setListener(listener as Method?) as Void {
        _listener = listener;
    }

    function shutdown() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
    }

    private function notify() as Void {
        var listener = _listener;
        if (listener != null) {
            listener.invoke();
        }
    }

    private function save() as Void {
        Application.Storage.setValue(_key, [toSaved(best5), toSaved(best12)]);
    }

    private function toSaved(value as Number?) as Number {
        return (value == null) ? -1 : value;
    }

    private function fromSaved(value as Object?) as Number? {
        return (value instanceof Number && value >= 0) ? value : null;
    }
}
