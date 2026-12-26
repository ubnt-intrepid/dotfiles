// アプリランチャー (rofi を置き換える・メイン設定とは独立した構成)
//
// 起動: sway の $mod+d から qs -p ~/.config/quickshell/launcher -n
//       (-n = 起動中なら即終了 → 2 回目の押下は無視。Esc / Enter で閉じる)
// 見た目は rofi 2.1.2 のパッケージ既定テーマを移植:
//   幅 640 / 背景 #f2242936 (= rgba(36,41,54,95%)) / 枠 2px #343b4f
//   radius 14 / padding 20 / 選択行 #ffcc66 + #242936 / 文字 #cccac2
//   Moralerspace Argon HW / Papirus アイコン / 最大 8 行
//   プレースホルダ "Type to search…" #707a8c
//
// - 検索: DesktopEntries を name / genericName / comment でフィルタ
//   (大文字小文字無視・名前順)。空クエリ時は全アプリ (8 行 + スクロール)、
//   検索中は一致アプリ (最大 7) + 末尾にコマンド行
// - コマンド行: 入力文字列を sh -c で実行 (rofi combi の run 相当)
// - アプリは execString から %f 等のフィールドコードを除去して実行
// - フォーカス中モニタの中央に表示 (rofi 既定挙動)
// - モーダル: 開いている間キーボードを専有し、ボックス外のクリックで閉じる
//
// NOTE: qs -c launcher はメインの shell.qml が存在するとサブディレクトリを
//       探索しない仕様のため使えず、-p (パス指定) を使う
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Wayland

Scope {
    id: root

    // 一度でもキーボードフォーカスを得た後に失ったら終了する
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

    // Enter: 選択項目を実行して終了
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
        Qt.quit();
    }

    PanelWindow {
        id: window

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
            onClicked: Qt.quit()
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: 640
            height: column.implicitHeight + 40 // padding 20x2
            radius: 14
            color: "#f2242936" // rgba(36,41,54,95%)
            border.width: 2
            border.color: "#343b4f" // rofi 既定テーマの枠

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
                        color: "#707a8c"
                        font.family: "Moralerspace Argon HW"
                        font.pixelSize: 13
                    }

                    TextInput {
                        id: searchField
                        width: parent.width
                        focus: true
                        color: "#cccac2"
                        selectionColor: "#ffcc66"
                        selectedTextColor: "#242936"
                        font.family: "Moralerspace Argon HW"
                        font.pixelSize: 13

                        onAccepted: root.activate()
                        Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                        Keys.onDownPressed: root.selectedIndex = Math.min(root.items.length - 1, root.selectedIndex + 1)
                        Keys.onEscapePressed: Qt.quit()
                        onTextChanged: root.selectedIndex = 0

                        Component.onCompleted: forceActiveFocus()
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
                        radius: 8
                        color: selected ? "#ffcc66" : "transparent"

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
                                color: row.selected ? "#242936" : "#cccac2"
                                opacity: row.entry.command && searchField.text.trim() === "" ? 0.6 : 1
                                font.family: "Moralerspace Argon HW"
                                font.pixelSize: 13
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
                    Qt.quit();
                }
            }
        }
    }
}
