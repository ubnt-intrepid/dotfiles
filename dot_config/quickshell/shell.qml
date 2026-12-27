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
    // トピック A: トップバー (waybar を置換)
    //   sway IPC 追随の共有状態 (SwayInfo) は singleton のため Bar から直接参照
    Bar {}

    // トピック B: 通知ポップアップ (dunst を置換)
    Notifications {}

    // トピック C: アプリランチャー (rofi を置換)
    //   $mod+d の tick イベント (swaymsg -t send_tick) で開閉をトグル
    Launcher {}
}
