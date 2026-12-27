// トレイ表示 (waybar tray 相当: icon-size 18 / spacing 8)
//
// 左クリック: activate / 右クリック: DBusMenu 表示 (waybar と同じ挙動)。
// メニューを持たないアイコンは右クリックで secondaryActivate。
import QtQuick
import Quickshell.Services.SystemTray

Item {
    id: root

    // DBusMenu 表示 (display) には表示先ウィンドウの参照が要るため
    // Bar から渡される
    required property var barWindow

    implicitWidth: trayRow.implicitWidth
    implicitHeight: trayRow.implicitHeight

    Row {
        id: trayRow
        spacing: 8

        Repeater {
            model: SystemTray.items.values

            Image {
                id: trayIcon
                required property var modelData
                readonly property var item: modelData

                width: 18
                height: 18
                source: item.icon
                sourceSize.width: 18
                sourceSize.height: 18

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            if (trayIcon.item.hasMenu) {
                                const p = trayIcon.mapToItem(null, trayIcon.width / 2, trayIcon.height)
                                trayIcon.item.display(root.barWindow, p.x, p.y)
                            } else {
                                trayIcon.item.secondaryActivate()
                            }
                        } else {
                            trayIcon.item.activate()
                        }
                    }
                }
            }
        }
    }
}
