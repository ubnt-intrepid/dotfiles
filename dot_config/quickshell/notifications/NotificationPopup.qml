// 通知ポップアップ 1 件分の表示 (Notifications.qml のデリゲート)
//
// 見た目は distro の /etc/xdg/dunst/dunstrc に準拠:
//   幅 360 / padding 12x14 / radius 10 / 枠 2px / Moralerspace Argon HW 13px
//   low:      背景 #242936f2 文字 #707a8c 枠 #3d445c
//   normal:   背景 #242936f2 文字 #cccac2 枠 #ffcc66
//   critical: 背景 #2e2430f2 文字 #f07171 枠 #f07171
// 配色の値は Theme.qml に集約 (対応は Theme の各プロパティのコメント参照)。
//
// 本文クリックで閉じる / アクションボタン / リンクは xdg-open。
// hints.value があればプログレスバー (0-1 または 0-100)。
//
// NOTE: デリゲートは通知の到着・消失のたびに再生成される (表示順を逆順に
//       するため配列を作り直す) ため、タイマーは残り時間の再計算で復帰する。
//       到着時刻は通知オブジェクトと Notifications の arrivalTimes に保持する。
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../services"

Rectangle {
    id: popup

    required property var modelData

    // 通知の到着時刻 (id → ms)。残り時間の再計算に使う (ヘッダの NOTE)
    required property var arrivalTimes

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
    readonly property int remainingMs: {
        if (popup.n.arrivalTime === undefined)
            popup.n.arrivalTime = popup.arrivalTimes[popup.n.id] ?? Date.now();
        return Math.max(500, popup.timeoutMs - (Date.now() - popup.n.arrivalTime));
    }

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
            delete popup.arrivalTimes[popup.n.id];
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
