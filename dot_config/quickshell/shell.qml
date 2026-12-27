//@ pragma UseQApplication
// quickshell 共通基盤: トピックごとのディレクトリを集約する
//
//   services/      共有 singleton (Theme: テーマ / SwayInfo: sway IPC 追随)
//   bar/           トピック A: トップバー (waybar を置換)
//   notifications/ トピック B: 通知ポップアップ (dunst を置換)
//   launcher/      トピック C: アプリランチャー (rofi を置換)
//
// 起動: sway から exec (~/.config/sway/config.d/95-autostart-quickshell.conf)
// 再起動: swaymsg exec quickshell (手動)
// ログ: /run/user/$UID/quickshell/by-id/<id>/log.qslog
//
// NOTE: UseQApplication はトレイ等のプラットフォームメニュー (DBusMenu) 表示に必要
import QtQuick
import Quickshell
import "bar"
import "notifications"
import "launcher"

ShellRoot {
    // トピック A: トップバー — bar/
    // (sway IPC 追随の SwayInfo・テーマの Theme は services/ の singleton を直接参照)
    Bar {}

    // トピック B: 通知ポップアップ — notifications/
    Notifications {}

    // トピック C: アプリランチャー — launcher/
    // ($mod+d の tick イベント swaymsg -t send_tick で開閉をトグル)
    Launcher {}
}
