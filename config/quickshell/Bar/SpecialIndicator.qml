import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

BarText {
  id: root

  property string workspaceName: "special:utils"

  readonly property var workspace: Hyprland.workspaces.values.find(w => w.name === root.workspaceName) ?? null
  readonly property int count: workspace ? workspace.toplevels.values.length : 0

  property real leftPadding: 10

  text: count > 0 ? count.toString() : ""
  color: Theme.fg
  font.pixelSize: Math.round(Theme.fontSize * 0.9)
  Layout.leftMargin: leftPadding
}
