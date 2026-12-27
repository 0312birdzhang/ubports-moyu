// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.12
import xyz.birdzhang.moyu.ime 1.0
import "MoyuLayout.js" as MoyuLayout
import "MoyuSymbols.js" as MoyuSymbols
import "MoyuEmoji.js" as MoyuEmoji
import "MoyuPhrases.js" as MoyuPhrases

Item {
    id: root

    readonly property int viewWidth: width > 0 ? width : maliitBridge.screenWidth
    readonly property int viewHeight: height > 0 ? height : maliitBridge.screenHeight
    readonly property bool isLandscape: viewWidth > viewHeight
    readonly property real dp: Math.max(1, Math.min(viewWidth, viewHeight) / 360.0)
    readonly property real heightScale: (moyuConfig ? moyuConfig.keyboardHeightScale : 100) / 100.0
    readonly property bool isPasswordMode: maliitBridge.hiddenText
    readonly property int candidateBarHeight: isPasswordMode ? 0 : Math.round(44 * dp)
    readonly property int rowCount: currentRows.length
    readonly property int baseRowHeight: Math.round((isLandscape ? 42 : 52) * dp * heightScale)
    readonly property int keySpacing: Math.round(4 * dp)
    readonly property int sidePadding: Math.round(4 * dp)
    readonly property int bottomPadding: Math.round(6 * dp)
    readonly property int bodyHeight: Math.max(baseRowHeight * 4 + keySpacing * 5 + bottomPadding,
                                               baseRowHeight * rowCount + keySpacing * (rowCount + 1) + bottomPadding)
    readonly property int maxKeyboardHeight: Math.round(viewHeight * (isLandscape ? 0.50 : 0.38))
    readonly property int totalKeyboardHeight: Math.min(maxKeyboardHeight, candidateBarHeight + bodyHeight)

    onTotalKeyboardHeightChanged: {
        maliitBridge.updateKeyboardHeight(totalKeyboardHeight)
    }
    onHeightChanged: {
        maliitBridge.updateKeyboardHeight(totalKeyboardHeight)
    }

    // Input state
    property bool englishMode: false
    property bool shifted: false
    property bool capsLock: false
    property string activePanel: "" // "", "symbols", "emoji", "phrases", "numbers", "schemes", "candidates"
    property string preedit: ""
    property string spelling: ""
    property var candidates: []
    property int candidateTotal: 0
    property int candidateRevision: 0
    property bool candidateHasMore: false
    property bool isPrediction: false
    property var layoutObj: MoyuLayout.defaultLayout()
    property var currentRows: layoutObj.rows || []
    property var availableSchemes: []
    property string activeSchemeId: "moyu_pinyin"
    readonly property bool isT9Mode: !englishMode && !isPasswordMode && activeSchemeId === "moyu_t9"

    // Picker state
    property int symbolGroupIndex: 0
    property int emojiGroupIndex: 0
    property int phraseGroupIndex: 0
    property var recentEmojiList: loadRecentEmojis()

    function loadRecentEmojis() {
        var defaults = ["😂", "❤️", "😍", "😊", "🙏", "😭", "👍", "🔥",
                        "🎉", "😘", "🤣", "🤔", "😎", "🥳", "✨", "💯",
                        "😅", "🥺", "👏", "🌹", "🎂", "💪", "👌", "🙌"]
        if (moyuConfig && moyuConfig.recentEmojis && moyuConfig.recentEmojis.length > 0) {
            try {
                var parsed = JSON.parse(moyuConfig.recentEmojis)
                if (Array.isArray(parsed) && parsed.length > 0) return parsed
            } catch (e) {}
        }
        return defaults
    }

    function recordRecentEmoji(emoji) {
        if (!emoji || emoji.length === 0) return
        var list = recentEmojiList ? recentEmojiList.slice() : []
        var idx = list.indexOf(emoji)
        if (idx >= 0) list.splice(idx, 1)
        list.unshift(emoji)
        if (list.length > 42) list = list.slice(0, 42)
        recentEmojiList = list
        if (moyuConfig) moyuConfig.recentEmojis = JSON.stringify(list)
    }

    // Theme colors (Dark / Light / System)
    readonly property bool isDarkTheme: {
        var t = moyuConfig ? moyuConfig.keyboardTheme : "system"
        if (t === "dark") return true
        if (t === "light") return false
        return moyuConfig ? moyuConfig.systemDarkMode : true
    }
    readonly property color bgColor: isDarkTheme ? "#1d1d1d" : "#e6e6e6"
    readonly property color barBgColor: isDarkTheme ? "#262626" : "#f2f2f2"
    readonly property color keyBgColor: isDarkTheme ? "#383838" : "#ffffff"
    readonly property color keyPressedColor: isDarkTheme ? "#5a5a5a" : "#d0d0d0"
    readonly property color fnKeyBgColor: isDarkTheme ? "#2c2c2c" : "#d8d8d8"
    readonly property color accentColor: "#e95420"
    readonly property color textColor: isDarkTheme ? "#f7f7f7" : "#1d1d1d"
    readonly property color subTextColor: isDarkTheme ? "#aaaaaa" : "#666666"
    readonly property color dividerColor: isDarkTheme ? "#333333" : "#cccccc"

    MoyuPinyin {
        id: engine
        keyboardMode: true
    }

    Component.onCompleted: {
        initEngine()
        loadLayout()
        maliitBridge.updateKeyboardHeight(totalKeyboardHeight)
    }

    Connections {
        target: moyuConfig
        onConfigChanged: {
            applyConfig()
            loadLayout()
        }
    }

    Connections {
        target: maliitBridge
        onResetRequested: resetComposition()
        onActiveChanged: {
            if (maliitBridge.active) {
                activePanel = ""
                maliitBridge.updateKeyboardHeight(totalKeyboardHeight)
                refreshPredictions()
            } else {
                resetComposition()
            }
        }
        onInputHintsChanged: {
            if (maliitBridge.hiddenText) {
                resetComposition()
                activePanel = ""
            }
            loadLayout()
        }
        onSurroundingTextChanged: {
            if (maliitBridge.active && preedit.length === 0) {
                refreshPredictions()
            }
        }
    }

    function initEngine() {
        engine.init()
        applyConfig()
        availableSchemes = engine.inputSchemes()
        activeSchemeId = engine.inputScheme()
        refreshPredictions()
    }

    function applyConfig() {
        if (!moyuConfig) return
        engine.setUserDictionary(moyuConfig.userDictionary)
        engine.setFuzzyPinyin(moyuConfig.fuzzyPinyin)
        if (moyuConfig.inputScheme && moyuConfig.inputScheme !== engine.inputScheme()) {
            if (engine.setInputScheme(moyuConfig.inputScheme)) {
                activeSchemeId = engine.inputScheme()
            }
        }
    }

    function loadLayout() {
        if (isPasswordMode) {
            layoutObj = MoyuLayout.presetLayout(1) // 5-row with top numbers for easy password/PIN entry
            currentRows = layoutObj.rows
            return
        }
        if (!englishMode && activeSchemeId === "moyu_t9") {
            layoutObj = MoyuLayout.t9Layout()
            currentRows = layoutObj.rows
            return
        }
        if (moyuConfig && moyuConfig.keyboardLayout && moyuConfig.keyboardLayout.length > 0) {
            try {
                var col = MoyuLayout.collectionFromText(moyuConfig.keyboardLayout)
                var active = MoyuLayout.activeLayout(col)
                if (active && active.rows && active.rows.length > 0) {
                    layoutObj = active
                    currentRows = layoutObj.rows
                    return
                }
            } catch (e) {}
        }
        var preset = moyuConfig ? moyuConfig.layoutPreset : 0
        layoutObj = MoyuLayout.presetLayout(preset)
        currentRows = layoutObj.rows
    }

    function resetComposition() {
        engine.resetSearch()
        preedit = ""
        spelling = ""
        candidates = []
        candidateTotal = 0
        isPrediction = false
        maliitBridge.sendPreedit("")
        if (activePanel === "candidates") {
            activePanel = ""
        }
    }

    function refreshPredictions() {
        if (englishMode || !moyuConfig || !moyuConfig.prediction || maliitBridge.hiddenText) {
            if (preedit.length === 0) {
                candidates = []
                candidateTotal = 0
                isPrediction = false
            }
            return
        }
        if (preedit.length > 0) return
        var before = ""
        if (maliitBridge.surroundingText && maliitBridge.cursorPosition > 0) {
            before = maliitBridge.surroundingText.slice(0, maliitBridge.cursorPosition)
        }
        var list = engine.predictionList(before, 24)
        candidates = list || []
        candidateTotal = candidates.length
        isPrediction = true
    }

    function applyCompositionResult(res) {
        if (!res) return
        if (res.commit && res.commit.length > 0) {
            commitText(res.commit)
        }
        preedit = res.preedit || ""
        candidateRevision = res.revision || 0
        candidates = res.candidates || []
        candidateHasMore = !!res.hasMore
        candidateTotal = candidates.length
        isPrediction = false
        maliitBridge.sendPreedit(preedit)
        if (preedit.length === 0) {
            spelling = ""
            if (activePanel === "candidates") activePanel = ""
            refreshPredictions()
        }
    }

    function commitText(text) {
        if (!text || text.length === 0) return
        maliitBridge.sendPreedit("")
        maliitBridge.commit(text)
        if (!englishMode && !maliitBridge.hiddenText) {
            engine.recordPrediction(text)
        }
    }

    function handleCharacterKey(ch) {
        if (!ch || ch.length === 0) return
        var outChar = (shifted || capsLock) ? ch.toUpperCase() : ch
        if (shifted && !capsLock) {
            shifted = false
        }

        // Direct commit for digits/punctuation or hidden text (except T9 digits 2-9)
        if (root.isT9Mode && !maliitBridge.hiddenText) {
            if (/^[2-9]$/.test(outChar)) {
                spelling += outChar
                applyCompositionResult(engine.searchComposition(spelling, 24))
                return
            } else if (outChar === "1" && spelling.length > 0) {
                spelling += "'"
                applyCompositionResult(engine.searchComposition(spelling, 24))
                return
            }
        }
        if (maliitBridge.hiddenText || !/^[a-zA-Z]$/.test(outChar)) {
            if (preedit.length > 0) {
                var c = engine.commitComposition(false)
                if (c && c.length > 0) commitText(c)
                resetComposition()
            }
            commitText(outChar)
            return
        }

        if (englishMode) {
            if (!maliitBridge.predictionEnabled) {
                commitText(outChar)
                return
            }
            spelling += outChar
            applyCompositionResult(engine.searchComposition(spelling, 24))
        } else {
            spelling += outChar.toLowerCase()
            applyCompositionResult(engine.searchComposition(spelling, 24))
        }
    }

    function handleBackspace() {
        if (preedit.length > 0 || spelling.length > 0) {
            if (spelling.length > 0) {
                spelling = spelling.slice(0, -1)
            }
            applyCompositionResult(engine.backspaceComposition(24))
        } else {
            maliitBridge.sendKeyEvent(Qt.Key_Backspace)
        }
    }

    function handleSpace() {
        if (preedit.length > 0) {
            if (englishMode) {
                var raw = engine.commitComposition(true)
                resetComposition()
                commitText((raw || spelling) + " ")
            } else if (candidates.length > 0) {
                selectCandidate(0)
            } else {
                var c = engine.commitComposition(true)
                resetComposition()
                commitText(c)
            }
        } else {
            commitText(" ")
        }
    }

    function handleEnter() {
        if (preedit.length > 0) {
            var raw = engine.commitComposition(true)
            resetComposition()
            commitText(raw)
        } else {
            maliitBridge.sendKeyEvent(Qt.Key_Return, "\n")
        }
    }

    function selectCandidate(index) {
        if (index < 0 || index >= candidates.length) return
        if (isPrediction) {
            var word = candidates[index]
            commitText(word)
            refreshPredictions()
            return
        }
        var res = engine.selectComposition(index, 24, candidateRevision)
        applyCompositionResult(res)
        if (englishMode && res && res.commit && res.commit.length > 0) {
            commitText(" ")
        }
    }

    function toggleEnglishMode() {
        if (preedit.length > 0) {
            var raw = engine.commitComposition(true)
            resetComposition()
            commitText(raw)
        }
        englishMode = !englishMode
        engine.setEnglishMode(englishMode)
        shifted = false
        capsLock = false
        refreshPredictions()
    }

    function switchScheme(schemeId) {
        resetComposition()
        if (schemeId === "moyu_english") {
            englishMode = true
            engine.setEnglishMode(true)
            shifted = false
            capsLock = false
            loadLayout()
            activePanel = ""
            refreshPredictions()
            return
        }
        englishMode = false
        engine.setEnglishMode(false)
        if (engine.setInputScheme(schemeId)) {
            activeSchemeId = engine.inputScheme()
            if (moyuConfig) moyuConfig.inputScheme = activeSchemeId
        }
        loadLayout()
        activePanel = ""
        refreshPredictions()
    }

    function loadMoreCandidates() {
        if (isPrediction || !candidateHasMore) return
        var page = engine.candidatePage(candidates.length, 36, candidateRevision)
        if (page && page.candidates && page.candidates.length > 0) {
            candidates = candidates.concat(page.candidates)
            candidateHasMore = !!page.hasMore
            candidateTotal = candidates.length
        } else {
            candidateHasMore = false
        }
    }

    function keyWeight(key) {
        if (key.width && key.width > 0) return key.width
        if (root.isT9Mode) {
            switch (key.type) {
            case "space": return 2.2
            case "symbol":
            case "language":
            case "emoji":
            case "enter": return 1.0
            case "backspace":
            case "comma":
            case "period": return 1.0
            default: return 1.15
            }
        }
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

    function t9Letters(caption) {
        var map = {"1": "分词", "2": "ABC", "3": "DEF", "4": "GHI", "5": "JKL",
                   "6": "MNO", "7": "PQRS", "8": "TUV", "9": "WXYZ"}
        return map[caption] || ""
    }

    function displayLabel(key) {
        switch (key.type) {
        case "character":
            var cap = key.caption || ""
            if (root.isT9Mode) {
                var letters = t9Letters(cap)
                return letters.length > 0 ? letters : cap
            }
            return (shifted || capsLock) ? cap.toUpperCase() : cap
        case "shift": return capsLock ? "⇪" : "⇧"
        case "backspace": return "⌫"
        case "symbol": return "符号"
        case "comma": return (englishMode || isPasswordMode) ? "," : "，"
        case "period": return (englishMode || isPasswordMode) ? "." : "。"
        case "space": return isPasswordMode ? "Space" : (englishMode ? "English" : (activeSchemeId === "moyu_wubi86" ? "五笔86" : (activeSchemeId === "moyu_t9" ? "九键拼音" : "墨羽拼音")))
        case "enter": return "↵"
        case "emoji": return "☺"
        case "quickPhrases": return "短语"
        case "number": return "123"
        case "language": return ""
        default: return key.caption || ""
        }
    }

    Rectangle {
        id: keyboardPanel
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.totalKeyboardHeight
        color: root.bgColor

        // Top border
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: root.dividerColor
        }

        // Candidate / Toolbar Strip
        Rectangle {
            id: candidateBar
            visible: !root.isPasswordMode
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.candidateBarHeight
            color: root.barBgColor

            // Preedit badge (shown when typing)
            Rectangle {
                id: preeditBadge
                visible: root.preedit.length > 0
                anchors.left: parent.left
                anchors.leftMargin: Math.round(6 * dp)
                anchors.verticalCenter: parent.verticalCenter
                height: parent.height - Math.round(10 * dp)
                width: preeditLabel.implicitWidth + Math.round(14 * dp)
                radius: Math.round(6 * dp)
                color: root.accentColor

                Text {
                    id: preeditLabel
                    anchors.centerIn: parent
                    text: root.preedit
                    color: "#ffffff"
                    font.pixelSize: Math.round(15 * dp)
                    font.bold: true
                }
            }

            // Horizontal candidate list
            ListView {
                id: candidateList
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: preeditBadge.visible ? preeditBadge.right : parent.left
                anchors.leftMargin: Math.round(4 * dp)
                anchors.right: barActions.left
                orientation: ListView.Horizontal
                clip: true
                spacing: Math.round(4 * dp)
                model: root.candidates

                delegate: Rectangle {
                    height: candidateList.height - Math.round(8 * dp)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(Math.round(42 * dp), candText.implicitWidth + Math.round(18 * dp))
                    radius: Math.round(6 * dp)
                    color: candMa.pressed ? root.keyPressedColor : "transparent"

                    Text {
                        id: candText
                        anchors.centerIn: parent
                        textFormat: Text.StyledText
                        text: engine.candidateDisplay(modelData, Math.round(20 * dp))
                        color: index === 0 && !root.isPrediction ? root.accentColor : root.textColor
                        font.pixelSize: Math.round(18 * dp)
                    }

                    MouseArea {
                        id: candMa
                        anchors.fill: parent
                        onClicked: root.selectCandidate(index)
                    }
                }
            }

            // Right-side toolbar actions (Expand candidates + Hide keyboard)
            Row {
                id: barActions
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                spacing: 2

                Rectangle {
                    visible: root.candidates.length > 0 && !root.isPrediction
                    width: Math.round(40 * dp)
                    height: parent.height
                    color: expandMa.pressed ? root.keyPressedColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: root.activePanel === "candidates" ? "▲" : "▼"
                        color: root.subTextColor
                        font.pixelSize: Math.round(15 * dp)
                    }
                    MouseArea {
                        id: expandMa
                        anchors.fill: parent
                        onClicked: {
                            if (root.activePanel === "candidates") {
                                root.activePanel = ""
                            } else {
                                root.loadMoreCandidates()
                                root.activePanel = "candidates"
                            }
                        }
                    }
                }

                Rectangle {
                    width: Math.round(42 * dp)
                    height: parent.height
                    color: hideMa.pressed ? root.keyPressedColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "⌄"
                        color: root.subTextColor
                        font.pixelSize: Math.round(20 * dp)
                    }
                    MouseArea {
                        id: hideMa
                        anchors.fill: parent
                        onClicked: maliitBridge.requestHide()
                    }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: root.dividerColor
            }
        }

        // Main Keyboard Body
        Item {
            id: keyboardBody
            anchors.top: candidateBar.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            // Standard Key Grid
            Column {
                id: keyGrid
                visible: root.activePanel === ""
                anchors.fill: parent
                anchors.leftMargin: root.sidePadding
                anchors.rightMargin: root.sidePadding
                anchors.topMargin: root.keySpacing
                anchors.bottomMargin: root.bottomPadding
                spacing: root.keySpacing

                Repeater {
                    model: root.currentRows

                    Item {
                        id: rowItem
                        width: keyGrid.width
                        height: (keyGrid.height - root.keySpacing * (root.currentRows.length - 1)) / Math.max(1, root.currentRows.length)

                        property var rowKeys: {
                            var out = []
                            var raw = modelData.keys || []
                            for (var i = 0; i < raw.length; ++i) {
                                if (raw[i].type !== "splitSpace") out.push(raw[i])
                            }
                            return out
                        }

                        property real totalWeight: {
                            var sum = 0
                            for (var i = 0; i < rowKeys.length; ++i) {
                                sum += root.keyWeight(rowKeys[i])
                            }
                            return Math.max(1, sum)
                        }

                        Row {
                            anchors.fill: parent
                            spacing: root.keySpacing

                            Repeater {
                                model: rowItem.rowKeys

                                Rectangle {
                                    id: keyRect
                                    property var keyObj: modelData
                                    property bool isFn: keyObj.type !== "character" && keyObj.type !== "space" && keyObj.type !== "comma" && keyObj.type !== "period"
                                    property real w: root.keyWeight(keyObj)
                                    width: Math.max(1, (rowItem.width - root.keySpacing * (rowItem.rowKeys.length - 1)) * (w / rowItem.totalWeight))
                                    height: rowItem.height
                                    radius: Math.round(6 * dp)
                                    color: keyMa.pressed
                                           ? root.keyPressedColor
                                           : (keyObj.type === "enter" ? root.accentColor : (isFn ? root.fnKeyBgColor : root.keyBgColor))

                                    Text {
                                        visible: keyObj.type !== "language"
                                        anchors.centerIn: parent
                                        text: root.displayLabel(keyObj)
                                        color: root.textColor
                                        font.pixelSize: Math.round((keyObj.type === "character" ? 20 : 15) * dp)
                                        font.bold: keyObj.type === "enter" || (keyObj.type === "shift" && (root.shifted || root.capsLock))
                                    }

                                    Canvas {
                                        visible: keyObj.type === "language"
                                        anchors.centerIn: parent
                                        width: Math.round(22 * dp)
                                        height: Math.round(22 * dp)
                                        property color strokeColor: root.textColor
                                        onStrokeColorChanged: requestPaint()
                                        onPaint: {
                                            var ctx = getContext("2d")
                                            ctx.reset()
                                            ctx.strokeStyle = strokeColor
                                            ctx.lineWidth = Math.max(1.5, 1.4 * dp)
                                            var cx = width / 2
                                            var cy = height / 2
                                            var r = width * 0.42
                                            ctx.beginPath()
                                            ctx.arc(cx, cy, r, 0, Math.PI * 2)
                                            ctx.stroke()
                                            ctx.beginPath()
                                            ctx.moveTo(cx - r, cy)
                                            ctx.lineTo(cx + r, cy)
                                            ctx.moveTo(cx, cy - r)
                                            ctx.lineTo(cx, cy + r)
                                            ctx.stroke()
                                            ctx.beginPath()
                                            ctx.ellipse(cx - r * 0.5, cy - r, r, r * 2)
                                            ctx.stroke()
                                        }
                                    }

                                    Text {
                                        visible: keyObj.type === "character" && (root.isT9Mode || (keyObj.symView && keyObj.symView.length > 0))
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.topMargin: Math.round(2 * dp)
                                        anchors.rightMargin: Math.round(4 * dp)
                                        text: root.isT9Mode ? (keyObj.caption || "") : (keyObj.symView || "")
                                        color: root.subTextColor
                                        font.pixelSize: Math.round((root.isT9Mode ? 11 : 9) * dp)
                                    }

                                    Timer {
                                        id: repeatTimer
                                        interval: 80
                                        repeat: true
                                        onTriggered: {
                                            if (keyObj.type === "backspace") {
                                                root.handleBackspace()
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: keyMa
                                        anchors.fill: parent
                                        onPressed: {
                                            if (keyObj.type === "backspace") {
                                                root.handleBackspace()
                                                repeatTimer.start()
                                            }
                                        }
                                        onReleased: repeatTimer.stop()
                                        onCanceled: repeatTimer.stop()
                                        onPressAndHold: {
                                            if (keyObj.type === "language") {
                                                root.activePanel = "schemes"
                                            } else if (keyObj.type === "character" && keyObj.symView) {
                                                root.commitText(keyObj.symView)
                                            } else if (keyObj.type === "shift") {
                                                root.capsLock = !root.capsLock
                                                root.shifted = root.capsLock
                                            }
                                        }
                                        onClicked: {
                                            switch (keyObj.type) {
                                            case "character":
                                                root.handleCharacterKey(keyObj.caption)
                                                break
                                            case "shift":
                                                if (root.capsLock) {
                                                    root.capsLock = false
                                                    root.shifted = false
                                                } else {
                                                    root.shifted = !root.shifted
                                                }
                                                break
                                            case "backspace":
                                                break // handled in onPressed
                                            case "space":
                                                root.handleSpace()
                                                break
                                            case "enter":
                                                root.handleEnter()
                                                break
                                            case "comma":
                                                root.handleCharacterKey(root.englishMode ? "," : "，")
                                                break
                                            case "period":
                                                root.handleCharacterKey(root.englishMode ? "." : "。")
                                                break
                                            case "symbol":
                                                root.activePanel = "symbols"
                                                break
                                            case "emoji":
                                                root.activePanel = "emoji"
                                                break
                                            case "quickPhrases":
                                                root.activePanel = "phrases"
                                                break
                                            case "number":
                                                root.activePanel = "numbers"
                                                break
                                            case "language":
                                                root.toggleEnglishMode()
                                                break
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Expanded Candidates Panel
            Item {
                visible: root.activePanel === "candidates"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                GridView {
                    anchors.fill: parent
                    cellWidth: width / (root.isLandscape ? 6 : 4)
                    cellHeight: Math.round(44 * dp)
                    clip: true
                    model: root.candidates
                    onAtYEndChanged: if (atYEnd) root.loadMoreCandidates()

                    delegate: Rectangle {
                        width: GridView.view.cellWidth - 4
                        height: GridView.view.cellHeight - 4
                        radius: Math.round(6 * dp)
                        color: expCandMa.pressed ? root.keyPressedColor : root.keyBgColor

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.StyledText
                            text: engine.candidateDisplay(modelData, Math.round(20 * dp))
                            color: root.textColor
                            font.pixelSize: Math.round(18 * dp)
                        }
                        MouseArea {
                            id: expCandMa
                            anchors.fill: parent
                            onClicked: root.selectCandidate(index)
                        }
                    }
                }
            }

            // Symbol Picker Panel
            Item {
                visible: root.activePanel === "symbols"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                property var groups: MoyuSymbols.categories || []
                property var currentItems: (groups.length > root.symbolGroupIndex && groups[root.symbolGroupIndex].symbols)
                                           ? groups[root.symbolGroupIndex].symbols : []

                GridView {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: symFooter.top
                    anchors.bottomMargin: root.keySpacing
                    cellWidth: width / (root.isLandscape ? 10 : 7)
                    cellHeight: Math.round(42 * dp)
                    clip: true
                    model: parent.currentItems

                    delegate: Rectangle {
                        width: GridView.view.cellWidth - 4
                        height: GridView.view.cellHeight - 4
                        radius: Math.round(6 * dp)
                        color: symMa.pressed ? root.keyPressedColor : root.keyBgColor
                        Text {
                            anchors.centerIn: parent
                            text: typeof modelData === "string" ? modelData : (modelData.text || modelData.symbol || "")
                            color: root.textColor
                            font.pixelSize: Math.round(18 * dp)
                        }
                        MouseArea {
                            id: symMa
                            anchors.fill: parent
                            onClicked: root.commitText(typeof modelData === "string" ? modelData : (modelData.text || modelData.symbol || ""))
                        }
                    }
                }

                Row {
                    id: symFooter
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(40 * dp)
                    spacing: root.keySpacing

                    Rectangle {
                        width: Math.round(56 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "返回"; color: root.textColor; font.pixelSize: Math.round(14 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
                    }

                    ListView {
                        width: parent.width - Math.round(120 * dp)
                        height: parent.height
                        orientation: ListView.Horizontal
                        clip: true
                        spacing: 4
                        model: symFooter.parent.groups
                        delegate: Rectangle {
                            width: Math.max(Math.round(52 * dp), grpTxt.implicitWidth + 14)
                            height: parent.height
                            radius: Math.round(6 * dp)
                            color: index === root.symbolGroupIndex ? root.accentColor : root.fnKeyBgColor
                            Text { id: grpTxt; anchors.centerIn: parent; text: modelData.label || modelData.name || ""; color: root.textColor; font.pixelSize: Math.round(13 * dp) }
                            MouseArea { anchors.fill: parent; onClicked: root.symbolGroupIndex = index }
                        }
                    }

                    Rectangle {
                        width: Math.round(56 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "⌫"; color: root.textColor; font.pixelSize: Math.round(16 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.handleBackspace() }
                    }
                }
            }

            // Emoji Picker Panel
            Item {
                visible: root.activePanel === "emoji"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                property var groups: MoyuEmoji.categories || []
                property var currentItems: {
                    if (root.emojiGroupIndex === 0) return root.recentEmojiList || []
                    return (groups.length > root.emojiGroupIndex && groups[root.emojiGroupIndex].emoji)
                           ? groups[root.emojiGroupIndex].emoji : []
                }

                GridView {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: emojiFooter.top
                    anchors.bottomMargin: root.keySpacing
                    cellWidth: width / (root.isLandscape ? 10 : 7)
                    cellHeight: Math.round(44 * dp)
                    clip: true
                    model: parent.currentItems

                    delegate: Rectangle {
                        width: GridView.view.cellWidth - 4
                        height: GridView.view.cellHeight - 4
                        radius: Math.round(6 * dp)
                        color: emoMa.pressed ? root.keyPressedColor : "transparent"
                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.StyledText
                            text: engine.candidateDisplay(modelData, Math.round(24 * dp))
                            color: root.textColor
                            font.pixelSize: Math.round(24 * dp)
                        }
                        MouseArea {
                            id: emoMa
                            anchors.fill: parent
                            onClicked: {
                                root.commitText(modelData)
                                root.recordRecentEmoji(modelData)
                            }
                        }
                    }
                }

                Row {
                    id: emojiFooter
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(40 * dp)
                    spacing: root.keySpacing

                    Rectangle {
                        width: Math.round(56 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "返回"; color: root.textColor; font.pixelSize: Math.round(14 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
                    }

                    ListView {
                        width: parent.width - Math.round(120 * dp)
                        height: parent.height
                        orientation: ListView.Horizontal
                        clip: true
                        spacing: 4
                        model: emojiFooter.parent.groups
                        delegate: Rectangle {
                            width: Math.max(Math.round(46 * dp), eGrpTxt.implicitWidth + 12)
                            height: parent.height
                            radius: Math.round(6 * dp)
                            color: index === root.emojiGroupIndex ? root.accentColor : root.fnKeyBgColor
                            Text { id: eGrpTxt; anchors.centerIn: parent; text: modelData.label || modelData.icon || ""; color: root.textColor; font.pixelSize: Math.round(13 * dp) }
                            MouseArea { anchors.fill: parent; onClicked: root.emojiGroupIndex = index }
                        }
                    }

                    Rectangle {
                        width: Math.round(56 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "⌫"; color: root.textColor; font.pixelSize: Math.round(16 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.handleBackspace() }
                    }
                }
            }

            // Quick Phrases Picker Panel
            Item {
                visible: root.activePanel === "phrases"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                property var phraseGroups: MoyuPhrases.parseGroups ? MoyuPhrases.parseGroups(moyuConfig ? moyuConfig.quickPhrases : "") : [{name: "默认", phrases: ["谢谢，放门口", "好的知道了"]}]
                property var currentPhrases: (phraseGroups.length > root.phraseGroupIndex && phraseGroups[root.phraseGroupIndex].phrases)
                                             ? phraseGroups[root.phraseGroupIndex].phrases : []

                ListView {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: phraseFooter.top
                    anchors.bottomMargin: root.keySpacing
                    clip: true
                    spacing: 4
                    model: parent.currentPhrases

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: Math.round(42 * dp)
                        radius: Math.round(6 * dp)
                        color: phMa.pressed ? root.keyPressedColor : root.keyBgColor
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: Math.round(12 * dp)
                            text: modelData
                            elide: Text.ElideRight
                            color: root.textColor
                            font.pixelSize: Math.round(16 * dp)
                        }
                        MouseArea {
                            id: phMa
                            anchors.fill: parent
                            onClicked: {
                                root.commitText(modelData)
                                root.activePanel = ""
                            }
                        }
                    }
                }

                Row {
                    id: phraseFooter
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(40 * dp)
                    spacing: root.keySpacing

                    Rectangle {
                        width: Math.round(56 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "返回"; color: root.textColor; font.pixelSize: Math.round(14 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
                    }
                }
            }

            // Number Pad Panel
            Item {
                visible: root.activePanel === "numbers"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                GridView {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: numFooter.top
                    anchors.bottomMargin: root.keySpacing
                    cellWidth: width / 5
                    cellHeight: height / 2
                    model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
                    delegate: Rectangle {
                        width: GridView.view.cellWidth - 4
                        height: GridView.view.cellHeight - 4
                        radius: Math.round(6 * dp)
                        color: numMa.pressed ? root.keyPressedColor : root.keyBgColor
                        Text { anchors.centerIn: parent; text: modelData; color: root.textColor; font.pixelSize: Math.round(22 * dp) }
                        MouseArea { id: numMa; anchors.fill: parent; onClicked: root.commitText(modelData) }
                    }
                }

                Row {
                    id: numFooter
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(40 * dp)
                    spacing: root.keySpacing
                    Rectangle {
                        width: Math.round(72 * dp); height: parent.height; radius: Math.round(6 * dp); color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "返回"; color: root.textColor; font.pixelSize: Math.round(14 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
                    }
                    Rectangle {
                        width: Math.round(72 * dp); height: parent.height; radius: Math.round(6 * dp); color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "⌫"; color: root.textColor; font.pixelSize: Math.round(16 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.handleBackspace() }
                    }
                }
            }

            // Scheme & Keyboard Switcher Panel (Long-press globe key)
            Item {
                visible: root.activePanel === "schemes"
                anchors.fill: parent
                anchors.margins: root.keySpacing

                ListView {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: schemeFooter.top
                    anchors.bottomMargin: root.keySpacing
                    clip: true
                    spacing: root.keySpacing
                    model: root.availableSchemes

                    delegate: Rectangle {
                        property bool isCurrent: (modelData.id === "moyu_english" && root.englishMode)
                                                 || (!root.englishMode && modelData.id === root.activeSchemeId)
                        width: ListView.view.width
                        height: Math.round(42 * dp)
                        radius: Math.round(6 * dp)
                        color: schMa.pressed ? root.keyPressedColor
                                             : (isCurrent ? root.accentColor : root.keyBgColor)
                        Text {
                            anchors.centerIn: parent
                            text: (modelData.name || modelData.id) + (parent.isCurrent ? " ✓" : "")
                            color: root.textColor
                            font.pixelSize: Math.round(16 * dp)
                        }
                        MouseArea {
                            id: schMa
                            anchors.fill: parent
                            onClicked: root.switchScheme(modelData.id)
                        }
                    }
                }

                Row {
                    id: schemeFooter
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(40 * dp)
                    spacing: root.keySpacing

                    Rectangle {
                        width: Math.round(72 * dp)
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text { anchors.centerIn: parent; text: "取消"; color: root.textColor; font.pixelSize: Math.round(14 * dp) }
                        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
                    }

                    Rectangle {
                        width: parent.width - Math.round(72 * dp) - root.keySpacing
                        height: parent.height
                        radius: Math.round(6 * dp)
                        color: root.fnKeyBgColor
                        Text {
                            anchors.centerIn: parent
                            text: "切换回系统键盘 (Lomiri)"
                            color: root.textColor
                            font.pixelSize: Math.round(14 * dp)
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: maliitBridge.switchToSystemKeyboard()
                        }
                    }
                }
            }
        }
    }
}
