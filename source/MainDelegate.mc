import Toybox.Lang;
import Toybox.WatchUi;

// Zamienia zdarzenia zegarka na wywołania Controllera.
class MainDelegate extends WatchUi.BehaviorDelegate {

    private var _c as Controller;

    function initialize(controller as Controller) {
        BehaviorDelegate.initialize();
        _c = controller;
    }

    // Palec w dół / ruch / palec w górę.
    function onDrag(event as WatchUi.DragEvent) as Boolean {
        var xy = event.getCoordinates();
        var type = event.getType();
        if (type == WatchUi.DRAG_TYPE_START) {
            _c.touchDown(xy[0], xy[1]);
        } else if (type == WatchUi.DRAG_TYPE_CONTINUE) {
            _c.touchMove(xy[0], xy[1]);
        } else {
            _c.touchUp(xy[0], xy[1]);
        }
        return true;
    }

    // Zapasowa droga, gdyby zegarek nie zgłosił onDrag dla nieruchomego palca.
    function onHold(event as WatchUi.ClickEvent) as Boolean {
        var xy = event.getCoordinates();
        _c.touchDown(xy[0], xy[1]);
        return true;
    }

    function onRelease(event as WatchUi.ClickEvent) as Boolean {
        var xy = event.getCoordinates();
        _c.touchUp(xy[0], xy[1]);
        return true;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var xy = event.getCoordinates();
        _c.tap(xy[0], xy[1]);
        return true;
    }

    // Tapnięcie i górny przycisk wywołują najpierw onSelect. Zwracamy false, żeby trafiły
    // osobno do onTap (dotyk) albo onKey (przycisk).
    function onSelect() as Boolean {
        return false;
    }

    function onKey(event as WatchUi.KeyEvent) as Boolean {
        if (event.getKey() == WatchUi.KEY_ENTER) {
            return _c.enterKey();
        }
        return false;
    }

    function onBack() as Boolean {
        return _c.back();
    }

    // Przytrzymanie dolnego przycisku: ustawienia wjeżdżają od dołu.
    function onMenu() as Boolean {
        _c.openSettings(WatchUi.SLIDE_UP);
        return true;
    }

    // Przesunięcie palcem w dół: ustawienia wjeżdżają od góry, za palcem.
    function onPreviousPage() as Boolean {
        _c.openSettings(WatchUi.SLIDE_DOWN);
        return true;
    }

    // Przesunięcie palcem w górę: lista ułożeń.
    function onNextPage() as Boolean {
        _c.openHistory();
        return true;
    }
}
