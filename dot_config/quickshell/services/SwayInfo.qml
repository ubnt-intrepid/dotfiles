// sway IPC から追随する共有状態 (waybar sway/window・sway/mode 相当)
//
// フォーカス中ウィンドウのタイトルとバインディングモードを保持する。
// Bar はモニターごとにインスタンスが分かれるため単一の共有インスタンスが
// 必要で、この型は singleton として各所から SwayInfo.xxx のように直接参照
// される (bar/ 側は import "../services" で参照。イベント購読の IPC 接続も
// 1 本で済む)。
//
// - ライブ追従: I3IpcListener で window / workspace / mode イベントを購読
// - 初期値:    Process で get_tree / get_binding_state を一度だけ実行
// - ウィンドウ close や空ワークスペースへの切替は window イベントだけでは
//   追いきれないため、get_tree を引き直して権威ある状態へ復帰する
//
// NOTE: ルートは Singleton (Scope から派生し default property を備える) —
//       子 (Process / I3IpcListener) を持てるのはこのため。
//       singleton として解決させるには services/qmldir への登録が必須。
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

Singleton {
    id: root

    // フォーカス中ウィンドウのタイトル (フォーカス中の窓がなければ空文字列)
    property string focusedTitle: ""

    // 現在のバインディングモード ("default" のときバーでは非表示)
    property string bindingMode: "default"

    // ツリーからフォーカス中の leaf (type "con") を探す。
    // 空ワークスペースにフォーカスがある場合は workspace ノードが
    // focused: true になるため、type で除外しないと WS 名を誤表示する。
    function findFocusedWindow(node) {
        if (node.focused && (node.type === "con" || node.type === "floating_con"))
            return node;

        for (let i = 0; i < (node.nodes || []).length; i++) {
            const hit = root.findFocusedWindow(node.nodes[i]);
            if (hit)
                return hit;
        }
        for (let i = 0; i < (node.floating_nodes || []).length; i++) {
            const hit = root.findFocusedWindow(node.floating_nodes[i]);
            if (hit)
                return hit;
        }
        return null;
    }

    function refreshTree() {
        treeProc.running = true;
    }

    // 起動時・close 後の状態取得: フォーカス中ウィンドウのタイトル
    Process {
        id: treeProc
        command: ["swaymsg", "-t", "get_tree", "-r"]

        stdout: StdioCollector {
            id: treeOut

            onStreamFinished: {
                try {
                    const focused = root.findFocusedWindow(JSON.parse(treeOut.text));
                    root.focusedTitle = focused && focused.name ? focused.name : "";
                } catch (e) {
                    console.log("SwayInfo: get_tree の解析に失敗: " + e);
                }
            }
        }
    }

    // 起動時の状態取得: 現在のバインディングモード
    Process {
        id: modeProc
        command: ["swaymsg", "-t", "get_binding_state"]

        stdout: StdioCollector {
            id: modeOut

            onStreamFinished: {
                try {
                    root.bindingMode = JSON.parse(modeOut.text).name || "default";
                } catch (e) {
                    console.log("SwayInfo: get_binding_state の解析に失敗: " + e);
                }
            }
        }
    }

    I3IpcListener {
        subscriptions: ["window", "workspace", "mode"]

        onIpcEvent: event => {
            let obj;
            try {
                obj = JSON.parse(event.data);
            } catch (e) {
                return;
            }

            switch (event.type) {
            case "window":
                // フォーカス中の窓の focus / title 変化はイベントデータで直接反映できる。
                // 非フォーカス窓 (背景タブ等) の title 変化は無視する。
                if ((obj.change === "focus" || obj.change === "title") && obj.container && obj.container.focused) {
                    root.focusedTitle = obj.container.name || "";
                } else if (obj.change === "close") {
                    // フォーカスの移動先が window イベントで保証されないためツリーを引き直す
                    root.refreshTree();
                }
                break;
            case "workspace":
                // 空ワークスペースへの切替など、window focus が発生しない遷移
                if (obj.change === "focus")
                    root.refreshTree();
                break;
            case "mode":
                root.bindingMode = obj.change || "default";
                break;
            }
        }
    }

    Component.onCompleted: {
        root.refreshTree();
        modeProc.running = true;
    }
}
