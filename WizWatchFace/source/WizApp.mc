import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class WizApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
    }

    function onPhoneMessage(message as Communications.PhoneAppMessage) as Void {
        if (_view != null) {
            _view.receiveResult(message.data);
            WatchUi.requestUpdate();
        }
    }

    var _view;

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new WizView();
        _view = view;
        return [ view, new WizDelegate(view) ];
    }

    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        return [ new WizGlanceView() ];
    }

}

function getApp() as WizApp {
    return Application.getApp() as WizApp;
}
