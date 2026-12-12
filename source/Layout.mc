import Toybox.Lang;
import Toybox.System;

// Położenie elementów liczone w procentach ekranu, żeby później łatwo dodać inne zegarki.
// Wartości dobrane pod okrągły ekran (vivoactive 5: 390x390).
//
// Ekran główny (timer), od góry: scramble, czas, ao5/ao12, przyciski +2/DNF/X, strzałki.
class Layout {

    var w as Number;
    var h as Number;
    var cx as Number;
    var cy as Number;

    function initialize() {
        var settings = System.getDeviceSettings();
        w = settings.screenWidth;
        h = settings.screenHeight;
        cx = w / 2;
        cy = h / 2;
    }

    // Prostokąty na scramble [x, y, szerokość, wysokość], wpisane w okrągły ekran.
    function timerScrambleBox() as Array<Number> {
        return [pct(w, 16), pct(h, 12), pct(w, 68), pct(h, 33)];
    }

    function soloScrambleBox() as Array<Number> {
        return [pct(w, 14), pct(h, 15), pct(w, 72), pct(h, 60)];
    }

    function detailScrambleBox() as Array<Number> {
        return [pct(w, 12), pct(h, 43), pct(w, 76), pct(h, 31)];
    }

    function timeY() as Number {
        return pct(h, 55);
    }

    function averagesY() as Number {
        return pct(h, 67);
    }

    // Ekran szczegółów: numer, czas, data (scramble i przyciski niżej).
    function detailNumberY() as Number {
        return pct(h, 15);
    }

    function detailTimeY() as Number {
        return pct(h, 27);
    }

    function detailDateY() as Number {
        return pct(h, 37);
    }

    // Rząd +2 / DNF / X: na ekranie głównym i na ekranie szczegółów ułożenia.
    function mainActionsY() as Number {
        return pct(h, 77);
    }

    function detailActionsY() as Number {
        return pct(h, 84);
    }

    function actionX(index as Number) as Number {
        return pct(w, 30 + 20 * index);
    }

    function actionWidth() as Number {
        return pct(w, 20);
    }

    function actionHeight() as Number {
        return h * 17 / 200;
    }

    // :plus2, :dnf, :delete albo null.
    function actionAt(x as Number, y as Number, rowY as Number) as Symbol? {
        var dy = y - rowY;
        if (dy < -pct(h, 6) || dy > pct(h, 6)) {
            return null;
        }
        var symbols = [:plus2, :dnf, :delete] as Array<Symbol>;
        for (var i = 0; i < 3; i++) {
            var dx = x - actionX(i);
            if (dx >= -pct(w, 10) && dx <= pct(w, 10)) {
                return symbols[i];
            }
        }
        return null;
    }

    function arrowY() as Number {
        return pct(h, 88);
    }

    function prevX() as Number {
        return pct(w, 32);
    }

    function nextX() as Number {
        return pct(w, 68);
    }

    function arrowSize() as Number {
        return pct(w, 5);
    }

    // Strzałki: pas od 83% wysokości w dół, żeby nie nachodził na rząd +2/DNF/X.
    function inPrev(x as Number, y as Number) as Boolean {
        return inArrow(x, y, prevX());
    }

    function inNext(x as Number, y as Number) as Boolean {
        return inArrow(x, y, nextX());
    }

    function inArrows(x as Number, y as Number) as Boolean {
        return inPrev(x, y) || inNext(x, y);
    }

    private function inArrow(x as Number, y as Number, ax as Number) as Boolean {
        var dx = x - ax;
        return y >= pct(h, 83) && dx >= -pct(w, 15) && dx <= pct(w, 15);
    }

    function pct(value as Number, percent as Number) as Number {
        return value * percent / 100;
    }
}
