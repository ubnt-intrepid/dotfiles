//@ pragma UseQApplication
// quickshell 共通基盤: トピックごとのコンポーネントを集約する
//
// 起動: sway から exec (~/.config/sway/config.d/95-autostart-quickshell.conf)
// 再起動: swaymsg exec quickshell (手動)
// ログ: /run/user/$UID/quickshell/by-id/<id>/log.qslog
//
// NOTE: UseQApplication はトレイ等のプラットフォームメニュー (DBusMenu) 表示に必要
import QtQuick
import Quickshell
import "components"

ShellRoot {
    // sway IPC から追随する共有状態 (ウィンドウタイトル・バインディングモード)。
    // Bar はモニターごとにインスタンスが分かれるため、ここに 1 つ置いて渡す
    SwayInfo {
        id: swayInfo
    }

    // トピック A: トップバー (waybar を置換)
    Bar {
        sway: swayInfo
    }

    // トピック B: 通知ポップアップ (dunst を置換)
    Notifications {}
}
