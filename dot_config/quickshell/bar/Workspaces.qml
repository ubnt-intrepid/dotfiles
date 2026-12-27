// ワークスペース表示 (waybar sway/workspaces 相当)
//
// このバーが載っているモニターのワークスペースのみ表示 (waybar 挙動に
// 準拠)。モニター名は Bar から screenName として渡される。
import QtQuick
import Quickshell.I3
import "../services"

Item {
    id: root

    // 表示対象のモニター名 (Bar から渡される)
    required property string screenName

    implicitWidth: wsRow.implicitWidth
    implicitHeight: wsRow.implicitHeight

    Row {
        id: wsRow
        spacing: 4

        Repeater {
            model: I3.workspaces.values.filter(ws => ws.monitor && ws.monitor.name === root.screenName)

            Rectangle {
                id: wsPill
                required property var modelData
                readonly property var ws: modelData

                implicitWidth: wsText.width + Theme.pillHPadding
                implicitHeight: Theme.pillHeight
                radius: Theme.pillRadius
                color: ws.urgent ? Theme.urgent : ws.focused ? Theme.bgPill : wsMouse.containsMouse ? Theme.bgPillHover : "transparent"

                Text {
                    id: wsText
                    anchors.centerIn: parent
                    text: wsPill.ws.name
                    color: wsPill.ws.urgent ? Theme.fgOnAccent : wsPill.ws.focused ? Theme.accent : Theme.fgDim
                    font.family: Theme.fontMain
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: wsPill.ws.activate()
                }
            }
        }
    }
}
