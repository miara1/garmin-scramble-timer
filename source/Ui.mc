import Toybox.Graphics;
import Toybox.Lang;

// Wspólne elementy rysowane na ekranie głównym i na ekranie szczegółów ułożenia.
module Ui {

    function drawCentered(dc as Graphics.Dc, x as Number, y as Number, text as String,
            font as Graphics.FontDefinition, color as Graphics.ColorType) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Czas ułożenia z karą: "12.34" (+ pomarańczowe "+2" obok) albo "DNF".
    function drawSolveTime(dc as Graphics.Dc, layout as Layout, y as Number, timeMs as Number,
            penalty as Number, color as Graphics.ColorType) as Void {
        if (penalty == PENALTY_DNF) {
            drawCentered(dc, layout.cx, y, "DNF", Graphics.FONT_LARGE, color);
            return;
        }
        var text = Util.formatTime(Stats.effective(timeMs, penalty));
        drawCentered(dc, layout.cx, y, text, Graphics.FONT_NUMBER_MILD, color);
        if (penalty == PENALTY_PLUS2) {
            var half = dc.getTextWidthInPixels(text, Graphics.FONT_NUMBER_MILD) / 2;
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(layout.cx + half + 6, y, Graphics.FONT_SMALL, "+2",
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Rząd trzech przycisków: +2, DNF, X (usuń). Aktywna kara jest podświetlona.
    function drawActions(dc as Graphics.Dc, layout as Layout, y as Number, penalty as Number) as Void {
        var bw = layout.actionWidth() - 8;
        var bh = layout.actionHeight();
        for (var i = 0; i < 3; i++) {
            var x = layout.actionX(i);
            var active = (i == 0 && penalty == PENALTY_PLUS2) || (i == 1 && penalty == PENALTY_DNF);
            var fill = Graphics.COLOR_DK_GRAY;
            var ink = Graphics.COLOR_WHITE;
            if (active && i == 0) {
                fill = Graphics.COLOR_ORANGE;
                ink = Graphics.COLOR_BLACK;
            } else if (active) {
                fill = Graphics.COLOR_RED;
            }
            dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x - bw / 2, y - bh / 2, bw, bh, bh / 3);
            if (i == 2) {
                var s = bh / 5;
                dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(3);
                dc.drawLine(x - s, y - s, x + s, y + s);
                dc.drawLine(x - s, y + s, x + s, y - s);
                dc.setPenWidth(1);
            } else {
                drawCentered(dc, x, y, (i == 0) ? "+2" : "DNF", Graphics.FONT_XTINY, ink);
            }
        }
    }
}
