// バッテリー表示 (waybar battery 互換: 警告色 / アイコン遷移)
import QtQuick
import Quickshell.Services.UPower
import "../services"

Rectangle {
    id: root

    readonly property var batt: UPower.displayDevice
    readonly property bool available: batt !== null && batt !== undefined
    readonly property int pct: available ? Math.round((batt.percentage || 0) * 100) : 0
    readonly property color tint: pct <= 15 ? Theme.urgent : pct <= 30 ? Theme.warn : Theme.fg
    readonly property string glyph: !available ? "\uf1e6"
        : batt.state === UPowerDeviceState.Charging ? "\uf0e7"
        : batt.state === UPowerDeviceState.FullyCharged || batt.state === UPowerDeviceState.PendingCharge ? "\uf1e6"
        : pct > 85 ? "\uf240" : pct > 60 ? "\uf241" : pct > 35 ? "\uf242" : pct > 10 ? "\uf243" : "\uf244"

    visible: available
    implicitWidth: battRow.implicitWidth + Theme.pillHPadding
    implicitHeight: Theme.pillHeight
    radius: Theme.pillRadius
    color: "transparent"

    Row {
        id: battRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.glyph
            color: root.tint
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize
        }

        Text {
            text: root.pct + "%"
            color: root.tint
            font.family: Theme.fontMain
            font.pixelSize: Theme.fontSize
        }
    }
}
