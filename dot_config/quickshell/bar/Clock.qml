// 時計表示 (waybar clock 互換: {:%H:%M})
import QtQuick
import Quickshell
import "../services"

Rectangle {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    implicitWidth: clockText.width + Theme.pillHPadding
    implicitHeight: Theme.pillHeight
    radius: Theme.pillRadius
    color: Theme.bgPill

    Text {
        id: clockText
        anchors.centerIn: parent
        text: Qt.formatTime(clock.date, "hh:mm")
        color: Theme.accent
        font.family: Theme.fontMain
        font.pixelSize: Theme.fontSize
    }
}
