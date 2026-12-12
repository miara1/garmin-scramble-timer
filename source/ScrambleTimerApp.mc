import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class ScrambleTimerApp extends Application.AppBase {

    private var _controller as Controller? = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        Math.srand(Time.now().value() + System.getTimer());
    }

    function onStop(state as Dictionary?) as Void {
        var controller = _controller;
        if (controller != null) {
            controller.shutdown();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var controller = new Controller();
        _controller = controller;
        return [new MainView(controller), new MainDelegate(controller)];
    }
}
