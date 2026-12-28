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
    title: "墨羽拼音"

    MoyuPinyin {
        id: rime
        keyboardMode: false
    }

    property var userEntries: []

    Component.onCompleted: {
        rime.init()
        refreshUserDict()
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

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            Label {
                text: "墨羽拼音 (Lomiri 插件)"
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

            // Tab 0: Overview & Rime Switches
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
                        text: "系统键盘插件开关"
                        font.bold: true
                        font.pixelSize: 16
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Button {
                            Layout.fillWidth: true
                            text: "启用墨羽拼音"
                            highlighted: !systemHelper.moyuActive
                            onClicked: systemHelper.enableMoyuKeyboard()
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "停用墨羽拼音"
                            onClicked: systemHelper.enableSystemKeyboard()
                        }
                    }

                    Label {
                        text: "启用后会在系统原生键盘中新增“中文(moyu)”语言，通过系统地球键即可在中/英/表情之间自由切换。"
                        wrapMode: Text.Wrap
                        opacity: 0.75
                        Layout.fillWidth: true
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

                    Label {
                        text: "输入测试框"
                        font.bold: true
                        font.pixelSize: 16
                    }

                    TextArea {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        placeholderText: "点击此处测试墨羽拼音..."
                        wrapMode: TextArea.Wrap
                    }
                }
            }

            // Tab 1: User Dictionary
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

            // Tab 2: About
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

                    Label {
                        text: "墨羽拼音 (ubports-moyu)"
                        font.bold: true
                        font.pixelSize: 18
                    }
                    Label {
                        text: "版本 0.2.3 · Ubuntu Touch 24.04 (Lomiri 键盘插件)"
                        opacity: 0.75
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: "精简版墨羽拼音，直接作为语言插件集成到 Ubuntu Touch 原生 lomiri-keyboard 中，无需修改系统只读分区。"
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.85
                        text: "• Rime 引擎：" + rime.engineVersion() + "\n"
                              + "• 词库：雾凇拼音 (rime-ice)\n"
                              + "• 开源协议：GPL-3.0-or-later"
                    }
                }
            }
        }
    }
}
