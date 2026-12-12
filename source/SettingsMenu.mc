import Toybox.Lang;
import Toybox.WatchUi;

// Menu ustawień: przytrzymanie dolnego przycisku albo przesunięcie palcem w dół.
module SettingsMenu {

    function push(controller as Controller) as Void {
        var menu = new WatchUi.Menu2({:title => Rez.Strings.Settings});
        menu.addItem(new WatchUi.ToggleMenuItem(Rez.Strings.TimerMode,
            {:enabled => Rez.Strings.TimerOn, :disabled => Rez.Strings.TimerOff},
            :timer, Settings.timerEnabled(), null));
        menu.addItem(new WatchUi.ToggleMenuItem(Rez.Strings.Inspection, null,
            :inspection, Settings.inspectionEnabled(), null));
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.ClearSolves, null, :clear, null));
        addDevTools(menu);
        WatchUi.pushView(menu, new SettingsDelegate(controller), WatchUi.SLIDE_UP);
    }

    (:debug)
    function addDevTools(menu as WatchUi.Menu2) as Void {
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.DevTools, null, :dev, null));
    }

    (:release)
    function addDevTools(menu as WatchUi.Menu2) as Void {
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {

    private var _c as Controller;

    function initialize(controller as Controller) {
        Menu2InputDelegate.initialize();
        _c = controller;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :timer) {
            Settings.setTimerEnabled((item as WatchUi.ToggleMenuItem).isEnabled());
            _c.reloadSettings();
        } else if (id == :inspection) {
            Settings.setInspectionEnabled((item as WatchUi.ToggleMenuItem).isEnabled());
            _c.reloadSettings();
        } else if (id == :clear) {
            WatchUi.pushView(new WatchUi.Confirmation(WatchUi.loadResource(Rez.Strings.ClearSolvesConfirm) as String),
                new ConfirmDelegate(_c.method(:clearSolves)), WatchUi.SLIDE_IMMEDIATE);
        } else if (id == :dev) {
            openDevTools();
        }
    }

    (:debug)
    private function openDevTools() as Void {
        DevTools.push(_c);
    }

    (:release)
    private function openDevTools() as Void {
    }
}
