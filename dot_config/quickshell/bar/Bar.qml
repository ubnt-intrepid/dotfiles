// トップバー (waybar の最小構成を quickshell で再現)
//
// left:  ワークスペース (Workspaces) / ウィンドウタイトル (WindowTitle) /
//       バインディングモード (BindingMode)
// right: トレイ (Tray) / 音量 (Volume) / バッテリー (Battery) / 時計 (Clock)
//
// このファイルはモニターごとのウィンドウ生成とモジュールの配置のみを担い、
// 各モジュールの実装はこのディレクトリの個別ファイル、配色・フォント・
// ピル型の寸法は Theme.qml に集約している。
// 見た目は /etc/xdg/waybar/style.css (distro default) に準拠。
//
// NOTE: QtQuick.Layout は quickshell 同梱の QML モジュールに含まれないため
// アンカー配置で組んでいる (Row + anchors)
import QtQuick
import Quickshell
import "../services"

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bar

        // Variants から画面が割り当てられる (0.2 は宣言が必要 — コンテキスト注入されない)
        property var modelData
        screen: modelData
        anchors {
            left: true
            right: true
            top: true
        }
        exclusionMode: ExclusionMode.Auto // アンカーから exclusive zone を自動計算 (Normal は exclusiveZone 値を直接使う=0)
        aboveWindows: true
        implicitHeight: 34

        Rectangle {
            anchors.fill: parent
            color: Theme.bgBar // rgba(36,41,54,0.92)

            // --- left: ワークスペース / タイトル / モード ---
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Workspaces {
                    screenName: bar.modelData.name
                    anchors.verticalCenter: parent.verticalCenter
                }

                WindowTitle {
                    screenName: bar.modelData.name
                    anchors.verticalCenter: parent.verticalCenter
                }

                BindingMode {
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // --- right: トレイ / 音量 / バッテリー / 時計 ---
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Tray {
                    barWindow: bar
                    anchors.verticalCenter: parent.verticalCenter
                }

                Volume {
                    anchors.verticalCenter: parent.verticalCenter
                }

                Battery {
                    anchors.verticalCenter: parent.verticalCenter
                }

                Clock {
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
