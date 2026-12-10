import QtQuick
import ".." as Shell

MouseArea {
  id: grip
  required property Item card
  required property point windowPosition
  property point offset
  property point dragPosition
  signal dropped(point position)
  preventStealing: true
  cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
  Accessible.name: "Drag Pomodoro timer"

  function updatePosition(event) {
    const pointer = mapToGlobal(event.x, event.y);
    if (!dragging && Math.hypot(pointer.x - origin.x, pointer.y - origin.y) < Qt.styleHints.startDragDistance) return;
    dragPosition = Qt.point(pointer.x - offset.x, pointer.y - offset.y);
    dragging = true;
  }
  property bool dragging: false
  property point origin
  onPressed: event => {
    const pointer = mapToGlobal(event.x, event.y);
    origin = pointer;
    offset = Qt.point(pointer.x - windowPosition.x, pointer.y - windowPosition.y);
  }
  onPositionChanged: event => { if (pressed) updatePosition(event); }
  onReleased: event => {
    updatePosition(event);
    if (dragging) dropped(windowPosition);
    dragging = false;
  }
  onCanceled: dragging = false

  Grid {
    anchors.centerIn: parent
    columns: 2; spacing: 3
    Repeater {
      model: 6
      Rectangle { width: 3; height: 3; radius: 1.5; color: Shell.Theme.sidebarForeground; opacity: 0.7 }
    }
  }
}
