import Toybox.Attention;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

const TAP_MS = 400;          // krótsze dotknięcie = tapnięcie
const MOVE_TOLERANCE = 30;   // px: większy ruch palca to gest, nie przytrzymanie
const GUARD_MS = 800;        // po zatrzymaniu ignoruj przypadkowe "wstecz" i gesty
const TICK_MS = 50;
const MAX_SOLVES = 1000;

// Łączy dotyk i przyciski z timerem, scramblami i zapisem ułożeń.
//
// Dotyk przychodzi różnymi drogami (onDrag: palec w dół / w górę, onHold/onRelease,
// onTap), zależnie od zegarka. Wszystkie trafiają do touchDown/touchUp, które ignorują
// powtórzenia, więc działa niezależnie od tego, która droga zadziała pierwsza.
class Controller {

    var layout as Layout;
    var pool as ScramblePool;
    var deck as ScrambleDeck;
    var timer as SolveTimer;
    var store as SolveStore;
    var best as BestAverages;
    var timerMode as Boolean = true;

    // Bieżące ao5 / ao12 (null = za mało ułożeń).
    var ao5 as Number? = null;
    var ao12 as Number? = null;

    // Ułożenie, któremu można szybko dać +2 / DNF / usunąć (ostatnie z tej sesji).
    private var _editableId as Number? = null;

    private var _ticker as Timer.Timer? = null;
    private var _down as Boolean = false;
    private var _downX as Number = 0;
    private var _downY as Number = 0;
    private var _downAt as Number = 0;
    private var _moved as Boolean = false;
    private var _consumed as Boolean = false;
    private var _lastTouchEnd as Number = -100000;
    private var _lastStop as Number = -100000;
    private var _lastBacklight as Number = -100000;

    function initialize() {
        layout = new Layout();
        pool = new ScramblePool(PoolData.SIZE, "pool");
        deck = new ScrambleDeck(pool, "deck");
        timer = new SolveTimer();
        store = new SolveStore("solves", MAX_SOLVES);
        best = new BestAverages(store, "best");
        refreshAverages();
        reloadSettings();
    }

    function reloadSettings() as Void {
        timerMode = Settings.timerEnabled();
        timer.inspection = Settings.inspectionEnabled();
        WatchUi.requestUpdate();
    }

    function shutdown() as Void {
        stopTicker();
        best.shutdown();
    }

    // Numer ułożenia z szybkimi akcjami na ekranie głównym albo null, gdy rząd ma być ukryty.
    function editableId() as Number? {
        var id = _editableId;
        if (id == null || timer.isBusy() || id != store.latestId()) {
            return null;
        }
        return id;
    }

    // ---- dotyk ----

    function touchDown(x as Number, y as Number) as Void {
        if (_down) {
            return;
        }
        var now = System.getTimer();
        Log.d("touch down " + x + "," + y);
        _down = true;
        _downX = x;
        _downY = y;
        _downAt = now;
        _moved = false;
        _consumed = false;
        if (!timerMode) {
            return;
        }
        if (timer.state == STATE_RUNNING) {
            _consumed = true;
            handle(timer.stop(now), now);
            return;
        }
        if (timer.state == STATE_IDLE && (layout.inArrows(x, y) || actionAt(x, y) != null)) {
            return;
        }
        timer.press(now);
        refresh();
    }

    function touchMove(x as Number, y as Number) as Void {
        if (!_down || _moved) {
            return;
        }
        var dx = x - _downX;
        var dy = y - _downY;
        if (dx * dx + dy * dy > MOVE_TOLERANCE * MOVE_TOLERANCE) {
            _moved = true;
            if (timer.holding || timer.pendingInspection) {
                timer.cancelHold();
                refresh();
            }
        }
    }

    function touchUp(x as Number, y as Number) as Void {
        if (!_down) {
            return;
        }
        var now = System.getTimer();
        Log.d("touch up " + x + "," + y);
        _down = false;
        _lastTouchEnd = now;
        if (_consumed) {
            return;
        }
        if (timer.holding || timer.pendingInspection) {
            handle(timer.release(now), now);
            return;
        }
        if (!_moved && now - _downAt < TAP_MS) {
            buttonTap(_downX, _downY);
        }
    }

    // Tapnięcie zgłoszone osobno. Jeśli ten dotyk obsłużyły już touchDown/touchUp, pomijamy.
    function tap(x as Number, y as Number) as Void {
        var now = System.getTimer();
        if (_down && now - _downAt > 3000) {
            _down = false; // zgubione "puszczenie"
        }
        if (_down || now - _lastTouchEnd < 600) {
            return;
        }
        Log.d("tap " + x + "," + y);
        touchDown(x, y);
        touchUp(x, y);
    }

    private function actionAt(x as Number, y as Number) as Symbol? {
        if (!timerMode || editableId() == null) {
            return null;
        }
        return layout.actionAt(x, y, layout.mainActionsY());
    }

    private function buttonTap(x as Number, y as Number) as Void {
        if (timer.state != STATE_IDLE) {
            return;
        }
        var action = actionAt(x, y);
        var id = editableId();
        if (action != null && id != null) {
            solveAction(id, action, null);
        } else if (layout.inPrev(x, y)) {
            deck.prev();
        } else if (layout.inNext(x, y)) {
            deck.next();
        }
        WatchUi.requestUpdate();
    }

    // ---- przyciski i gesty ----

    // Górny przycisk: zatrzymuje pomiar.
    function enterKey() as Boolean {
        if (timer.state == STATE_RUNNING) {
            var now = System.getTimer();
            handle(timer.stop(now), now);
            return true;
        }
        return false;
    }

    // Dolny przycisk: zatrzymuje pomiar / przerywa inspekcję, w spoczynku wychodzi z aplikacji.
    function back() as Boolean {
        var now = System.getTimer();
        if (timer.state == STATE_RUNNING) {
            handle(timer.stop(now), now);
            return true;
        }
        if (timer.state == STATE_INSPECTING) {
            timer.cancelInspection();
            refresh();
            return true;
        }
        if (timer.holding || timer.pendingInspection) {
            timer.cancelHold();
            refresh();
            return true;
        }
        if (now - _lastStop < GUARD_MS) {
            return true;
        }
        return false;
    }

    // transition: skąd wjeżdża menu (przesunięcie w dół -> SLIDE_DOWN, czyli od góry).
    function openSettings(transition as WatchUi.SlideType) as Void {
        if (canNavigate()) {
            SettingsMenu.push(self, transition);
        }
    }

    function openHistory() as Void {
        if (canNavigate()) {
            HistoryMenu.push(self);
        }
    }

    private function canNavigate() as Boolean {
        return !timer.isBusy() && System.getTimer() - _lastStop >= GUARD_MS;
    }

    // ---- ułożenia ----

    // +2 / DNF przełączają karę, X pyta o potwierdzenie i usuwa.
    // `changed` dostaje numer ułożenia po zmianie (np. żeby odświeżyć listę).
    function solveAction(id as Number, action as Symbol, changed as Method?) as Void {
        Log.d("solve " + id + " action " + action);
        if (action == :plus2) {
            togglePenalty(id, PENALTY_PLUS2);
            notifyChanged(changed, id);
        } else if (action == :dnf) {
            togglePenalty(id, PENALTY_DNF);
            notifyChanged(changed, id);
        } else if (action == :delete) {
            var remove = new RemoveSolve(self, id, changed);
            WatchUi.pushView(new WatchUi.Confirmation(WatchUi.loadResource(Rez.Strings.DeleteSolve) as String),
                new ConfirmDelegate(remove.method(:run)), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function removeSolve(id as Number) as Void {
        store.remove(id);
        if (_editableId == id) {
            _editableId = null;
        }
        solvesChanged();
    }

    function clearSolves() as Void {
        store.clear();
        _editableId = null;
        refreshAverages();
        best.reset();
        WatchUi.requestUpdate();
    }

    private function togglePenalty(id as Number, penalty as Number) as Void {
        store.setPenalty(id, (store.penalty(id) == penalty) ? PENALTY_NONE : penalty);
        solvesChanged();
    }

    private function notifyChanged(changed as Method?, id as Number) as Void {
        if (changed != null) {
            changed.invoke(id);
        }
    }

    private function solvesChanged() as Void {
        refreshAverages();
        best.recompute();
        WatchUi.requestUpdate();
    }

    private function refreshAverages() as Void {
        var averages = Stats.currentAverages(store);
        ao5 = averages[0];
        ao12 = averages[1];
    }

    private function recordSolve() as Void {
        var time = timer.lastTime;
        if (time == null) {
            return;
        }
        _editableId = store.add(time, timer.lastPenalty, deck.currentIndex(), Time.now().value());
        refreshAverages();
        best.onAdded(ao5, ao12);
        Log.d("saved solve " + _editableId + " ao5 " + Stats.format(ao5) + " ao12 " + Stats.format(ao12));
    }

    // Narzędzia dev: losowe ułożenia do sprawdzenia listy i limitu.
    (:debug)
    function addRandomSolves(count as Number) as Void {
        var now = Time.now().value();
        for (var i = 0; i < count; i++) {
            var roll = Math.rand() % 100;
            var penalty = (roll < 3) ? PENALTY_DNF : ((roll < 8) ? PENALTY_PLUS2 : PENALTY_NONE);
            store.add(8000 + Math.rand() % 12000, penalty, Math.rand() % PoolData.SIZE, now - (count - i) * 60);
        }
        _editableId = null;
        solvesChanged();
    }

    // ---- wewnętrzne ----

    private function handle(event as SolveEvent, now as Number) as Void {
        if (event == EVT_READY) {
            buzz(40);
        } else if (event == EVT_CALL_8 || event == EVT_CALL_12) {
            buzz(300);
        } else if (event == EVT_STOPPED) {
            _lastStop = now;
            recordSolve();
            deck.fresh();
        }
        if (event != EVT_NONE) {
            Log.d("event " + event);
        }
        refresh();
    }

    function onTick() as Void {
        var now = System.getTimer();
        var event = timer.tick(now);
        if (event != EVT_NONE) {
            handle(event, now);
        }
        keepScreenOn(now);
        WatchUi.requestUpdate();
    }

    private function refresh() as Void {
        if (timer.isBusy()) {
            if (_ticker == null) {
                var ticker = new Timer.Timer();
                ticker.start(method(:onTick), TICK_MS, true);
                _ticker = ticker;
            }
        } else {
            stopTicker();
        }
        WatchUi.requestUpdate();
    }

    private function stopTicker() as Void {
        var ticker = _ticker;
        if (ticker != null) {
            ticker.stop();
            _ticker = null;
        }
    }

    // Ekran nie powinien zgasnąć w trakcie inspekcji i układania.
    private function keepScreenOn(now as Number) as Void {
        if (timer.state == STATE_IDLE || now - _lastBacklight < 1000) {
            return;
        }
        _lastBacklight = now;
        if (Attention has :backlight) {
            try {
                Attention.backlight(true);
            } catch (e) {
                // Zegarki z ochroną przed wypaleniem ekranu nie pozwalają trzymać go dłużej niż ~minutę.
            }
        }
    }

    private function buzz(ms as Number) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, ms)] as Array<Attention.VibeProfile>);
        }
    }
}

// Usunięcie po potwierdzeniu (Monkey C nie ma domknięć, więc numer trzyma obiekt).
class RemoveSolve {

    private var _c as Controller;
    private var _id as Number;
    private var _changed as Method?;

    function initialize(controller as Controller, id as Number, changed as Method?) {
        _c = controller;
        _id = id;
        _changed = changed;
    }

    function run() as Void {
        _c.removeSolve(_id);
        var changed = _changed;
        if (changed != null) {
            changed.invoke(_id);
        }
    }
}

class ConfirmDelegate extends WatchUi.ConfirmationDelegate {

    private var _onYes as Method;

    function initialize(onYes as Method) {
        ConfirmationDelegate.initialize();
        _onYes = onYes;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _onYes.invoke();
        }
        return true;
    }
}
