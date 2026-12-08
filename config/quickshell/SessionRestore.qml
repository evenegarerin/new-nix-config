import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.Bar

Scope {
  id: root

  property bool restoring: false

  IpcHandler {
    target: "sessionRestore"

    function setRestoring(value: bool): void {
      root.restoring = value;
    }
  }

  Timer {
    running: root.restoring
    interval: 120000
    onTriggered: root.restoring = false
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      readonly property bool focused: Hyprland.focusedMonitor === Hyprland.monitorFor(modelData)

      screen: modelData
      visible: root.restoring
      color: Qt.rgba(0, 0, 0, 0.6)
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      WlrLayershell.namespace: "session-restore-overlay"

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
      }

      Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => event.accepted = true
      }

      Text {
        anchors.centerIn: parent
        text: "Restoring session…"
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 20
        font.bold: true
      }
    }
  }
}
