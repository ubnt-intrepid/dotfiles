// 通知ポップアップ
//
// サーバ (org.freedesktop.Notifications の受領)・表示上限・ポップアップを
// 並べるウィンドウを担う。1 件分の表示は NotificationPopup.qml。
//
// - タイムアウトは通知側の指定を優先、無指定は 5 秒 (low は dunst と同じ
//   4 秒ではなく 5 秒になる簡略化あり)。critical は自動期限なし
// - resident 通知はアクション実行まで保持
// - 履歴: trackedNotifications に常時記録する (通知センターは後から追加できる)
// - inline reply は非対応 (キーボードフォーカスが必要)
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
        // inlineReply / actionIcons / persistence は非対応

        onNotification: n => {
            n.tracked = true;
            if (n.arrivalTime === undefined)
                n.arrivalTime = Date.now();
            root.arrivalTimes[n.id] = n.arrivalTime;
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

                NotificationPopup {
                    arrivalTimes: root.arrivalTimes
                }
            }
        }
    }
}
