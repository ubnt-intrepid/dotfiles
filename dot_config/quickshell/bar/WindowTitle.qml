// フォーカス中ウィンドウのタイトル (waybar sway/window 相当)
//
// 平文 / 最大 60 字で打ち切り / 空なら非表示。
// waybar の all-outputs: false (デフォルト) と同じく、フォーカス窓が
// 載っているモニターのバーにのみ表示する — フォーカス窓は必ず
// フォーカス中モニター上にあるため focusedMonitor で判定できる。
import QtQuick
import Quickshell.I3
import "../services"

Text {
    id: root

    // 表示対象のモニター名 (Bar から渡される)
    required property string screenName

    visible: SwayInfo.focusedTitle !== ""
        && I3.focusedMonitor
        && I3.focusedMonitor.name === root.screenName
    text: {
        const t = SwayInfo.focusedTitle;
        return t.length > 60 ? t.slice(0, 59) + "…" : t;
    }
    color: Theme.fg
    font.family: Theme.fontMain
    font.pixelSize: Theme.fontSize
}
