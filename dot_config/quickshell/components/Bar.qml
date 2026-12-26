// トップバー (waybar の最小構成を quickshell で再現)
//
// left:  ワークスペース (Quickshell.I3) / ウィンドウタイトル・バインディングモード (SwayInfo)
// right: トレイ (SystemTray) / 音量 (Pipewire) / バッテリー (UPower) / 時計 (SystemClock)
//
// 見た目は /etc/xdg/waybar/style.css (distro default) に準拠:
//   背景 rgba(36,41,54,0.92) / 文字 #cccac2 / ピル型 (radius 8, 左右 padding 10)
//   focused WS: #2d3543 + #ffcc66 / urgent: #f07171 / 時計: #2d3543 + #ffcc66
//   タイトル: 平文 (waybar sway/window: 最大 60 字) / モード: #ffcc66 + #242936 斜体 (default では非表示)
//
// NOTE: QtQuick.Layout は quickshell 同梱の QML モジュールに含まれないため
// アンカー配置で組んでいる (Row + anchors)
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray

Variants {
    id: root
    model: Quickshell.screens

    // shell.qml から渡される sway IPC 追随の共有状態
    // (Bar コンポーネントのルートはここ = Variants のため、外部からは
    //  このプロパティに代入することになる)
    property SwayInfo sway: null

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

        // Pipewire ノードのプロパティは tracker に登録しないと同期されない
        PwObjectTracker {
            objects: [Pipewire.defaultAudioSink]
        }

        Rectangle {
            anchors.fill: parent
            color: "#EB242936" // rgba(36,41,54,0.92)

            // --- left: ワークスペース ---
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    // このバーが載っているモニターのワークスペースのみ表示 (waybar 挙動に準拠)
                    model: I3.workspaces.values.filter(ws => ws.monitor && ws.monitor.name === bar.modelData.name)

                    Rectangle {
                        id: wsPill
                        required property var modelData
                        readonly property var ws: modelData

                        implicitWidth: wsText.width + 20
                        implicitHeight: 26
                        radius: 8
                        color: ws.urgent ? "#f07171" : ws.focused ? "#2d3543" : wsMouse.containsMouse ? "#cc2d3543" : "transparent"

                        Text {
                            id: wsText
                            anchors.centerIn: parent
                            text: wsPill.ws.name
                            color: wsPill.ws.urgent ? "#242936" : wsPill.ws.focused ? "#ffcc66" : "#707a8c"
                            font.family: "Moralerspace Argon HW"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: wsPill.ws.activate()
                        }
                    }
                }

                // フォーカス中ウィンドウのタイトル
                // (waybar sway/window 相当: 平文 / 最大 60 字で打ち切り / 空なら非表示。
                //  waybar の all-outputs: false (デフォルト) と同じく、フォーカス窓が
                //  載っているモニターのバーにのみ表示する — フォーカス窓は必ず
                //  フォーカス中モニター上にあるため focusedMonitor で判定できる)
                Text {
                    visible: !!root.sway
                        && root.sway.focusedTitle !== ""
                        && I3.focusedMonitor
                        && I3.focusedMonitor.name === bar.modelData.name
                    text: {
                        const t = root.sway ? root.sway.focusedTitle : "";
                        return t.length > 60 ? t.slice(0, 59) + "…" : t;
                    }
                    color: "#cccac2"
                    font.family: "Moralerspace Argon HW"
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                }

                // バインディングモード (waybar sway/mode 相当: default では非表示)
                Rectangle {
                    visible: !!root.sway && root.sway.bindingMode !== "default" && root.sway.bindingMode !== ""
                    implicitWidth: modeText.width + 20
                    implicitHeight: 26
                    radius: 8
                    color: "#ffcc66"
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: modeText
                        anchors.centerIn: parent
                        text: root.sway ? root.sway.bindingMode : ""
                        color: "#242936"
                        font.family: "Moralerspace Argon HW"
                        font.pixelSize: 13
                        font.italic: true
                    }
                }
            }

            // --- right: トレイ / 音量 / バッテリー / 時計 ---
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                // トレイ (waybar: icon-size 18 / spacing 8)
                Row {
                    spacing: 8
                    anchors.verticalCenter: parent.verticalCenter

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
                                // 左クリック: activate / 右クリック: DBusMenu 表示 (waybar と同じ挙動)
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        if (trayIcon.item.hasMenu) {
                                            const p = trayIcon.mapToItem(null, trayIcon.width / 2, trayIcon.height)
                                            trayIcon.item.display(bar, p.x, p.y)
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

                // 音量 (waybar pulseaudio 互換: {icon} {volume}% / クリックで pavucontrol)
                Rectangle {
                    id: volPill

                    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
                    readonly property real vol: audio && !isNaN(audio.volume) ? audio.volume : 0
                    readonly property bool muted: audio ? audio.muted : false

                    implicitWidth: volRow.implicitWidth + 20
                    implicitHeight: 26
                    radius: 8
                    color: volMouse.containsMouse ? "#cc2d3543" : "transparent"

                    Row {
                        id: volRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: volPill.muted ? "\uf026" : volPill.vol > 0.5 ? "\uf028" : "\uf027"
                            color: "#cccac2"
                            font.family: "Font Awesome 7 Free Solid"
                            font.pixelSize: 13
                        }

                        Text {
                            text: Math.round(volPill.vol * 100) + "%"
                            color: volPill.muted ? "#707a8c" : "#cccac2"
                            font.family: "Moralerspace Argon HW"
                            font.pixelSize: 13
                        }
                    }

                    MouseArea {
                        id: volMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Quickshell.execDetached(["pavucontrol"])
                    }
                }

                // バッテリー (waybar battery 互換: 警告色 / アイコン遷移)
                Rectangle {
                    id: battPill

                    readonly property var batt: UPower.displayDevice
                    readonly property int pct: Math.round((batt.percentage || 0) * 100)
                    readonly property color tint: pct <= 15 ? "#f07171" : pct <= 30 ? "#ffd173" : "#cccac2"
                    readonly property string glyph: batt.state === UPowerDeviceState.Charging ? "\uf0e7"
                        : batt.state === UPowerDeviceState.FullyCharged || batt.state === UPowerDeviceState.PendingCharge ? "\uf1e6"
                        : pct > 85 ? "\uf240" : pct > 60 ? "\uf241" : pct > 35 ? "\uf242" : pct > 10 ? "\uf243" : "\uf244"

                    implicitWidth: battRow.implicitWidth + 20
                    implicitHeight: 26
                    radius: 8
                    color: "transparent"

                    Row {
                        id: battRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: battPill.glyph
                            color: battPill.tint
                            font.family: "Font Awesome 7 Free Solid"
                            font.pixelSize: 13
                        }

                        Text {
                            text: battPill.pct + "%"
                            color: battPill.tint
                            font.family: "Moralerspace Argon HW"
                            font.pixelSize: 13
                        }
                    }
                }

                // 時計 (waybar clock 互換: {:%H:%M})
                Rectangle {
                    id: clockPill

                    implicitWidth: clockText.width + 20
                    implicitHeight: 26
                    radius: 8
                    color: "#2d3543"

                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        text: Qt.formatTime(clock.date, "hh:mm")
                        color: "#ffcc66"
                        font.family: "Moralerspace Argon HW"
                        font.pixelSize: 13
                    }
                }
            }
        }

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }
    }
}
