import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

const HISTORY_PAGE = 50;  // ile ułożeń dokładać naraz (cała lista 1000 zajęłaby za dużo pamięci)

// Lista ułożeń (przesunięcie palcem w górę na ekranie głównym): na górze bieżące
// i najlepsze ao5/ao12, niżej ułożenia od najnowszego. Tapnięcie otwiera szczegóły.
module HistoryMenu {

    function push(controller as Controller) as Void {
        var screen = new HistoryScreen(controller);
        WatchUi.pushView(screen.menu, new HistoryDelegate(screen), WatchUi.SLIDE_UP);
    }

    // "12.34", "12.34+" (z +2) albo "DNF (12.34)".
    function solveLabel(store as SolveStore, id as Number) as String {
        var time = store.time(id);
        var penalty = store.penalty(id);
        if (penalty == PENALTY_DNF) {
            return "DNF (" + Util.formatTime(time) + ")";
        }
        if (penalty == PENALTY_PLUS2) {
            return Util.formatTime(time + 2000) + "+";
        }
        return Util.formatTime(time);
    }

    // "14.12.2026 18:05"
    function formatDate(seconds as Number) as String {
        var info = Gregorian.info(new Time.Moment(seconds), Time.FORMAT_SHORT);
        return info.day.format("%02d") + "." + (info.month as Number).format("%02d") + "." + info.year
            + " " + info.hour.format("%02d") + ":" + info.min.format("%02d");
    }

    function solveNumber(id as Number) as String {
        return "#" + (id + 1);
    }
}

class HistoryScreen {

    var menu as WatchUi.Menu2;
    var c as Controller;

    private var _cursor as Number? = null;  // następne (starsze) ułożenie do dołożenia
    private var _bestLabel as String;

    function initialize(controller as Controller) {
        c = controller;
        _bestLabel = WatchUi.loadResource(Rez.Strings.Best) as String;
        menu = new WatchUi.Menu2({:title => Rez.Strings.Solves});
        menu.addItem(new WatchUi.MenuItem("", null, :ao5, null));
        menu.addItem(new WatchUi.MenuItem("", null, :ao12, null));
        updateStats();
        _cursor = c.store.latestId();
        if (_cursor == null) {
            menu.addItem(new WatchUi.MenuItem(Rez.Strings.NoSolves, null, :empty, null));
        } else {
            loadMore();
        }
        c.best.setListener(method(:updateStats));
    }

    function close() as Void {
        c.best.setListener(null);
    }

    function updateStats() as Void {
        setStat(:ao5, "ao5", c.ao5, c.best.best5);
        setStat(:ao12, "ao12", c.ao12, c.best.best12);
        WatchUi.requestUpdate();
    }

    private function setStat(id as Symbol, name as String, current as Number?, best as Number?) as Void {
        var index = menu.findItemById(id);
        var item = (index >= 0) ? menu.getItem(index) : null;
        if (item == null) {
            return;
        }
        item.setLabel(name + "  " + Stats.format(current));
        item.setSubLabel(_bestLabel + " " + (c.best.ready ? Stats.format(best) : "..."));
    }

    // Dokłada kolejną porcję starszych ułożeń na koniec listy.
    function loadMore() as Void {
        var more = menu.findItemById(:more);
        if (more >= 0) {
            menu.deleteItem(more);
        }
        var store = c.store;
        var id = _cursor;
        var added = 0;
        while (id != null && added < HISTORY_PAGE) {
            menu.addItem(new WatchUi.MenuItem(HistoryMenu.solveLabel(store, id),
                HistoryMenu.solveNumber(id) + "  " + HistoryMenu.formatDate(store.date(id)), id, null));
            added++;
            id = store.previousId(id);
        }
        _cursor = id;
        if (id != null) {
            menu.addItem(new WatchUi.MenuItem(Rez.Strings.MoreSolves, null, :more, null));
        }
        var stats = System.getSystemStats();
        Log.d("history +" + added + " mem " + stats.usedMemory + "/" + stats.totalMemory);
        WatchUi.requestUpdate();
    }

    function openSolve(id as Number) as Void {
        if (c.store.contains(id)) {
            WatchUi.pushView(new SolveDetailView(c, id), new SolveDetailDelegate(self, id), WatchUi.SLIDE_LEFT);
        }
    }

    // Po +2 / DNF / usunięciu ze szczegółów.
    function solveChanged(id as Number) as Void {
        var index = menu.findItemById(id);
        if (index >= 0) {
            if (c.store.contains(id)) {
                var item = menu.getItem(index);
                if (item != null) {
                    item.setLabel(HistoryMenu.solveLabel(c.store, id));
                }
            } else {
                menu.deleteItem(index);
            }
        }
        if (c.store.isEmpty() && menu.findItemById(:empty) < 0) {
            menu.addItem(new WatchUi.MenuItem(Rez.Strings.NoSolves, null, :empty, null));
        }
        updateStats();
    }
}

class HistoryDelegate extends WatchUi.Menu2InputDelegate {

    private var _screen as HistoryScreen;

    function initialize(screen as HistoryScreen) {
        Menu2InputDelegate.initialize();
        _screen = screen;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :more) {
            _screen.loadMore();
        } else if (id instanceof Number) {
            _screen.openSolve(id);
        }
    }

    function onBack() as Void {
        _screen.close();
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}

// Szczegóły ułożenia: numer, data, czas, scramble i przyciski +2 / DNF / X.
class SolveDetailView extends WatchUi.View {

    private var _c as Controller;
    private var _id as Number;
    private var _wrap as TextWrap = new TextWrap();
    private var _scramble as String = "";

    function initialize(controller as Controller, id as Number) {
        View.initialize();
        _c = controller;
        _id = id;
    }

    function onShow() as Void {
        // Wracamy tu po okienku "Usunąć?": usuniętego ułożenia nie ma już co pokazywać.
        if (!_c.store.contains(_id)) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            return;
        }
        if (_scramble.length() == 0) {
            _scramble = ScramblePool.textAt(_c.store.scramble(_id));
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (!_c.store.contains(_id)) {
            return;
        }
        var layout = _c.layout;
        var store = _c.store;
        Ui.drawCentered(dc, layout.cx, layout.detailNumberY(), HistoryMenu.solveNumber(_id),
            Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
        Ui.drawSolveTime(dc, layout, layout.detailTimeY(), store.time(_id), store.penalty(_id), Graphics.COLOR_WHITE);
        Ui.drawCentered(dc, layout.cx, layout.detailDateY(), HistoryMenu.formatDate(store.date(_id)),
            Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
        _wrap.draw(dc, _scramble, layout.detailScrambleBox(), layout.cx, Graphics.COLOR_WHITE);
        Ui.drawActions(dc, layout, layout.detailActionsY(), store.penalty(_id));
    }
}

class SolveDetailDelegate extends WatchUi.BehaviorDelegate {

    private var _screen as HistoryScreen;
    private var _id as Number;

    function initialize(screen as HistoryScreen, id as Number) {
        BehaviorDelegate.initialize();
        _screen = screen;
        _id = id;
    }

    function onSelect() as Boolean {
        return false;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var xy = event.getCoordinates();
        var layout = _screen.c.layout;
        var action = layout.actionAt(xy[0], xy[1], layout.detailActionsY());
        if (action != null) {
            _screen.c.solveAction(_id, action, _screen.method(:solveChanged));
            WatchUi.requestUpdate();
        }
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
