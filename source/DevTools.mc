import Toybox.Lang;
import Toybox.WatchUi;

// Narzędzia dewelopera. Kod oznaczony (:debug) trafia tylko do wersji deweloperskiej
// (.\build.ps1 -Dev). W zwykłej wersji (build z -r) kompilator go wycina.
(:debug)
module DevTools {

    function push(controller as Controller) as Void {
        var pool = controller.pool;
        var menu = new WatchUi.Menu2({:title => "Dev"});
        menu.addItem(new WatchUi.MenuItem("Zużyte z puli", usage(controller), :usage, null));
        menu.addItem(new WatchUi.MenuItem("Cykl puli", pool.cycle().toString(), :cycle, null));
        menu.addItem(new WatchUi.MenuItem("Numer scrambla", "#" + controller.deck.currentIndex(), :index, null));
        menu.addItem(new WatchUi.MenuItem("Reset puli", "0/" + pool.size(), :reset, null));
        menu.addItem(new WatchUi.MenuItem("Skok pod koniec", (pool.size() - 5) + "/" + pool.size(), :jump, null));
        menu.addItem(new WatchUi.MenuItem("Dodaj 100 ułożeń", solves(controller), :solves, null));
        WatchUi.pushView(menu, new DevToolsDelegate(controller, menu), WatchUi.SLIDE_LEFT);
    }

    function solves(controller as Controller) as String {
        var store = controller.store;
        return "w pamięci: " + (store.endId() - store.firstId()) + "/" + MAX_SOLVES;
    }

    function usage(controller as Controller) as String {
        return controller.pool.used() + "/" + controller.pool.size();
    }
}

(:debug)
class DevToolsDelegate extends WatchUi.Menu2InputDelegate {

    private var _c as Controller;
    private var _menu as WatchUi.Menu2;

    function initialize(controller as Controller, menu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        _c = controller;
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var pool = _c.pool;
        if (id == :reset) {
            pool.restart();
        } else if (id == :jump) {
            pool.setUsed(pool.size() - 5);
        } else if (id == :solves) {
            _c.addRandomSolves(100);
            setSubLabel(:solves, DevTools.solves(_c));
            WatchUi.requestUpdate();
            return;
        } else {
            return;
        }
        setSubLabel(:usage, DevTools.usage(_c));
        setSubLabel(:cycle, pool.cycle().toString());
        WatchUi.requestUpdate();
    }

    private function setSubLabel(id as Symbol, text as String) as Void {
        var index = _menu.findItemById(id);
        if (index >= 0) {
            var item = _menu.getItem(index);
            if (item != null) {
                item.setSubLabel(text);
            }
        }
    }
}
