//@ pragma UseQApplication
// quickshell のエントリポイント: 各ディレクトリのコンポーネントを集約する
//
//   services/      共有 singleton (Theme: テーマ / SwayInfo: sway IPC 追随)
//   bar/           トップバー
//   notifications/ 通知ポップアップ
//   launcher/      アプリランチャー ($mod+d の tick で開閉トグル)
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
    Bar {}
    Notifications {}
    Launcher {}
}
