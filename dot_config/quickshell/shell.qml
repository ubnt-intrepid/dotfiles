// quickshell 共通基盤 (最小構成)
//
// 起動: sway から exec (~/.config/sway/config.d/95-autostart-quickshell.conf)
// 再起動: swaymsg exec quickshell (手動)
//
// 現状は動作検証用の時計パネルのみ。今後のトピック (バー・通知・ランチャー等) は
// components/ に切り出し、このファイルは集約点として保つ。
import QtQuick
import Quickshell

ShellRoot {
    // === 動作検証用パネル (トピック A で本格的なバーに置き換える) ===
    PanelWindow {
        // 画面下端に配置 (上端は waybar が使用中)
        anchors {
            left: true
            right: true
            bottom: true
        }

        // 通常のバーと同様に exclusive zone を確保する
        exclusionMode: ExclusionMode.Normal

        implicitHeight: 28

        Rectangle {
            anchors.fill: parent
            // sway 20-appearance.conf の配色 (背景 #242936) に合わせる
            color: "#f0242936"
        }

        Text {
            anchors.centerIn: parent
            // sway 20-appearance.conf のフォントに合わせる
            font.family: "Moralerspace Argon HW"
            font.pixelSize: 14
            color: "#cccac2"
            text: Qt.formatDateTime(clock.date, "yyyy-MM-dd (ddd) HH:mm:ss")
        }

        SystemClock {
            id: clock
            precision: SystemClock.Seconds
        }
    }
}
