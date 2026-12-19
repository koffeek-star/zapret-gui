import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    readonly property string ctl: "@zapretCtl@"
    readonly property string pkexec: "/run/wrappers/bin/pkexec"
    readonly property string terminal: "kitty"

    property var st: ({})
    property var th: (st.theme && st.theme.colors) ? st.theme.colors : ({})
    property string busyText: ""
    property string errorText: ""
    property int tab: 0

    // pending choices (applied with the "Применить" button)
    property string selStrategy: ""
    property string selGame: "off"
    property string selWs: "ws-disorder"
    property bool selIpv6: false

    function c(name, fallback) { return th[name] || fallback }
    readonly property color cBase: c("base", "#11111b")
    readonly property color cMantle: c("mantle", "#181825")
    readonly property color cSurface0: c("surface0", "#313244")
    readonly property color cSurface1: c("surface1", "#45475a")
    readonly property color cSurface2: c("surface2", "#585b70")
    readonly property color cText: c("text", "#cdd6f4")
    readonly property color cSub: c("subtext0", "#a6adc8")
    readonly property color cAccent: c("blue", "#89b4fa")
    readonly property color cWarn: c("peach", "#fab387")
    readonly property string font: (st.theme && st.theme.fontFamily) ? st.theme.fontFamily : "Adwaita Mono"
    readonly property int radius: (st.theme && st.theme.borderRadius) ? st.theme.borderRadius : 12

    readonly property bool active: st.active === "active"
    readonly property bool dirty: !!st.state && (selStrategy !== st.state.strategy || selGame !== st.state.gameFilter
                                                 || selWs !== st.state.youtubeWs || selIpv6 !== st.state.ipv6)

    function refresh() { if (!statusProc.running) statusProc.running = true }

    function act(label, args) {
        if (actProc.running) return
        busyText = label
        errorText = ""
        actProc.command = [pkexec, ctl].concat(args)
        actProc.running = true
    }

    function b64(s) { return Qt.btoa(unescape(encodeURIComponent(s))) }

    Process {
        id: statusProc
        command: [root.ctl, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const first = !root.st.state
                    root.st = JSON.parse(text)
                    if (first || !root.dirty) {
                        root.selStrategy = root.st.state.strategy
                        root.selGame = root.st.state.gameFilter
                        root.selWs = root.st.state.youtubeWs
                        root.selIpv6 = root.st.state.ipv6
                    }
                    if (first) {
                        for (const k in root.st.lists) listEditors.itemAt(listNames.indexOf(k)).load(root.st.lists[k])
                    }
                } catch (e) { root.errorText = "status: " + e }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.errorText = text.trim() }
    }

    Process {
        id: actProc
        stderr: StdioCollector { id: actErr }
        onExited: (code) => {
            if (code !== 0) root.errorText = (actErr.text.trim().split("\n").pop() || ("ошибка, код " + code))
            root.busyText = ""
            root.refresh()
            if (root.tab === 2) logsProc.running = true
        }
    }

    Process {
        id: logsProc
        command: [root.ctl, "logs"]
        stdout: StdioCollector { onStreamFinished: logArea.text = text }
    }

    Process { id: testProc; command: [root.terminal, "--hold", "-e", root.pkexec, "/run/current-system/sw/bin/zapret-test-strategies"] }

    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    readonly property var listNames: ["list-general-user.txt", "list-exclude-user.txt", "ipset-exclude-user.txt"]
    readonly property var listTitles: ["Свои домены (обходить)", "Исключения доменов", "Исключения IP/подсетей"]

    // ---------- reusable bits ----------
    component Btn: Rectangle {
        id: btn
        property string text
        property bool primary: false
        property bool enabledBtn: true
        signal clicked()
        implicitHeight: 34
        implicitWidth: label.implicitWidth + 28
        radius: root.radius / 1.5
        opacity: enabledBtn ? 1 : 0.4
        color: primary ? root.cAccent : (ma.containsMouse ? root.cSurface2 : root.cSurface1)
        Text {
            id: label
            anchors.centerIn: parent
            text: btn.text
            color: btn.primary ? root.cBase : root.cText
            font.family: root.font
            font.pixelSize: 13
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabledBtn
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component Chips: Flow {
        id: chips
        property var options: []
        property string value
        signal picked(string v)
        spacing: 6
        Repeater {
            model: chips.options
            Rectangle {
                required property string modelData
                readonly property bool on: chips.value === modelData
                height: 30
                width: t.implicitWidth + 22
                radius: height / 2
                color: on ? root.cAccent : (m.containsMouse ? root.cSurface2 : root.cSurface1)
                Text {
                    id: t
                    anchors.centerIn: parent
                    text: modelData
                    color: parent.on ? root.cBase : root.cText
                    font.family: root.font
                    font.pixelSize: 12
                }
                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: chips.picked(modelData)
                }
            }
        }
    }

    component Label2: Text {
        color: root.cSub
        font.family: root.font
        font.pixelSize: 12
    }

    component Card: Rectangle {
        color: root.cMantle
        radius: root.radius
        border.color: root.cSurface0
    }

    // ---------- window ----------
    FloatingWindow {
        id: win
        title: "Zapret"
        implicitWidth: 820
        implicitHeight: 620
        minimumSize: Qt.size(820, 620)
        maximumSize: Qt.size(820, 620)
        color: root.cBase

        Shortcut { sequence: "Escape"; onActivated: Qt.quit() }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // header
            Card {
                Layout.fillWidth: true
                implicitHeight: 64
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12
                    Rectangle {
                        width: 12; height: 12; radius: 6
                        color: root.active ? root.cAccent : root.cSurface2
                    }
                    ColumnLayout {
                        spacing: 2
                        Text {
                            text: "Zapret · " + (root.active ? "работает" : root.st.active === "inactive" ? "остановлен" : (root.st.active || "…"))
                            color: root.cText
                            font.family: root.font
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Label2 { text: root.st.state ? root.st.state.strategy : "" }
                    }
                    Item { Layout.fillWidth: true }
                    Btn {
                        text: root.active ? "Остановить" : "Запустить"
                        primary: !root.active
                        enabledBtn: !actProc.running
                        onClicked: root.act(text, [root.active ? "stop" : "start"])
                    }
                    Btn {
                        text: "Перезапустить"
                        enabledBtn: root.active && !actProc.running
                        onClicked: root.act(text, ["restart"])
                    }
                    Btn {
                        text: root.st.autostart ? "Автозапуск: вкл" : "Автозапуск: выкл"
                        enabledBtn: !actProc.running
                        onClicked: root.act("Автозапуск", ["autostart", root.st.autostart ? "off" : "on"])
                    }
                }
            }

            // warnings / status line
            Rectangle {
                Layout.fillWidth: true
                visible: (root.st.tun && root.st.tun.length > 0) || root.errorText !== "" || root.busyText !== ""
                implicitHeight: warnText.implicitHeight + 16
                radius: root.radius / 1.5
                color: root.cSurface0
                Text {
                    id: warnText
                    anchors.fill: parent
                    anchors.margins: 8
                    wrapMode: Text.Wrap
                    font.family: root.font
                    font.pixelSize: 12
                    color: root.errorText !== "" ? root.cWarn : root.cText
                    text: root.busyText !== "" ? ("⏳ " + root.busyText + "…")
                        : root.errorText !== "" ? ("⚠ " + root.errorText)
                        : ("⚠ Активен TUN (" + (root.st.tun || []).join(", ") + ") — Happ в TUN-режиме может конфликтовать с Zapret")
                }
            }

            // tabs
            Row {
                spacing: 6
                Repeater {
                    model: ["Стратегия", "Списки", "Логи"]
                    Btn {
                        required property int index
                        required property string modelData
                        text: modelData
                        primary: root.tab === index
                        onClicked: {
                            root.tab = index
                            if (index === 2) logsProc.running = true
                        }
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.tab

                // ---- strategy tab ----
                RowLayout {
                    spacing: 12
                    Card {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 330
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 32
                                radius: root.radius / 1.5
                                color: root.cSurface0
                                TextInput {
                                    id: search
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    color: root.cText
                                    font.family: root.font
                                    font.pixelSize: 13
                                    clip: true
                                    Label2 { text: "Поиск стратегии…"; visible: !search.text && !search.activeFocus }
                                }
                            }
                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 2
                                model: (root.st.strategies || []).filter(s => s.toLowerCase().includes(search.text.toLowerCase()))
                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property bool sel: root.selStrategy === modelData
                                    readonly property bool cur: root.st.state && root.st.state.strategy === modelData
                                    width: ListView.view.width
                                    height: 32
                                    radius: root.radius / 2
                                    color: sel ? root.cSurface1 : (dm.containsMouse ? root.cSurface0 : "transparent")
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: 10
                                        text: (parent.cur ? "● " : "   ") + modelData
                                        color: parent.sel ? root.cAccent : root.cText
                                        font.family: root.font
                                        font.pixelSize: 13
                                    }
                                    MouseArea {
                                        id: dm
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selStrategy = modelData
                                        onDoubleClicked: { root.selStrategy = modelData; applyBtn.clicked() }
                                    }
                                }
                            }
                        }
                    }

                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10
                            Label2 { text: "Game Filter (обход для игр)" }
                            Chips { Layout.fillWidth: true; options: ["off", "all", "tcp", "udp"]; value: root.selGame; onPicked: v => root.selGame = v }
                            Label2 { text: "YouTube WS" }
                            Chips { Layout.fillWidth: true; options: ["ws-disorder", "ws-disorder2", "ws-fake", "disabled"]; value: root.selWs; onPicked: v => root.selWs = v }
                            Label2 { text: "IPv6" }
                            Chips { Layout.fillWidth: true; options: ["выкл", "вкл"]; value: root.selIpv6 ? "вкл" : "выкл"; onPicked: v => root.selIpv6 = (v === "вкл") }
                            Item { Layout.fillHeight: true }
                            Label2 {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: root.dirty ? "Есть непримененные изменения. Двойной клик по стратегии — применить сразу."
                                                 : "Двойной клик по стратегии — применить сразу."
                            }
                            RowLayout {
                                Btn {
                                    id: applyBtn
                                    text: "Применить"
                                    primary: true
                                    enabledBtn: root.dirty && !actProc.running
                                    onClicked: root.act("Применение " + root.selStrategy,
                                        ["apply", root.selStrategy, root.selGame, root.selWs, root.selIpv6 ? "1" : "0"])
                                }
                                Btn {
                                    text: "Сбросить"
                                    enabledBtn: root.dirty
                                    onClicked: {
                                        root.selStrategy = root.st.state.strategy
                                        root.selGame = root.st.state.gameFilter
                                        root.selWs = root.st.state.youtubeWs
                                        root.selIpv6 = root.st.state.ipv6
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Btn { text: "Тест стратегий"; onClicked: testProc.startDetached() }
                            }
                        }
                    }
                }

                // ---- lists tab ----
                ColumnLayout {
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10
                        Repeater {
                            id: listEditors
                            model: 3
                            Card {
                                id: lc
                                required property int index
                                function load(t) { ed.text = t }
                                function value() { return ed.text }
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    Label2 { text: root.listTitles[lc.index] }
                                    ScrollView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        TextArea {
                                            id: ed
                                            color: root.cText
                                            font.family: root.font
                                            font.pixelSize: 12
                                            background: null
                                            placeholderText: "по одному в строке"
                                            placeholderTextColor: root.cSurface2
                                        }
                                    }
                                }
                            }
                        }
                    }
                    RowLayout {
                        Label2 { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Сохранение применяет списки и перезапускает Zapret, если он запущен." }
                        Btn {
                            text: "Сохранить списки"
                            primary: true
                            enabledBtn: !actProc.running
                            onClicked: {
                                let args = ["save-lists"]
                                for (let n = 0; n < 3; n++) args.push(root.listNames[n], root.b64(listEditors.itemAt(n).value()))
                                root.act("Сохранение списков", args)
                            }
                        }
                    }
                }

                // ---- logs tab ----
                Card {
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        ScrollView {
                            id: logScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            TextArea {
                                id: logArea
                                readOnly: true
                                color: root.cText
                                font.family: root.font
                                font.pixelSize: 11
                                background: null
                                wrapMode: TextEdit.NoWrap
                                onTextChanged: cursorPosition = length
                            }
                        }
                        Btn { text: "Обновить"; onClicked: logsProc.running = true }
                    }
                }
            }
        }
    }
}
