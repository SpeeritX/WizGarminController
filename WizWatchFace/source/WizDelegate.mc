import Toybox.Lang;
import Toybox.Communications;
import Toybox.WatchUi;
import Toybox.System;

class WizDelegate extends WatchUi.BehaviorDelegate {
    var _view;
    var _lastDragY;
    var _isDragging;

    function initialize(view as WizView) {
        BehaviorDelegate.initialize();
        _view = view;
        _lastDragY = null;
        _isDragging = false;
    }

    function onButton1() as Boolean {
        return onSelect();
    }

    function onNextPage() as Boolean {
        _view.moveFocus(1);
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.moveFocus(-1);
        WatchUi.requestUpdate();
        return true;
    }

    function onSelect() as Boolean {
        var action = _view.getFocusedActionLabel();
        var index = _view.getActionIndexForFocus();
        if (index == 0 || index == 1) {
            _view.setFeedback("Sending...");
            Communications.transmit(
                { "type" => "power", "value" => (index == 0) },
                null,
                new WizSendListener(_view)
            );
            WatchUi.requestUpdate();
        }
        return true;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        var coordinates = dragEvent.getCoordinates();
        var dragY = coordinates[1];
        var dragType = dragEvent.getType();

        if (dragType == WatchUi.DRAG_TYPE_START) {
            _lastDragY = dragY;
            _isDragging = true;
            return true;
        }

        if (dragType == WatchUi.DRAG_TYPE_CONTINUE && _isDragging) {
            _view.scrollBy(_lastDragY - dragY);
            _lastDragY = dragY;
            WatchUi.requestUpdate();
            return true;
        }

        if (dragType == WatchUi.DRAG_TYPE_STOP) {
            _lastDragY = null;
            _isDragging = false;
            return true;
        }

        return false;
    }

    function onMenu() as Boolean {
        WatchUi.pushView(new Rez.Menus.MainMenu(), new WizMenuDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

}

class WizSendListener extends Communications.ConnectionListener {
    var _view;
    function initialize(view) {
        ConnectionListener.initialize();
        _view = view;
    }
    function onComplete() as Void {
        _view.markSent();
        WatchUi.requestUpdate();
    }
    function onError() as Void {
        _view.setFeedback("Phone unavailable");
        WatchUi.requestUpdate();
    }
}
