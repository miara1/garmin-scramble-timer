import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// Losowanie z puli bez powtórzeń.
//
// Zamiast trzymać przetasowaną listę 3000 numerów, idziemy po puli krokiem `stride`
// względnie pierwszym z rozmiarem puli, zaczynając od losowego `start`. Taki spacer
// odwiedza każdy numer dokładnie raz. Scramble w puli i tak są losowe (random-state),
// więc kolejność nie wpływa na ich jakość. Po wyczerpaniu puli zaczyna się nowy cykl
// z nowym startem i krokiem, czyli w innej kolejności.
//
// Stan w pamięci zegarka: [start, stride, used, cycle].
class ScramblePool {

    private var _size as Number;
    private var _key as String;
    private var _start as Number = 0;
    private var _stride as Number = 1;
    private var _used as Number = 0;
    private var _cycle as Number = 0;

    function initialize(size as Number, storageKey as String) {
        _size = size;
        _key = storageKey;
        var saved = Application.Storage.getValue(_key);
        if (saved instanceof Array && saved.size() == 4) {
            _start = saved[0] as Number;
            _stride = saved[1] as Number;
            _used = saved[2] as Number;
            _cycle = saved[3] as Number;
        }
        if (!isValid()) {
            _cycle = 0;
            startCycle();
        }
    }

    // Zwraca numer następnego scrambla z puli i zapisuje postęp.
    function draw() as Number {
        if (_used >= _size) {
            startCycle();
        }
        var index = indexAt(_used);
        _used++;
        save();
        return index;
    }

    function used() as Number {
        return _used;
    }

    function size() as Number {
        return _size;
    }

    function cycle() as Number {
        return _cycle;
    }

    // Narzędzia dewelopera: zacznij pulę od zera / przeskocz licznik.
    function restart() as Void {
        _cycle = 0;
        startCycle();
    }

    function setUsed(used as Number) as Void {
        if (used < 0) {
            used = 0;
        } else if (used > _size) {
            used = _size;
        }
        _used = used;
        save();
    }

    // Tekst scrambla o danym numerze. Wczytuje tylko jedną paczkę (100 scrambli).
    static function textAt(index as Number) as String {
        var chunk = WatchUi.loadResource(PoolData.chunk(index / PoolData.CHUNK_SIZE)) as Array<String>;
        return chunk[index % PoolData.CHUNK_SIZE];
    }

    private function indexAt(n as Number) as Number {
        return (_start + n * _stride) % _size;
    }

    private function startCycle() as Void {
        _cycle++;
        _used = 0;
        _start = Math.rand() % _size;
        _stride = randomStride();
        save();
    }

    private function randomStride() as Number {
        if (_size <= 2) {
            return 1;
        }
        while (true) {
            var stride = 1 + Math.rand() % (_size - 1);
            if (Util.gcd(stride, _size) == 1) {
                return stride;
            }
        }
        return 1;
    }

    private function isValid() as Boolean {
        return _size > 0
            && _cycle >= 1
            && _start >= 0 && _start < _size
            && _stride >= 1 && (_stride < _size || _size == 1)
            && Util.gcd(_stride, _size) == 1
            && _used >= 0 && _used <= _size;
    }

    private function save() as Void {
        Application.Storage.setValue(_key, [_start, _stride, _used, _cycle]);
    }
}
