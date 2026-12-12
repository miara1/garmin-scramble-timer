import Toybox.Graphics;
import Toybox.Lang;

// Zawija scramble w prostokąt, dobierając największą czcionkę, przy której się mieści.
// Wynik jest pamiętany, dopóki nie zmieni się tekst albo prostokąt.
class TextWrap {

    private var _key as String? = null;
    private var _lines as Array<String> = [] as Array<String>;
    private var _font as Graphics.FontDefinition = Graphics.FONT_SMALL;

    function initialize() {
    }

    // box: [x, y, szerokość, wysokość]
    function draw(dc as Graphics.Dc, text as String, box as Array<Number>, centerX as Number, color as Graphics.ColorType) as Void {
        var key = text + "|" + box[2] + "x" + box[3];
        if (!key.equals(_key)) {
            fit(dc, text, box[2], box[3]);
            _key = key;
        }
        var lineHeight = dc.getFontHeight(_font);
        var y = box[1] + (box[3] - lineHeight * _lines.size()) / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < _lines.size(); i++) {
            dc.drawText(centerX, y + i * lineHeight, _font, _lines[i], Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    private function fit(dc as Graphics.Dc, text as String, maxWidth as Number, maxHeight as Number) as Void {
        var words = Util.splitWords(text);
        var fonts = [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY]
            as Array<Graphics.FontDefinition>;
        for (var i = 0; i < fonts.size(); i++) {
            _font = fonts[i];
            _lines = wrap(dc, words, fonts[i], maxWidth);
            if (_lines.size() * dc.getFontHeight(fonts[i]) <= maxHeight) {
                Log.d("wrap font " + i + " lines " + _lines.size() + " box " + maxWidth + "x" + maxHeight);
                return;
            }
        }
        Log.d("wrap NIE MIEŚCI SIĘ: lines " + _lines.size() + " box " + maxWidth + "x" + maxHeight);
    }

    private function wrap(dc as Graphics.Dc, words as Array<String>, font as Graphics.FontDefinition, maxWidth as Number) as Array<String> {
        var lines = [] as Array<String>;
        var line = "";
        for (var i = 0; i < words.size(); i++) {
            var candidate = (line.length() == 0) ? words[i] : line + " " + words[i];
            if (line.length() > 0 && dc.getTextWidthInPixels(candidate, font) > maxWidth) {
                lines.add(line);
                line = words[i];
            } else {
                line = candidate;
            }
        }
        if (line.length() > 0) {
            lines.add(line);
        }
        return lines;
    }
}
