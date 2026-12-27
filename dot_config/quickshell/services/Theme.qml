// 共通テーマ (配色・フォント・ピル型の寸法を一元管理する singleton)
//
// 値は移行元の distro 既定テーマに由来:
//   waybar  /etc/xdg/waybar/style.css
//   dunst   /etc/xdg/dunst/dunstrc
//   rofi    2.1.2 パッケージ既定テーマ
// 見た目を調整するときはこのファイルのみを編集する。
//
// NOTE: 参照は同一ディレクトリの隣接ファイルなら暗黙 import、他ディレクトリからは
//       相対 import (import "../services") で行う (Theme { } のようにインスタンス化は不可)。
//       ただし singleton として解決させるには qmldir への登録が必須
//       (quickshell が合成する qmldir は qs: スキーム経由でしか参照されず、
//       相対 import・暗黙 import は実ディスク上の qmldir だけを読むため。
//       登録が無いと Theme が型オブジェクトに解決されプロパティが undefined になる)。
//       また qs.* import (import qs.services) は Qt 6.12 で singleton が
//       インスタンスではなく型オブジェクトに解決される既知問題
//       (quickshell-mirror/quickshell#1295) があるため使わないこと。
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // --- 配色 ---
    readonly property color bgBar: "#EB242936" // バー背景 (waybar: rgba(36,41,54,0.92))
    readonly property color bgPanel: "#f2242936" // 通知・ランチャー背景 (rgba(36,41,54,95%))
    readonly property color bgPill: "#2d3543" // focused WS・時計のピル背景
    readonly property color bgPillHover: "#cc2d3543" // ピルの hover 背景
    readonly property color bgCritical: "#f22e2430" // critical 通知の背景
    readonly property color fg: "#cccac2" // 通常の文字色
    readonly property color fgDim: "#707a8c" // 低強調の文字色 (low 通知・非フォーカス WS・placeholder)
    readonly property color accent: "#ffcc66" // アクセント (focused WS・モード・選択行・時計)
    readonly property color fgOnAccent: "#242936" // accent・urgent の上に載せる文字色
    readonly property color urgent: "#f07171" // urgent・critical の警告色
    readonly property color warn: "#ffd173" // 中間警告色 (バッテリー <=30%)
    readonly property color frame: "#3d445c" // low 通知の枠
    readonly property color framePanel: "#343b4f" // ランチャーの枠
    readonly property color hoverSubtle: "#332d3543" // 通知アクションボタンの hover 背景

    // --- フォント ---
    readonly property string fontMain: "Moralerspace Argon HW"
    readonly property string fontIcon: "Font Awesome 7 Free Solid"
    readonly property int fontSize: 13

    // --- ピル型の共通寸法 ---
    readonly property int pillHeight: 26 // 高さ
    readonly property int pillRadius: 8 // 角丸
    readonly property int pillHPadding: 20 // 左右の余白 (内容幅 + 20)
}
