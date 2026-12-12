import Toybox.Application;
import Toybox.Lang;

const SOLVE_REMOVED = -1;     // w miejscu kary: ułożenie usunięte
const SOLVES_PER_CHUNK = 100;
const SOLVE_FIELDS = 4;       // czas ms, kara, numer scrambla w puli, data (s od 1970)

// Zapis ułożeń w pamięci zegarka, w paczkach po 100 (jeden klucz = jedna paczka).
//
// Każde ułożenie ma rosnący numer (id). Trzymamy ostatnie `maxSolves` numerów; starsze
// wypadają, a pusta paczka jest kasowana. Usunięcie ułożenia zostawia "dziurę"
// (SOLVE_REMOVED), żeby numery i paczki się nie przesuwały.
class SolveStore {

    private var _prefix as String;
    private var _max as Number;
    private var _first as Number = 0;   // najstarszy trzymany numer
    private var _next as Number = 0;    // numer następnego ułożenia
    private var _chunks as Dictionary<Number, Array<Number> > = {} as Dictionary<Number, Array<Number> >;

    function initialize(prefix as String, maxSolves as Number) {
        _prefix = prefix;
        _max = maxSolves;
        var meta = Application.Storage.getValue(_prefix + "_meta");
        if (meta instanceof Array && meta.size() == 2) {
            var first = meta[0];
            var next = meta[1];
            if (first instanceof Number && next instanceof Number && first >= 0 && next >= first) {
                _first = first;
                _next = next;
            }
        }
    }

    function add(timeMs as Number, penalty as Number, scramble as Number, date as Number) as Number {
        var id = _next;
        var chunk = chunkFor(id);
        var offset = (id % SOLVES_PER_CHUNK) * SOLVE_FIELDS;
        chunk[offset] = timeMs;
        chunk[offset + 1] = penalty;
        chunk[offset + 2] = scramble;
        chunk[offset + 3] = date;
        _next++;
        saveChunk(id / SOLVES_PER_CHUNK);
        while (_next - _first > _max) {
            dropOldest();
        }
        saveMeta();
        return id;
    }

    function isEmpty() as Boolean {
        return latestId() == null;
    }

    // Najnowsze nieusunięte ułożenie.
    function latestId() as Number? {
        return previousId(_next);
    }

    // Poprzednie (starsze) nieusunięte ułożenie przed `id`.
    function previousId(id as Number) as Number? {
        var i = id - 1;
        while (i >= _first) {
            if (field(i, 1) != SOLVE_REMOVED) {
                return i;
            }
            i--;
        }
        return null;
    }

    function firstId() as Number {
        return _first;
    }

    // Numer za ostatnim ułożeniem (ostatnie ma `endId() - 1`).
    function endId() as Number {
        return _next;
    }

    function contains(id as Number) as Boolean {
        return id >= _first && id < _next && field(id, 1) != SOLVE_REMOVED;
    }

    function time(id as Number) as Number {
        return field(id, 0);
    }

    function penalty(id as Number) as Number {
        return field(id, 1);
    }

    function scramble(id as Number) as Number {
        return field(id, 2);
    }

    function date(id as Number) as Number {
        return field(id, 3);
    }

    function setPenalty(id as Number, penalty as Number) as Void {
        if (id < _first || id >= _next) {
            return;
        }
        chunkFor(id)[(id % SOLVES_PER_CHUNK) * SOLVE_FIELDS + 1] = penalty;
        saveChunk(id / SOLVES_PER_CHUNK);
    }

    function remove(id as Number) as Void {
        setPenalty(id, SOLVE_REMOVED);
    }

    function clear() as Void {
        if (_next > _first) {
            for (var c = _first / SOLVES_PER_CHUNK; c <= (_next - 1) / SOLVES_PER_CHUNK; c++) {
                Application.Storage.deleteValue(chunkKey(c));
            }
        }
        _chunks = {} as Dictionary<Number, Array<Number> >;
        _first = 0;
        _next = 0;
        saveMeta();
    }

    private function field(id as Number, index as Number) as Number {
        if (id < _first || id >= _next) {
            return SOLVE_REMOVED;
        }
        return chunkFor(id)[(id % SOLVES_PER_CHUNK) * SOLVE_FIELDS + index];
    }

    private function chunkFor(id as Number) as Array<Number> {
        var c = id / SOLVES_PER_CHUNK;
        var chunk = _chunks[c];
        if (chunk != null) {
            return chunk;
        }
        var saved = Application.Storage.getValue(chunkKey(c));
        if (saved instanceof Array && saved.size() == SOLVES_PER_CHUNK * SOLVE_FIELDS) {
            chunk = saved as Array<Number>;
        } else {
            chunk = new Array<Number>[SOLVES_PER_CHUNK * SOLVE_FIELDS];
            for (var i = 0; i < chunk.size(); i++) {
                chunk[i] = (i % SOLVE_FIELDS == 1) ? SOLVE_REMOVED : 0;
            }
        }
        _chunks[c] = chunk;
        return chunk;
    }

    private function dropOldest() as Void {
        _first++;
        if (_first % SOLVES_PER_CHUNK == 0) {
            var old = _first / SOLVES_PER_CHUNK - 1;
            Application.Storage.deleteValue(chunkKey(old));
            _chunks.remove(old);
        }
    }

    private function chunkKey(c as Number) as String {
        return _prefix + "_" + c;
    }

    private function saveChunk(c as Number) as Void {
        var chunk = _chunks[c];
        if (chunk != null) {
            Application.Storage.setValue(chunkKey(c), chunk);
        }
    }

    private function saveMeta() as Void {
        Application.Storage.setValue(_prefix + "_meta", [_first, _next]);
    }
}
