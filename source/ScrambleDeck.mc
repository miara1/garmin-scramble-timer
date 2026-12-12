import Toybox.Application;
import Toybox.Lang;

// Historia pokazanych scrambli dla przycisków prev/next.
// next: idzie do przodu po historii, a na jej końcu losuje nowy scramble z puli.
// prev: cofa do poprzednich. Historia przetrwa zamknięcie aplikacji.
class ScrambleDeck {

    static const MAX_HISTORY = 30;

    private var _pool as ScramblePool;
    private var _key as String;
    private var _history as Array<Number> = [] as Array<Number>;
    private var _pos as Number = -1;
    private var _text as String? = null;

    function initialize(pool as ScramblePool, storageKey as String) {
        _pool = pool;
        _key = storageKey;
        var history = Application.Storage.getValue(_key + "_h");
        var pos = Application.Storage.getValue(_key + "_p");
        if (history instanceof Array && pos instanceof Number && pos >= 0 && pos < history.size()) {
            _history = history as Array<Number>;
            _pos = pos;
        }
        if (_history.size() == 0) {
            fresh();
        }
    }

    function current() as String {
        var text = _text;
        if (text == null) {
            text = ScramblePool.textAt(currentIndex());
            _text = text;
        }
        return text;
    }

    function currentIndex() as Number {
        return _history[_pos];
    }

    function hasPrev() as Boolean {
        return _pos > 0;
    }

    function next() as Void {
        if (_pos < _history.size() - 1) {
            _pos++;
            changed();
        } else {
            fresh();
        }
    }

    function prev() as Boolean {
        if (_pos <= 0) {
            return false;
        }
        _pos--;
        changed();
        return true;
    }

    // Zawsze nowy scramble z puli, dopisany na końcu historii (np. po ułożeniu).
    function fresh() as Void {
        _history.add(_pool.draw());
        if (_history.size() > MAX_HISTORY) {
            _history = _history.slice(_history.size() - MAX_HISTORY, null);
        }
        _pos = _history.size() - 1;
        changed();
    }

    private function changed() as Void {
        _text = null;
        Application.Storage.setValue(_key + "_h", _history);
        Application.Storage.setValue(_key + "_p", _pos);
    }
}
