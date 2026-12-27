// 通知ポップアップ (dunst を置換)
//
// 見た目・配置は distro の /etc/xdg/dunst/dunstrc を移植:
//   右上 / offset 12x48 (34px バーの下) / 幅 360 / 最大 4 件 / 間隔 8
//   padding 12x14 / radius 10 / 枠 2px / Moralerspace Argon HW 13px
//   low:      背景 #242936f2 文字 #707a8c 枠 #3d445c
//   normal:   背景 #242936f2 文字 #cccac2 枠 #ffcc66
//   critical: 背景 #2e2430f2 文字 #f07171 枠 #f07171
//
// 配色の値は Theme.qml に集約している (上記の対応は Theme の各プロパティの
// コメントを参照)。
//
// - タイムアウトは通知側の指定を優先、無指定は 5 秒 (low は dunst と同じ
//   4 秒ではなく 5 秒になる簡略化あり)。critical は自動期限なし
// - resident 通知はアクション実行まで保持
// - 本文クリックで閉じる / アクションボタン / リンクは xdg-open
// - hints.value があればプログレスバー (0-1 または 0-100)
// - 履歴: trackedNotifications に常時記録するが v1 では UI を持たない
//   (通知センターは後から追加できる)
// - inline reply は v1 対象外 (キーボードフォーカスが必要)
//
// 表示モニタは eDP-1 優先で固定 (dunst monitor=0 相当)。
// 新しい通知は上に積まれる (dunst と同じ)。
//
// NOTE: dunst は dbus 起動 (Type=dbus) のため手動 mask での停止を前提とする
//       (org.freedesktop.Notifications を quickshell 側が取得する)
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Scope {
    id: root

    // dunstrc: notification_limit = 4
    readonly property int maxVisible: 4

    // 通知の到着時刻 (id → ms)。表示順を逆順にするとデリゲートが毎回再生成され
    // タイマーがリセットされるため、残り時間の計算に使う
    property var arrivalTimes: ({})

    // 表示先: eDP-1 優先、なければ第 1 スクリーン (dunst monitor=0 相当)
    readonly property var targetScreen: Quickshell.screens.find(s => s.name === "eDP-1") ?? Quickshell.screens[0] ?? null

    NotificationServer {
        id: server

        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        // inlineReply / actionIcons / persistence は v1 非対応

        onNotification: n => {
            n.tracked = true;
            root.arrivalTimes[n.id] = Date.now();
        }
    }

    // 上限管理 (dunst notification_limit)。onNotification の時点では values への
    // 追加が反映されておらず、trackedNotifications プロパティ自体は不変のため、
    // モデル (ObjectModel) の valuesChanged で判定する
    Connections {
        target: server.trackedNotifications

        function onValuesChanged(): void {
            const list = server.trackedNotifications.values;
            if (list.length > root.maxVisible)
                list[0].dismiss();
        }
    }

    PanelWindow {
        screen: root.targetScreen

        anchors {
            top: true
            right: true
        }
        margins {
            top: 48 // dunstrc offset 12x48 (34px バーの下 14px)
            right: 12
        }
        exclusionMode: ExclusionMode.Ignore // 画面スペースを確保しない
        aboveWindows: true

        visible: server.trackedNotifications.values.length > 0
        implicitWidth: 360
        implicitHeight: popupColumn.implicitHeight

        Column {
            id: popupColumn
            anchors.top: parent.top
            anchors.right: parent.right
            spacing: 8 // dunstrc gap_size

            Repeater {
                // 最新を上に積む (dunst と同じ)。配列を作り直すためデリゲートは
                // 通知の到着・消失のたびに再生成される (タイマーは残り時間で再計算)
                model: server.trackedNotifications.values.slice().reverse()

                Rectangle {
                    id: popup

                    required property var modelData
                    readonly property var n: modelData


                    // --- 緊急度別の配色 (dunstrc 準拠) ---
                    readonly property color bgColor: n.urgency === NotificationUrgency.Critical ? Theme.bgCritical : Theme.bgPanel
                    readonly property color fgColor: n.urgency === NotificationUrgency.Critical ? Theme.urgent : n.urgency === NotificationUrgency.Low ? Theme.fgDim : Theme.fg
                    readonly property color frameColor: n.urgency === NotificationUrgency.Critical ? Theme.urgent : n.urgency === NotificationUrgency.Low ? Theme.frame : Theme.accent

                    // アイコン解決: 通知画像 (hints) > 画像パス指定 > アイコン名
                    readonly property string iconSource: {
                        if (n.image !== "")
                            return n.image;
                        const icon = n.appIcon;
                        if (icon.startsWith("/") || icon.startsWith("file://"))
                            return icon;
                        return icon !== "" ? Quickshell.iconPath(icon) : "";
                    }

                    // hints.value は 0-1 または 0-100
                    readonly property real progress: {
                        const v = n.hints["value"];
                        if (v === undefined)
                            return NaN;
                        return v <= 1 ? v : v / 100;
                    }

                    // 自動期限: critical は無期限 (dunst timeout=0)、
                    // resident はアクション実行まで保持。expireTimeout=0 は無期限の意
                    readonly property bool autoExpire: n.urgency !== NotificationUrgency.Critical && !n.resident && n.expireTimeout !== 0
                    readonly property int timeoutMs: n.expireTimeout > 0 ? n.expireTimeout : 5000
                    // デリゲート再生成でタイマーがリセットされるため、経過分を差し引く
                    readonly property int remainingMs: Math.max(500, popup.timeoutMs - (Date.now() - (root.arrivalTimes[popup.n.id] ?? Date.now())))

                    implicitWidth: 360
                    implicitHeight: content.implicitHeight + 24 // 縦 padding 12x2
                    radius: 10
                    color: bgColor
                    border.color: frameColor
                    border.width: 2

                    Timer {
                        running: popup.autoExpire
                        interval: popup.remainingMs
                        onTriggered: popup.n.expire()
                    }

                    // 閉じられたら tracked から外す (= モデルから消える)。
                    // NOTE: untrack 自体が closed(Dismissed) を再度発火させるため、
                    // tracked === true を確認しないと無限ループになる
                    Connections {
                        target: popup.n

                        function onClosed(reason): void {
                            if (popup.n.tracked)
                                popup.n.tracked = false;
                            delete root.arrivalTimes[popup.n.id];
                        }
                    }

                    // 本文クリックで閉じる (dunst の既定挙動)
                    MouseArea {
                        anchors.fill: parent
                        onClicked: popup.n.dismiss()
                    }

                    // --- 内容: アイコン (左 48px) + テキスト列 ---
                    Item {
                        id: content
                        anchors.fill: parent
                        anchors.leftMargin: 14 // horizontal_padding
                        anchors.rightMargin: 14
                        anchors.topMargin: 12 // padding
                        anchors.bottomMargin: 12
                        // MouseArea より後ろに宣言 = 上に描画され、
                        // リンクやボタンがクリックを奪える

                        // NOTE: Item は anchored children から implicitHeight を
                        // 計算しないため明示する (下の Column とアイコンの高い方)
                        implicitHeight: Math.max(textCol.implicitHeight, icon.visible ? icon.height : 0)

                        Image {
                            id: icon
                            visible: popup.iconSource !== ""
                            source: popup.iconSource
                            width: 48
                            height: 48
                            fillMode: Image.PreserveAspectFit
                            sourceSize.width: 48
                            sourceSize.height: 48
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            id: textCol
                            spacing: 4
                            anchors.left: icon.visible ? icon.right : parent.left
                            anchors.leftMargin: icon.visible ? 12 : 0 // text_icon_padding
                            anchors.right: parent.right

                            // 要約 (dunstrc format: <b>%s</b>)
                            Text {
                                width: parent.width
                                text: popup.n.summary
                                color: popup.fgColor
                                font.family: Theme.fontMain
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                                wrapMode: Text.Wrap
                            }

                            // 本文 (マークアップ対応・リンクは xdg-open)
                            Text {
                                width: parent.width
                                visible: popup.n.body !== ""
                                text: popup.n.body
                                textFormat: Text.RichText
                                color: popup.fgColor
                                font.family: Theme.fontMain
                                font.pixelSize: Theme.fontSize
                                wrapMode: Text.Wrap
                                onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
                            }

                            // プログレスバー (dunstrc: 高さ 8 / 枠 1 / radius 4)
                            Rectangle {
                                visible: !isNaN(popup.progress)
                                width: parent.width
                                height: 8
                                radius: 4
                                color: "transparent"
                                border.color: popup.frameColor
                                border.width: 1

                                Rectangle {
                                    width: Math.max(0, Math.min(1, popup.progress)) * (parent.width - 2)
                                    height: parent.height - 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 1
                                    radius: 3
                                    color: popup.fgColor
                                }
                            }

                            // アクションボタン
                            Row {
                                spacing: 8
                                visible: popup.n.actions.length > 0

                                Repeater {
                                    model: popup.n.actions

                                    Rectangle {
                                        id: actionBtn

                                        required property var modelData
                                        readonly property var action: modelData

                                        // ピルと同じ余白・角丸、高さのみ 24 (dunst 準拠)
                                        implicitWidth: actionText.width + Theme.pillHPadding
                                        implicitHeight: 24
                                        radius: Theme.pillRadius
                                        color: actionMouse.containsMouse ? Theme.hoverSubtle : "transparent"
                                        border.color: popup.frameColor
                                        border.width: 1

                                        Text {
                                            id: actionText
                                            anchors.centerIn: parent
                                            text: actionBtn.action.text
                                            color: popup.fgColor
                                            font.family: Theme.fontMain
                                            font.pixelSize: Theme.fontSize
                                        }

                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: {
                                                actionBtn.action.invoke();
                                                if (!popup.n.resident)
                                                    popup.n.dismiss();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
