import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// waybar: tray, icon-size 14, spacing 10
RowLayout {
  spacing: 10

  readonly property var menuOnlyIds: ["udiskie", "nm-applet"]

  // keep the slab from reserving a gap when nothing is in the tray
  visible: SystemTray.items.values.length > 0

  Repeater {
    model: SystemTray.items

    Item {
      required property var modelData

      implicitWidth: trayIcon.implicitWidth
      implicitHeight: trayIcon.implicitHeight
      // SNI "passive" items are the ones waybar hides.
      visible: modelData.status !== SystemTrayItem.Passive
      Layout.alignment: Qt.AlignVCenter

      // the real icon, kept hidden: MultiEffect draws it instead
      IconImage {
        id: trayIcon

        source: modelData.icon
        implicitSize: 14
        visible: false
      }

      // black and white: drop all color, keep luminance
      MultiEffect {
        anchors.fill: trayIcon
        source: trayIcon
        saturation: -1.0
        brightness: Theme.trayBrightness
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        function showMenu(mouse) {
          const win = QsWindow.window;
          const p = mapToItem(win.contentItem, mouse.x, mouse.y);
          modelData.display(win, p.x, p.y);
        }

        onClicked: mouse => {
          if (mouse.button === Qt.MiddleButton)
            modelData.secondaryActivate();
          else if (mouse.button === Qt.RightButton || modelData.onlyMenu || (modelData.hasMenu && menuOnlyIds.includes(modelData.id)))
            showMenu(mouse);
          else
            modelData.activate();
        }

        onWheel: wheel => modelData.scroll(wheel.angleDelta.y / 120, false)
      }
    }
  }
}
