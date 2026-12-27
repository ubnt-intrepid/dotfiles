// アプリランチャー (rofi を置換)
//
// 起動: sway の $mod+d → swaymsg -t send_tick launcher-toggle
//       (sway の tick イベントをこのコンポーネントが受信して開閉をトグル
//        する。2 回目の押下で閉じる)
// 見た目は rofi 2.1.2 のパッケージ既定テーマを移植:
//   幅 640 / 背景 rgba(36,41,54,95%) / 枠 2px / radius 14 / padding 20
//   選択行 accent + 濃色文字 / 最大 8 行 / プレースホルダ "Type to search…"
//   (配色・フォントの値は Theme.qml に集約)
//
// - 検索: DesktopEntries を name / genericName / comment でフィルタ
//   (大文字小文字無視・名前順)。空クエリ時は全アプリ (8 行 + スクロール)、
//   検索中は一致アプリ (最大 7) + 末尾にコマンド行
// - コマンド行: 入力文字列を sh -c で実行 (rofi combi の run 相当)
// - アプリは execString から %f 等のフィールドコードを除去して実行
// - フォーカス中モニタの中央に表示 (rofi 既定挙動)
// - モーダル: 開いている間キーボードを専有し、ボックス外のクリックで閉じる
//
// NOTE: 旧実装は qs -p による独立構成 (都度プロセス起動) だったが、テーマ
//       共有と起動の高速化のためメイン構成に統合した。ライフサイクルが
//       「プロセス終了」から「非表示」に変わったため、閉じるときに close() で
//       入力・選択・フォーカス状態をリセットする。
//       トリガーは sway の tick イベント (接続直後に { first: true, payload: "" }
//       が 1 回来るため payload で判定する)。受信はこのコンポーネント自身が
//       行い、SwayInfo (タイトル/モード追従) とは IPC 接続を分けている。
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Wayland
import "../services"

Scope {
    id: root

    // 一度でもキーボードフォーカスを得た後に失ったら閉じる
    // ( Exclusive 専有は通常失われないが、コンポジタが強制的に取り上げた
    //   場合などの保険)
    property bool hadFocus: false

    // 表示先: フォーカス中モニタ (I3.focusedMonitor)。取れなければ第 1 スクリーン
    readonly property var targetScreen: {
        const m = I3.focusedMonitor;
        const s = m ? Quickshell.screens.find(x => x.name === m.name) : null;
        return s ?? Quickshell.screens[0] ?? null;
    }

    // アプリ一覧 (noDisplay 除外・名前順)
    readonly property var apps: {
        const list = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }

    readonly property string query: searchField.text.trim().toLowerCase()

    // 表示項目: 空クエリ時は全アプリ (8 行 + ↑↓ スクロール・rofi 準拠)、
    // 検索中は一致アプリ (最大 7) + 末尾にコマンド行
    readonly property var items: {
        const m = query === "" ? root.apps : root.apps.filter(e =>
            e.name.toLowerCase().includes(query)
            || (e.genericName || "").toLowerCase().includes(query)
            || (e.comment || "").toLowerCase().includes(query));
        const list = (query === "" ? m : m.slice(0, 7)).map(e => ({ app: e }));
        list.push({ command: true });
        return list;
    }

    property int selectedIndex: 0

    function open() {
        window.visible = true;
        searchField.forceActiveFocus();
    }

    function close() {
        window.visible = false;
        // プロセスを終了しない分、次回の open() に備えて状態をリセットする
        searchField.text = "";
        root.selectedIndex = 0;
        root.hadFocus = false;
    }

    function toggle() {
        window.visible ? root.close() : root.open();
    }

    // Enter: 選択項目を実行して閉じる
    function activate() {
        const entry = root.items[root.selectedIndex];
        if (entry === undefined)
            return;
        if (entry.command) {
            const cmd = searchField.text.trim();
            if (cmd !== "")
                Quickshell.execDetached(["sh", "-c", cmd]);
        } else {
            // %f %u 等のフィールドコードを除去して実行
            const exec = entry.app.execString.replace(/%[a-zA-Z%]/g, "").trim();
            Quickshell.execDetached(["sh", "-c", exec]);
        }
        root.close();
    }

    // $mod+d のトリガー: sway の tick イベントを受信する (ヘッダの NOTE 参照)
    I3IpcListener {
        subscriptions: ["tick"]

        onIpcEvent: event => {
            if (event.type !== "tick")
                return;
            let obj;
            try {
                obj = JSON.parse(event.data);
            } catch (e) {
                return;
            }
            if (obj.payload === "launcher-toggle")
                root.toggle();
        }
    }

    PanelWindow {
        id: window

        visible: false
        screen: root.targetScreen
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore // 画面スペースを確保しない
        aboveWindows: true

        // rofi と同じく開いた瞬間からキーボードを専有する (モーダル)。
        // NOTE: focusable: true は OnDemand 相当 (ユーザ操作があるまで付与されず、
        // sway では開いた直後にタイプできない) ため、Exclusive を明示する
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"

        // ボックスの外をクリックしたら閉じる (モーダルオーバーレイ)
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: 640
            height: column.implicitHeight + 40 // padding 20x2
            radius: 14
            color: Theme.bgPanel // rgba(36,41,54,95%)
            border.width: 2
            border.color: Theme.framePanel // rofi 既定テーマの枠

            Column {
                id: column
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12 // rofi mainbox spacing

                // --- 入力欄 ---
                Item {
                    width: parent.width
                    height: searchField.implicitHeight

                    Text {
                        visible: searchField.text === ""
                        text: "Type to search…"
                        color: Theme.fgDim
                        font.family: Theme.fontMain
                        font.pixelSize: Theme.fontSize
                    }

                    TextInput {
                        id: searchField
                        width: parent.width
                        focus: true
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.fgOnAccent
                        font.family: Theme.fontMain
                        font.pixelSize: Theme.fontSize

                        onAccepted: root.activate()
                        Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                        Keys.onDownPressed: root.selectedIndex = Math.min(root.items.length - 1, root.selectedIndex + 1)
                        Keys.onEscapePressed: root.close()
                        onTextChanged: root.selectedIndex = 0
                    }
                }

                // --- 候補リスト ---
                ListView {
                    id: listView
                    width: parent.width
                    height: Math.min(root.items.length, 8) * 36 - 4
                    model: root.items
                    currentIndex: root.selectedIndex
                    clip: true
                    spacing: 4
                    keyNavigationEnabled: false

                    delegate: Rectangle {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property var entry: modelData
                        readonly property bool selected: index === root.selectedIndex
                        readonly property string label: entry.command
                            ? (searchField.text.trim() !== "" ? searchField.text.trim() : "コマンドを実行…")
                            : entry.app.name
                        readonly property string iconSource: entry.command
                            ? Quickshell.iconPath("utilities-terminal")
                            : (entry.app.icon !== "" ? Quickshell.iconPath(entry.app.icon) : "")

                        width: listView.width
                        height: 32
                        radius: 8 // rofi 既定テーマの行の角丸
                        color: selected ? Theme.accent : "transparent"

                        // クリックで実行 (rofi と同じ)
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.selectedIndex = index;
                                root.activate();
                            }
                        }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            spacing: 10

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: row.iconSource !== ""
                                source: row.iconSource
                                width: 24
                                height: 24
                                sourceSize.width: 24
                                sourceSize.height: 24
                                fillMode: Image.PreserveAspectFit
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.label
                                color: row.selected ? Theme.fgOnAccent : Theme.fg
                                opacity: row.entry.command && searchField.text.trim() === "" ? 0.6 : 1
                                font.family: Theme.fontMain
                                font.pixelSize: Theme.fontSize
                            }
                        }
                    }
                }
            }
        }

        // フォーカスを一度でも得た後に失ったら閉じる
        // (ボックス外のクリックが透過して他ウィンドウへ移った場合など)
        Connections {
            target: searchField

            function onActiveFocusChanged(): void {
                if (searchField.activeFocus) {
                    root.hadFocus = true;
                } else if (root.hadFocus) {
                    root.close();
                }
            }
        }
    }
}
