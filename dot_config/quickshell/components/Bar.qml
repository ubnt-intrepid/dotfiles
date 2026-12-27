// トップバー (waybar の最小構成を quickshell で再現)
//
// left:  ワークスペース (Quickshell.I3) / ウィンドウタイトル・バインディングモード (SwayInfo)
// right: トレイ (SystemTray) / 音量 (Pipewire) / バッテリー (UPower) / 時計 (SystemClock)
//
// 見た目は /etc/xdg/waybar/style.css (distro default) に準拠。
// 配色・フォント・ピル型の寸法の値は Theme.qml に集約している。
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
            color: Theme.bgBar // rgba(36,41,54,0.92)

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
                    color: Theme.fg
                    font.family: Theme.fontMain
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }

                // バインディングモード (waybar sway/mode 相当: default では非表示)
                Rectangle {
                    visible: !!root.sway && root.sway.bindingMode !== "default" && root.sway.bindingMode !== ""
                    implicitWidth: modeText.width + Theme.pillHPadding
                    implicitHeight: Theme.pillHeight
                    radius: Theme.pillRadius
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: modeText
                        anchors.centerIn: parent
                        text: root.sway ? root.sway.bindingMode : ""
                        color: Theme.fgOnAccent
                        font.family: Theme.fontMain
                        font.pixelSize: Theme.fontSize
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

                    implicitWidth: volRow.implicitWidth + Theme.pillHPadding
                    implicitHeight: Theme.pillHeight
                    radius: Theme.pillRadius
                    color: volMouse.containsMouse ? Theme.bgPillHover : "transparent"

                    Row {
                        id: volRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: volPill.muted ? "\uf026" : volPill.vol > 0.5 ? "\uf028" : "\uf027"
                            color: Theme.fg
                            font.family: Theme.fontIcon
                            font.pixelSize: Theme.fontSize
                        }

                        Text {
                            text: Math.round(volPill.vol * 100) + "%"
                            color: volPill.muted ? Theme.fgDim : Theme.fg
                            font.family: Theme.fontMain
                            font.pixelSize: Theme.fontSize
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
                    readonly property color tint: pct <= 15 ? Theme.urgent : pct <= 30 ? Theme.warn : Theme.fg
                    readonly property string glyph: batt.state === UPowerDeviceState.Charging ? "\uf0e7"
                        : batt.state === UPowerDeviceState.FullyCharged || batt.state === UPowerDeviceState.PendingCharge ? "\uf1e6"
                        : pct > 85 ? "\uf240" : pct > 60 ? "\uf241" : pct > 35 ? "\uf242" : pct > 10 ? "\uf243" : "\uf244"

                    implicitWidth: battRow.implicitWidth + Theme.pillHPadding
                    implicitHeight: Theme.pillHeight
                    radius: Theme.pillRadius
                    color: "transparent"

                    Row {
                        id: battRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: battPill.glyph
                            color: battPill.tint
                            font.family: Theme.fontIcon
                            font.pixelSize: Theme.fontSize
                        }

                        Text {
                            text: battPill.pct + "%"
                            color: battPill.tint
                            font.family: Theme.fontMain
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }

                // 時計 (waybar clock 互換: {:%H:%M})
                Rectangle {
                    id: clockPill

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
            }
        }

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }
    }
}
