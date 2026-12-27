// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "MoyuLayout.js" as MoyuLayout

Item {
    id: editor

    property var library: MoyuLayout.collectionFromText("")
    property string currentId: MoyuLayout.builtinIds[0]
    property string profileName: MoyuLayout.presetNames[0]
    property var draft: MoyuLayout.defaultLayout()
    property string savedSnapshot: ""
    property string savedName: ""
    property string statusMessage: ""
    property int editRow: -1
    property int editKey: -1

    readonly property bool customProfile: MoyuLayout.builtinIds.indexOf(currentId) < 0
    readonly property bool modified: JSON.stringify(draft) !== savedSnapshot
                                     || profileName !== savedName
                                     || currentId !== library.active
    readonly property string layoutError: MoyuLayout.validate(draft)
    readonly property string saveError: customProfile
                                        ? (MoyuLayout.validateProfileName(profileName, library, currentId) || layoutError)
                                        : layoutError

    readonly property bool isDarkTheme: {
        var t = moyuConfig ? moyuConfig.keyboardTheme : "system"
        if (t === "dark") return true
        if (t === "light") return false
        return moyuConfig ? moyuConfig.systemDarkMode : true
    }
    readonly property color previewBgColor: isDarkTheme ? "#1d1d1d" : "#e6e6e6"
    readonly property color previewBorderColor: isDarkTheme ? "#3a3a3a" : "#cccccc"
    readonly property color previewKeyBgColor: isDarkTheme ? "#383838" : "#ffffff"
    readonly property color previewFnBgColor: isDarkTheme ? "#2c2c2c" : "#d8d8d8"
    readonly property color previewTextColor: isDarkTheme ? "#f7f7f7" : "#1d1d1d"
    readonly property color previewSubTextColor: isDarkTheme ? "#cccccc" : "#555555"

    Component.onCompleted: loadSaved()

    function loadSaved() {
        try {
            library = MoyuLayout.collectionFromText(moyuConfig ? moyuConfig.keyboardLayout : "")
        } catch (e) {
            library = MoyuLayout.collectionFromText("")
        }
        loadScheme(library.active)
    }

    function loadScheme(id) {
        currentId = id
        var builtin = MoyuLayout.builtinIds.indexOf(id)
        if (builtin >= 0) {
            draft = MoyuLayout.presetLayout(builtin)
            profileName = MoyuLayout.presetNames[builtin]
        } else {
            var idx = MoyuLayout.profileIndex(library, id)
            if (idx >= 0) {
                draft = MoyuLayout.copy(library.profiles[idx].layout)
                profileName = library.profiles[idx].name
            } else {
                draft = MoyuLayout.defaultLayout()
                profileName = MoyuLayout.nextProfileName(library)
            }
        }
        savedSnapshot = JSON.stringify(draft)
        savedName = profileName
        statusMessage = ""
    }

    function schemeNamesList() {
        var names = MoyuLayout.presetNames.slice(0, MoyuLayout.builtinIds.length)
        for (var i = 0; i < library.profiles.length; ++i) {
            names.push(library.profiles[i].name)
        }
        return names
    }

    function schemeIdsList() {
        var ids = MoyuLayout.builtinIds.slice()
        for (var i = 0; i < library.profiles.length; ++i) {
            ids.push(library.profiles[i].id)
        }
        return ids
    }

    function ensureCustomDraft() {
        if (!customProfile) {
            currentId = MoyuLayout.newProfileId()
            profileName = MoyuLayout.nextProfileName(library)
        }
    }

    function mutateDraft(fn) {
        ensureCustomDraft()
        var next = MoyuLayout.copy(draft)
        fn(next)
        draft = next
        statusMessage = saveError
    }

    function saveAndApply() {
        if (saveError && saveError.length > 0) {
            statusMessage = saveError
            return
        }
        var nextLib = MoyuLayout.copy(library)
        if (customProfile) {
            var idx = MoyuLayout.profileIndex(nextLib, currentId)
            var entry = {id: currentId, name: profileName.trim(), layout: MoyuLayout.copy(draft)}
            if (idx >= 0) nextLib.profiles[idx] = entry
            else nextLib.profiles.push(entry)
        }
        nextLib.active = currentId
        delete nextLib.draft
        library = nextLib
        moyuConfig.keyboardLayout = JSON.stringify(library)
        var builtin = MoyuLayout.builtinIds.indexOf(currentId)
        if (builtin >= 0) moyuConfig.layoutPreset = builtin
        savedSnapshot = JSON.stringify(draft)
        savedName = profileName
        statusMessage = "已保存并应用到键盘"
    }

    function deleteCurrentProfile() {
        if (!customProfile) return
        var nextLib = MoyuLayout.copy(library)
        var idx = MoyuLayout.profileIndex(nextLib, currentId)
        if (idx >= 0) nextLib.profiles.splice(idx, 1)
        nextLib.active = MoyuLayout.builtinIds[0]
        library = nextLib
        moyuConfig.keyboardLayout = JSON.stringify(library)
        loadScheme(library.active)
        statusMessage = "已删除自定义方案"
    }

    function keyWeight(key) {
        if (key.width && key.width > 0) return key.width
        switch (key.type) {
        case "space": return 4.2
        case "shift":
        case "backspace":
        case "enter": return 1.5
        case "symbol": return 1.4
        case "language":
        case "emoji":
        case "quickPhrases":
        case "number": return 1.1
        default: return 1.0
        }
    }

    function openKeyEditor(r, k) {
        editRow = r
        editKey = k
        var key = draft.rows[r].keys[k]
        var tIdx = MoyuLayout.keyTypes.indexOf(key.type)
        keyTypeCombo.currentIndex = tIdx >= 0 ? tIdx : 0
        keyCaptionField.text = key.caption || ""
        keySymField.text = key.symView || ""
        keyWidthSpin.value = key.width ? Math.round(key.width * 10) : 10
        keyEditDialog.open()
    }

    Flickable {
        anchors.fill: parent
        contentHeight: mainCol.implicitHeight + 32
        clip: true

        ColumnLayout {
            id: mainCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            y: 12
            spacing: 10

            // Scheme selector
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: "布局方案"; font.bold: true }
                ComboBox {
                    id: schemeCombo
                    Layout.fillWidth: true
                    model: editor.schemeNamesList()
                    currentIndex: {
                        var ids = editor.schemeIdsList()
                        var i = ids.indexOf(editor.currentId)
                        return i >= 0 ? i : 0
                    }
                    onActivated: {
                        var ids = editor.schemeIdsList()
                        if (index >= 0 && index < ids.length) {
                            editor.loadScheme(ids[index])
                        }
                    }
                }
                Button {
                    text: "新建"
                    onClicked: {
                        editor.currentId = MoyuLayout.newProfileId()
                        editor.profileName = MoyuLayout.nextProfileName(editor.library)
                        editor.draft = MoyuLayout.copy(editor.draft)
                        editor.statusMessage = "已基于当前布局新建自定义草稿"
                    }
                }
            }

            // Custom profile name
            RowLayout {
                visible: editor.customProfile
                Layout.fillWidth: true
                spacing: 8
                Label { text: "方案名称" }
                TextField {
                    Layout.fillWidth: true
                    text: editor.profileName
                    onTextEdited: editor.profileName = text
                }
                Button {
                    text: "删除方案"
                    onClicked: editor.deleteCurrentProfile()
                }
            }

            // Action bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Button {
                    Layout.fillWidth: true
                    text: "保存并使用"
                    highlighted: editor.modified
                    enabled: editor.saveError.length === 0
                    onClicked: editor.saveAndApply()
                }
                Button {
                    text: "新增一行"
                    enabled: editor.draft.rows.length < 6
                    onClicked: editor.mutateDraft(function(d) {
                        d.rows.push({splitIndex: -1, keys: [{type: "character", caption: "a"}]})
                    })
                }
                Button {
                    text: "撤销"
                    enabled: editor.modified
                    onClicked: editor.loadSaved()
                }
            }

            Label {
                visible: editor.statusMessage.length > 0 || editor.saveError.length > 0
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: editor.saveError.length > 0 ? ("校验提示：" + editor.saveError) : editor.statusMessage
                color: editor.saveError.length > 0 ? "#e74c3c" : "#2ecc71"
            }

            Label {
                text: "点击任意预览按键可编辑功能、字符、符号、宽度、排序或删除："
                opacity: 0.75
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            // Visual Keyboard Preview
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: previewCol.implicitHeight + 16
                radius: 8
                color: editor.previewBgColor
                border.color: editor.previewBorderColor
                border.width: 1

                Column {
                    id: previewCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 8
                    y: 8
                    spacing: 8

                    Repeater {
                        model: editor.draft.rows

                        Column {
                            id: rowBlock
                            property int rIdx: index
                            property var rowKeys: modelData.keys || []
                            width: previewCol.width
                            spacing: 4

                            RowLayout {
                                width: parent.width
                                spacing: 6
                                Label {
                                    text: "第 " + (rowBlock.rIdx + 1) + " 行 (" + rowBlock.rowKeys.length + " 键)"
                                    color: editor.previewSubTextColor
                                    font.pixelSize: 12
                                    Layout.fillWidth: true
                                }
                                Button {
                                    text: "+ 按键"
                                    font.pixelSize: 12
                                    implicitHeight: 28
                                    enabled: rowBlock.rowKeys.length < 20
                                    onClicked: editor.mutateDraft(function(d) {
                                        d.rows[rowBlock.rIdx].keys.push({type: "character", caption: "a"})
                                    })
                                }
                                Button {
                                    text: "删行"
                                    font.pixelSize: 12
                                    implicitHeight: 28
                                    enabled: editor.draft.rows.length > 1
                                    onClicked: editor.mutateDraft(function(d) {
                                        d.rows.splice(rowBlock.rIdx, 1)
                                    })
                                }
                            }

                            Item {
                                id: keyRowBox
                                width: parent.width
                                height: 42

                                property real totalWeight: {
                                    var s = 0
                                    for (var i = 0; i < rowBlock.rowKeys.length; ++i) {
                                        if (rowBlock.rowKeys[i].type !== "splitSpace")
                                            s += editor.keyWeight(rowBlock.rowKeys[i])
                                    }
                                    return Math.max(1, s)
                                }

                                Row {
                                    anchors.fill: parent
                                    spacing: 3

                                    Repeater {
                                        model: rowBlock.rowKeys

                                        Rectangle {
                                            visible: modelData.type !== "splitSpace"
                                            property real w: editor.keyWeight(modelData)
                                            width: visible ? Math.max(18, (keyRowBox.width - 3 * Math.max(0, rowBlock.rowKeys.length - 1)) * (w / keyRowBox.totalWeight)) : 0
                                            height: keyRowBox.height
                                            radius: 5
                                            color: modelData.type === "enter" ? "#e95420"
                                                   : (modelData.type === "character" || modelData.type === "space" ? editor.previewKeyBgColor : editor.previewFnBgColor)
                                            border.color: kMa.pressed ? "#e95420" : editor.previewBorderColor
                                            border.width: 1

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.type === "language" ? "🌐\uFE0E" : MoyuLayout.keyLabel(modelData)
                                                color: modelData.type === "enter" ? "#ffffff" : editor.previewTextColor
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                                width: parent.width - 4
                                                horizontalAlignment: Text.AlignHCenter
                                            }

                                            MouseArea {
                                                id: kMa
                                                anchors.fill: parent
                                                onClicked: editor.openKeyEditor(rowBlock.rIdx, index)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Key Edit Dialog
    Dialog {
        id: keyEditDialog
        title: "编辑按键 (第 " + (editor.editRow + 1) + " 行 第 " + (editor.editKey + 1) + " 键)"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        anchors.centerIn: parent
        width: Math.min(parent.width - 24, 360)

        onAccepted: {
            if (editor.editRow < 0 || editor.editKey < 0) return
            editor.mutateDraft(function(d) {
                var k = d.rows[editor.editRow].keys[editor.editKey]
                k.type = MoyuLayout.keyTypes[keyTypeCombo.currentIndex]
                if (keyCaptionField.text.length > 0) k.caption = keyCaptionField.text
                else delete k.caption
                if (keySymField.text.length > 0) k.symView = keySymField.text
                else delete k.symView
                if (keyWidthSpin.value !== 10) k.width = keyWidthSpin.value / 10.0
                else delete k.width
            })
        }

        ColumnLayout {
            width: parent.width
            spacing: 8

            Label { text: "按键功能" }
            ComboBox {
                id: keyTypeCombo
                Layout.fillWidth: true
                model: MoyuLayout.keyNames
            }

            Label { text: "显示文字 / 字符" }
            TextField {
                id: keyCaptionField
                Layout.fillWidth: true
                placeholderText: "留空使用默认标签"
            }

            Label { text: "长按符号 (symView)" }
            TextField {
                id: keySymField
                Layout.fillWidth: true
                placeholderText: "可选"
            }

            RowLayout {
                Layout.fillWidth: true
                Label { text: "宽度比例 (10=1.0x)" }
                SpinBox {
                    id: keyWidthSpin
                    from: 5
                    to: 60
                    value: 10
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Button {
                    Layout.fillWidth: true
                    text: "← 左移"
                    enabled: editor.editKey > 0
                    onClicked: {
                        editor.mutateDraft(function(d) {
                            var arr = d.rows[editor.editRow].keys
                            var tmp = arr[editor.editKey]
                            arr[editor.editKey] = arr[editor.editKey - 1]
                            arr[editor.editKey - 1] = tmp
                        })
                        editor.editKey -= 1
                    }
                }
                Button {
                    Layout.fillWidth: true
                    text: "右移 →"
                    enabled: editor.editRow >= 0 && editor.editKey < editor.draft.rows[editor.editRow].keys.length - 1
                    onClicked: {
                        editor.mutateDraft(function(d) {
                            var arr = d.rows[editor.editRow].keys
                            var tmp = arr[editor.editKey]
                            arr[editor.editKey] = arr[editor.editKey + 1]
                            arr[editor.editKey + 1] = tmp
                        })
                        editor.editKey += 1
                    }
                }
                Button {
                    text: "删除"
                    onClicked: {
                        editor.mutateDraft(function(d) {
                            d.rows[editor.editRow].keys.splice(editor.editKey, 1)
                            if (d.rows[editor.editRow].keys.length === 0 && d.rows.length > 1) {
                                d.rows.splice(editor.editRow, 1)
                            }
                        })
                        keyEditDialog.close()
                    }
                }
            }
        }
    }
}
