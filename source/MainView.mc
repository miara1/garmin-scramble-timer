import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class MainView extends WatchUi.View {

    private var _c as Controller;
    private var _inspectionLabel as String = "";
    private var _holdHint as String = "";
    private var _wrap as TextWrap = new TextWrap();

    function initialize(controller as Controller) {
        View.initialize();
        _c = controller;
    }

    function onLayout(dc as Dc) as Void {
        _inspectionLabel = WatchUi.loadResource(Rez.Strings.InspectionLabel) as String;
        _holdHint = WatchUi.loadResource(Rez.Strings.HoldHint) as String;
    }


    function onShow() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var layout = _c.layout;

        if (!_c.timerMode) {
            _wrap.draw(dc, _c.deck.current(), layout.soloScrambleBox(), layout.cx, Graphics.COLOR_WHITE);
            drawArrows(dc);
            return;
        }

        var timer = _c.timer;
        var now = System.getTimer();
        if (timer.state == STATE_RUNNING) {
            drawFitted(dc, Util.formatTime(timer.elapsed(now)),
                [Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM] as Array<Graphics.FontDefinition>,
                layout.cy, Graphics.COLOR_WHITE);
            return;
        }
        if (timer.state == STATE_INSPECTING) {
            drawInspection(dc, now);
            return;
        }

        _wrap.draw(dc, _c.deck.current(), layout.timerScrambleBox(), layout.cx, Graphics.COLOR_WHITE);
        drawLastSolve(dc);
        drawAverages(dc);
        var editable = _c.editableId();
        if (editable != null) {
            Ui.drawActions(dc, layout, layout.mainActionsY(), _c.store.penalty(editable));
        }
        drawArrows(dc);
    }

    // Kolor przytrzymania: czerwony = jeszcze nie, zielony = można puszczać.
    private function holdColor(normal as Graphics.ColorType) as Graphics.ColorType {
        var timer = _c.timer;
        if (!timer.holding) {
            return normal;
        }
        return timer.ready ? Graphics.COLOR_GREEN : Graphics.COLOR_RED;
    }

    private function drawLastSolve(dc as Dc) as Void {
        var layout = _c.layout;
        var color = holdColor(Graphics.COLOR_WHITE);
        var id = _c.store.latestId();
        if (id == null) {
            Ui.drawCentered(dc, layout.cx, layout.timeY(), "0.00", Graphics.FONT_NUMBER_MILD, color);
        } else {
            Ui.drawSolveTime(dc, layout, layout.timeY(), _c.store.time(id), _c.store.penalty(id), color);
        }
    }

    private function drawAverages(dc as Dc) as Void {
        var text = "ao5 " + Stats.format(_c.ao5) + "    ao12 " + Stats.format(_c.ao12);
        Ui.drawCentered(dc, _c.layout.cx, _c.layout.averagesY(), text, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
    }

    private function drawInspection(dc as Dc, now as Number) as Void {
        var layout = _c.layout;
        var elapsed = _c.timer.inspectionElapsed(now);

        Ui.drawCentered(dc, layout.cx, layout.pct(layout.h, 24), _inspectionLabel, Graphics.FONT_TINY, Graphics.COLOR_LT_GRAY);
        if (elapsed < INSPECTION_MS) {
            var secondsLeft = (INSPECTION_MS - elapsed + 999) / 1000;
            Ui.drawCentered(dc, layout.cx, layout.cy, secondsLeft.toString(), Graphics.FONT_NUMBER_HOT,
                holdColor(Graphics.COLOR_ORANGE));
        } else if (elapsed < INSPECTION_DNF_MS) {
            Ui.drawCentered(dc, layout.cx, layout.cy, "+2", Graphics.FONT_LARGE, holdColor(Graphics.COLOR_ORANGE));
        } else {
            Ui.drawCentered(dc, layout.cx, layout.cy, "DNF", Graphics.FONT_LARGE, holdColor(Graphics.COLOR_RED));
        }
        Ui.drawCentered(dc, layout.cx, layout.pct(layout.h, 76), _holdHint, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
    }

    private function drawArrows(dc as Dc) as Void {
        var layout = _c.layout;
        var s = layout.arrowSize();
        var y = layout.arrowY();
        var px = layout.prevX();
        var nx = layout.nextX();

        dc.setColor(_c.deck.hasPrev() ? Graphics.COLOR_WHITE : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[px - s, y], [px + s, y - s], [px + s, y + s]] as Array<Graphics.Point2D>);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[nx + s, y], [nx - s, y - s], [nx - s, y + s]] as Array<Graphics.Point2D>);
    }

    // Pierwsza czcionka z listy, w której tekst się mieści.
    private function drawFitted(dc as Dc, text as String, fonts as Array<Graphics.FontDefinition>, y as Number, color as Graphics.ColorType) as Void {
        var maxWidth = _c.layout.pct(_c.layout.w, 86);
        var font = fonts[fonts.size() - 1];
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= maxWidth) {
                font = fonts[i];
                break;
            }
        }
        Ui.drawCentered(dc, _c.layout.cx, y, text, font, color);
    }
}
