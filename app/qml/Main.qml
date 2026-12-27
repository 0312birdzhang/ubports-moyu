// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import xyz.birdzhang.moyu.ime 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 420
    height: 760
    title: "墨羽输入法"

    MoyuPinyin {
        id: rime
        keyboardMode: false
    }

    property var schemes: []
    property var schemeNames: []
    property var userEntries: []
    property var dictFiles: []
    property var phraseList: []

    Component.onCompleted: {
        rime.init()
        var allSchemes = rime.inputSchemes() || []
        var filtered = []
        var names = []
        for (var i = 0; i < allSchemes.length; ++i) {
            if (allSchemes[i].type !== "english") {
                filtered.push(allSchemes[i])
                names.push(allSchemes[i].name || allSchemes[i].id)
            }
        }
        schemes = filtered
        schemeNames = names
        refreshUserDict()
        refreshDictFiles()
        loadPhrases()
    }

    function refreshUserDict() {
        var raw = rime.userDictionaryEntryPage(0, 100) || []
        var filtered = []
        for (var i = 0; i < raw.length; ++i) {
            if (typeof raw[i] === "string" && raw[i].indexOf("@next:") === 0) continue
            filtered.push(raw[i])
        }
        userEntries = filtered
    }

    function refreshDictFiles() {
        try {
            var raw = rime.dictionaryFiles()
            var parsed = JSON.parse(raw)
            dictFiles = parsed.files || []
        } catch (e) {
            dictFiles = []
        }
    }

    function loadPhrases() {
        try {
            var raw = moyuConfig.quickPhrases
            if (raw && raw.length > 0) {
                var parsed = JSON.parse(raw)
                if (Array.isArray(parsed)) {
                    phraseList = parsed
                    return
                } else if (parsed && parsed.groups && parsed.groups.length > 0) {
                    phraseList = parsed.groups[0].phrases || []
                    return
                }
            }
        } catch (e) {}
        phraseList = ["谢谢，放门口", "好的知道了"]
    }

    function savePhrases() {
        moyuConfig.quickPhrases = JSON.stringify(phraseList)
    }

    Connections {
        target: rime
        onDictionaryOperationFinished: {
            refreshDictFiles()
            statusBanner.text = operation + ": " + result
        }
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            Label {
                text: "墨羽输入法 (Ubuntu Touch)"
                font.bold: true
                font.pixelSize: 18
                Layout.fillWidth: true
            }
            Label {
                text: systemHelper.moyuActive ? "已启用" : "未启用"
                color: systemHelper.moyuActive ? "#2ecc71" : "#e67e22"
                font.bold: true
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: tabBar
            Layout.fillWidth: true
            TabButton { text: "概览" }
            TabButton { text: "设置" }
            TabButton { text: "布局" }
            TabButton { text: "短语" }
            TabButton { text: "词典" }
            TabButton { text: "关于" }
        }

        Label {
            id: statusBanner
            visible: text.length > 0
            Layout.fillWidth: true
            padding: 8
            wrapMode: Text.Wrap
            color: "#e95420"
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: tabBar.currentIndex

            // Tab 0: Overview & Switcher
            Flickable {
                contentHeight: col0.implicitHeight + 32
                clip: true
                ColumnLayout {
                    id: col0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 16
                    y: 16
                    spacing: 14

                    Label {
                        text: "输入法切换"
                        font.bold: true
                        font.pixelSize: 16
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Button {
                            Layout.fillWidth: true
                            text: "启用墨羽输入法"
                            highlighted: !systemHelper.moyuActive
                            onClicked: systemHelper.enableMoyuKeyboard()
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "切回系统键盘"
                            onClicked: systemHelper.enableSystemKeyboard()
                        }
                    }

                    Label {
                        text: "提示：点击上方按钮会自动更新 Maliit 配置并重启输入法服务。在键盘上长按“中/英”键也可随时切换回系统 Lomiri 键盘。"
                        wrapMode: Text.Wrap
                        opacity: 0.75
                        Layout.fillWidth: true
                    }

                    Label {
                        text: "输入测试框"
                        font.bold: true
                        font.pixelSize: 16
                    }

                    TextArea {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 120
                        placeholderText: "点击此处测试墨羽输入法..."
                        wrapMode: TextArea.Wrap
                    }

                    Label {
                        text: "Rime 引擎版本: " + rime.engineVersion()
                        opacity: 0.7
                        Layout.fillWidth: true
                    }
                }
            }

            // Tab 1: Input & Layout Settings
            Flickable {
                contentHeight: col1.implicitHeight + 32
                clip: true
                ColumnLayout {
                    id: col1
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 16
                    y: 16
                    spacing: 12

                    Label { text: "中文输入方案"; font.bold: true }
                    ComboBox {
                        Layout.fillWidth: true
                        model: win.schemeNames
                        currentIndex: {
                            var activeId = moyuConfig.inputScheme || rime.inputScheme()
                            for (var i = 0; i < win.schemes.length; ++i) {
                                if (win.schemes[i].id === activeId) return i
                            }
                            return 0
                        }
                        onActivated: {
                            if (index >= 0 && index < win.schemes.length) {
                                moyuConfig.inputScheme = win.schemes[index].id
                                rime.setInputScheme(win.schemes[index].id)
                            }
                        }
                    }

                    Label { text: "键盘底色"; font.bold: true }
                    ComboBox {
                        Layout.fillWidth: true
                        model: ["跟随系统设置", "黑色", "白色"]
                        currentIndex: {
                            var t = moyuConfig.keyboardTheme
                            if (t === "dark") return 1
                            if (t === "light") return 2
                            return 0
                        }
                        onActivated: {
                            var vals = ["system", "dark", "light"]
                            if (index >= 0 && index < vals.length) {
                                moyuConfig.keyboardTheme = vals[index]
                            }
                        }
                    }

                    Label { text: "键盘高度比例: " + moyuConfig.keyboardHeightScale + "%"; font.bold: true }
                    Slider {
                        Layout.fillWidth: true
                        from: 75
                        to: 135
                        stepSize: 5
                        value: moyuConfig.keyboardHeightScale
                        onMoved: moyuConfig.keyboardHeightScale = Math.round(value)
                    }

                    Switch {
                        text: "模糊拼音"
                        checked: moyuConfig.fuzzyPinyin
                        onToggled: {
                            moyuConfig.fuzzyPinyin = checked
                            rime.setFuzzyPinyin(checked)
                        }
                    }
                    Switch {
                        text: "用户词典自动学习"
                        checked: moyuConfig.userDictionary
                        onToggled: {
                            moyuConfig.userDictionary = checked
                            rime.setUserDictionary(checked)
                        }
                    }
                    Switch {
                        text: "Emoji 候选"
                        checked: moyuConfig.emojiCandidates
                        onToggled: moyuConfig.emojiCandidates = checked
                    }
                    Switch {
                        text: "联想与常用候选"
                        checked: moyuConfig.prediction
                        onToggled: moyuConfig.prediction = checked
                    }
                }
            }

            // Tab 2: Keyboard Layout Preview & Editor
            KeyboardLayoutEditor {}

            // Tab 3: Quick Phrases
            ColumnLayout {
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: 12
                    TextField {
                        id: newPhraseField
                        Layout.fillWidth: true
                        placeholderText: "添加新常用短语..."
                    }
                    Button {
                        text: "添加"
                        onClicked: {
                            if (newPhraseField.text.trim().length > 0) {
                                var list = win.phraseList.slice()
                                list.push(newPhraseField.text.trim())
                                win.phraseList = list
                                win.savePhrases()
                                newPhraseField.text = ""
                            }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: win.phraseList
                    delegate: ItemDelegate {
                        width: ListView.view.width
                        text: modelData
                        Button {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "删除"
                            onClicked: {
                                var list = win.phraseList.slice()
                                list.splice(index, 1)
                                win.phraseList = list
                                win.savePhrases()
                            }
                        }
                    }
                }
            }

            // Tab 3: User Dictionary
            ColumnLayout {
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: 12
                    TextField {
                        id: phraseInput
                        Layout.fillWidth: true
                        placeholderText: "词条 (如: 墨羽)"
                    }
                    TextField {
                        id: pinyinInput
                        Layout.fillWidth: true
                        placeholderText: "拼音 (如: mo yu)"
                    }
                    Button {
                        text: "添加"
                        onClicked: {
                            var err = rime.addUserPhrase(phraseInput.text.trim(), pinyinInput.text.trim())
                            if (err && err.length > 0) {
                                statusBanner.text = err
                            } else {
                                statusBanner.text = "已添加词条"
                                phraseInput.text = ""
                                pinyinInput.text = ""
                                win.refreshUserDict()
                            }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: win.userEntries
                    delegate: ItemDelegate {
                        width: ListView.view.width
                        text: modelData
                    }
                }
            }

            // Tab 5: About
            Flickable {
                contentHeight: aboutCol.implicitHeight + 32
                clip: true
                ColumnLayout {
                    id: aboutCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 16
                    y: 16
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Image {
                            source: "file:///usr/share/icons/hicolor/86x86/apps/ubports-moyu.png"
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 64
                            fillMode: Image.PreserveAspectFit
                        }
                        ColumnLayout {
                            spacing: 4
                            Label {
                                text: "墨羽输入法 (ubports-moyu)"
                                font.bold: true
                                font.pixelSize: 18
                            }
                            Label {
                                text: "版本 0.1.5 · Ubuntu Touch 24.04 (arm64)"
                                opacity: 0.75
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: "墨羽输入法 Ubuntu Touch 移植版，基于 SailfishOS 墨羽输入法（harbour-moyu）移植，采用独立 Maliit 键盘插件与内置 Rime 引擎，支持拼音、九键拼音、五笔86、英文补全、自定义键盘布局、符号/Emoji/常用短语面板与用户词典管理。"
                    }

                    Label {
                        text: "引擎与词库"
                        font.bold: true
                        font.pixelSize: 15
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.85
                        text: "• Rime 引擎：" + rime.engineVersion() + "\n"
                              + "• 拼音/英文词库：雾凇拼音 (rime-ice)\n"
                              + "• 五笔词库：rime-wubi (五笔86)\n"
                              + "• 彩色 Emoji：Twemoji 14.0.2 (CC-BY-4.0)\n"
                              + "• Emoji 分类数据：Unicode 14.0 (Unicode-3.0)"
                    }

                    Label {
                        text: "开源许可与致谢"
                        font.bold: true
                        font.pixelSize: 15
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.8
                        text: "本软件基于 GPL-3.0-or-later 协议开源。前端与 Rime 适配源自 harbour-moyu（分离自搜鸟输入法 harbour-soumaoime），静态链接 librime、LevelDB、OpenCC 与 Marisa。"
                    }
                }
            }
        }
    }
}
