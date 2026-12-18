import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WizUiMetrics {
    var screenPadding;
    var titleHeight;
    var listTopPadding;
    var tileHeight;
    var tileGap;
    var tilePadding;
    var roomHeaderHeight;
    var buttonGap;
    var buttonHeight;

    function initialize() {
        screenPadding = 40;
        titleHeight = 100;
        listTopPadding = 4;
        tileHeight = 170;
        tileGap = 10;
        tilePadding = 10;
        roomHeaderHeight = 36;
        buttonGap = 5;
        buttonHeight = 48;
    }
}

class WizRoom {
    var name;
    var status;

    function initialize(roomName as String, roomStatus as String) {
        name = roomName;
        status = roomStatus;
    }
}

class WizActionButton {
    var label;

    function initialize(actionLabel as String) {
        label = actionLabel;
    }

    function draw(dc as Dc, x as Number, y as Number, width as Number, height as Number, focused as Boolean) as Void {
        var fillColor = focused ? Graphics.COLOR_BLUE : Graphics.COLOR_BLACK;
        var borderColor = focused ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;

        dc.setColor(fillColor, Graphics.COLOR_DK_GRAY);
        dc.fillRectangle(x, y, width, height);

        dc.setColor(borderColor, Graphics.COLOR_DK_GRAY);
        dc.drawRectangle(x, y, width, height);

        dc.setColor(Graphics.COLOR_WHITE, fillColor);
        dc.drawText(
            x + (width / 2),
            y + ((height - 30) / 2),
            Graphics.FONT_XTINY,
            label,
            Graphics.TEXT_JUSTIFY_CENTER
        );
    }
}

class WizRoomTile {
    var room;
    var actions;
    var metrics;

    function initialize(roomModel, actionButtons, uiMetrics) {
        room = roomModel;
        actions = actionButtons;
        metrics = uiMetrics;
    }

    function draw(dc as Dc, x as Number, y as Number, width as Number, focusActionIndex as Number) as Void {
        var isOn = room.status == "On";

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_BLACK);
        dc.fillRectangle(x, y, width, metrics.tileHeight);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawRectangle(x, y, width, metrics.tileHeight);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_DK_GRAY);
        dc.drawText(
            x + metrics.tilePadding,
            y + 7,
            Graphics.FONT_XTINY,
            room.name,
            Graphics.TEXT_JUSTIFY_LEFT
        );

        dc.setColor(isOn ? Graphics.COLOR_GREEN : Graphics.COLOR_RED, Graphics.COLOR_DK_GRAY);
        dc.drawText(
            x + width - metrics.tilePadding,
            y + 7,
            Graphics.FONT_XTINY,
            room.status,
            Graphics.TEXT_JUSTIFY_RIGHT
        );

        drawActions(dc, x, y, width, focusActionIndex);
    }

    function drawActions(dc as Dc, x as Number, y as Number, width as Number, focusActionIndex as Number) as Void {
        var buttonAreaX = x + metrics.tilePadding;
        var buttonAreaY = y + metrics.roomHeaderHeight + metrics.tilePadding;
        var buttonWidth = ((width - (metrics.tilePadding * 2) - metrics.buttonGap) / 2).toNumber();

        for (var actionIndex = 0; actionIndex < actions.size(); actionIndex++) {
            var col = actionIndex % 2;
            var row = actionIndex < 2 ? 0 : 1;
            var buttonX = buttonAreaX + (col * (buttonWidth + metrics.buttonGap));
            var buttonY = buttonAreaY + (row * (metrics.buttonHeight + metrics.buttonGap));

            actions[actionIndex].draw(
                dc,
                buttonX,
                buttonY,
                buttonWidth,
                metrics.buttonHeight,
                actionIndex == focusActionIndex
            );
        }
    }
}

class WizView extends WatchUi.View {
    var _feedback;
    var _focusIndex;
    var _scrollOffset;
    var _followFocus;
    var _metrics;
    var _rooms;
    var _actions;
    var _tiles;

    function initialize() {
        View.initialize();
        _feedback = "";
        _focusIndex = 0;
        _scrollOffset = 0;
        _followFocus = true;
        _metrics = new WizUiMetrics();
        _rooms = [
            new WizRoom("SELECTED BULB", "—")
        ];
        _actions = [
            new WizActionButton("On"),
            new WizActionButton("Off")
        ];
        _tiles = [];

        for (var roomIndex = 0; roomIndex < _rooms.size(); roomIndex++) {
            _tiles.add(new WizRoomTile(_rooms[roomIndex], _actions, _metrics));
        }
    }

    function setFeedback(value as String) as Void {
        _feedback = value;
        _scrollOffset = 0;
        _followFocus = false;
    }

    function markSent() as Void {
        if (_feedback.equals("Sending...")) {
            _feedback = "Waiting for bulb";
        }
    }

    function receiveResult(data) as Void {
        // The mobile SDK may deliver a batch of messages.
        if (data instanceof Lang.Array) {
            for (var i = 0; i < data.size(); i++) {
                receiveResult(data[i]);
            }
            return;
        }
        if (data instanceof Lang.Dictionary && data["type"] == "power") {
            _scrollOffset = 0;
            _followFocus = false;
            if (data["ok"] == true) {
                _feedback = data["state"] == true ? "Bulb On" : "Bulb Off";
                _rooms[0].status = data["state"] == true ? "On" : "Off";
            } else {
                _feedback = "Bulb unavailable";
            }
        }
    }

    function onLayout(dc as Dc) as Void {
    }

    function onShow() as Void {
    }

    function onUpdate(dc as Dc) as Void {
        if (_followFocus) {
            updateScrollOffsetForFocus(dc);
        } else {
            clampScrollOffset(dc);
        }

        drawScreen(dc);
    }

    function onHide() as Void {
    }

    function moveFocus(delta as Number) as Void {
        var actionCount = _rooms.size() * _actions.size();
        _focusIndex = (_focusIndex + delta + actionCount) % actionCount;
        _followFocus = true;
    }

    function scrollBy(delta as Number) as Void {
        _scrollOffset += delta;
        _followFocus = false;
    }

    function getFocusedActionLabel() as String {
        return getRoomNameForFocus() + " " + getActionNameForFocus();
    }

    function drawScreen(dc as Dc) as Void {
        var width = dc.getWidth();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        drawTitle(dc, width);
        drawTiles(dc, width);
    }

    function drawTitle(dc as Dc, width as Number) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            20 - _scrollOffset,
            Graphics.FONT_XTINY,
            _feedback.equals("") ? "WIZ Lights" : _feedback,
            Graphics.TEXT_JUSTIFY_CENTER
        );
    }

    function drawTiles(dc as Dc, width as Number) as Void {
        var tileWidth = width - (_metrics.screenPadding * 2);

        for (var roomIndex = 0; roomIndex < _tiles.size(); roomIndex++) {
            var tileY = getTileContentY(roomIndex) - _scrollOffset;

            if (tileY <= dc.getHeight() && tileY + _metrics.tileHeight >= 0) {
                _tiles[roomIndex].draw(
                    dc,
                    _metrics.screenPadding,
                    tileY,
                    tileWidth,
                    roomIndex == getRoomIndexForFocus() ? getActionIndexForFocus() : -1
                );
            }
        }
    }

    function updateScrollOffsetForFocus(dc as Dc) as Void {
        var viewportHeight = dc.getHeight();
        var focusedTileCenter = getTileContentY(getRoomIndexForFocus()) + (_metrics.tileHeight / 2);
        var desiredOffset = focusedTileCenter - (viewportHeight / 2);
        _scrollOffset = clampScrollValue(desiredOffset, viewportHeight);
    }

    function clampScrollOffset(dc as Dc) as Void {
        var viewportHeight = dc.getHeight();
        _scrollOffset = clampScrollValue(_scrollOffset, viewportHeight);
    }

    function clampScrollValue(scrollValue as Number, viewportHeight as Number) as Number {
        var maxOffset = getMaxScrollOffset(viewportHeight);

        if (scrollValue < 0) {
            return 0;
        }

        if (scrollValue > maxOffset) {
            return maxOffset;
        }

        return scrollValue;
    }

    function getMaxScrollOffset(viewportHeight as Number) as Number {
        var maxOffset = getScrollableContentHeight(viewportHeight) - viewportHeight;

        if (maxOffset < 0) {
            return 0;
        }

        return maxOffset;
    }

    function getTileContentY(roomIndex as Number) as Number {
        return _metrics.titleHeight + _metrics.listTopPadding + (roomIndex * (_metrics.tileHeight + _metrics.tileGap));
    }

    function getScrollableContentHeight(viewportHeight as Number) as Number {
        var tileListHeight = (_rooms.size() * _metrics.tileHeight) + ((_rooms.size() - 1) * _metrics.tileGap);
        var bottomPadding = (viewportHeight - _metrics.tileHeight) / 2;

        if (bottomPadding < 0) {
            bottomPadding = 0;
        }

        return _metrics.titleHeight + _metrics.listTopPadding + tileListHeight + bottomPadding;
    }

    function getRoomNameForFocus() as String {
        return _rooms[getRoomIndexForFocus()].name;
    }

    function getActionNameForFocus() as String {
        return _actions[getActionIndexForFocus()].label;
    }

    function getRoomIndexForFocus() as Number {
        var roomIndex = 0;
        var remainingActions = _focusIndex;
        var actionsPerRoom = _actions.size();

        while (remainingActions >= actionsPerRoom) {
            roomIndex++;
            remainingActions -= actionsPerRoom;
        }

        return roomIndex;
    }

    function getActionIndexForFocus() as Number {
        return _focusIndex % _actions.size();
    }
}
