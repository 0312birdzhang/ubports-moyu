.pragma library

var characterFields = ["caption", "captionShifted", "symView", "symView2",
                       "accents", "accentsShifted"]
var keyTypes = ["character", "shift", "backspace", "symbol", "comma",
                "period", "space", "splitSpace", "enter", "emoji", "quickPhrases", "number", "language"]
var presetNames = ["经典四行", "数字五行", "宽按键五行", "用户自定义"]
var builtinIds = ["builtin-0", "builtin-1", "builtin-2"]
var presetDescriptions = ["熟悉的 QWERTY 字母顺序，符号和数字通过符号键切换。",
                          "在经典布局上增加独立数字行，方便输入数字。",
                          "字母分成四行，每行最多八个按键，适合需要更大触摸区域的用户。",
                          "自定义方案可以独立命名、保存和切换，也可新增行和按键。"]
var keyNames = ["字符", "大写切换", "退格", "符号切换", "逗号",
                "句号", "空格", "横屏分割空格", "回车", "Emoji 表情", "常用短语", "数字", "中英文切换"]

function copy(value) {
    return JSON.parse(JSON.stringify(value))
}

function keyLabel(key) {
    var labels = {shift: "⇧", backspace: "⌫", symbol: "符号", comma: "，",
                  period: "。", space: "空格", splitSpace: "分割", enter: "↵", emoji: "😀",
                  quickPhrases: "短语", number: "数字", language: "中/英"}
    return key.caption || labels[key.type] || ""
}

function accentsFor(caption, shifted) {
    var accents = {a: "aāáǎà", e: "eēéěè", i: "iīíǐì", o: "oōóǒò",
                   u: "uūúǔù", v: "vüǖǘǚǜ"}[caption.toLowerCase()] || ""
    return shifted ? accents.toUpperCase() : accents
}

function defaultLayout() {
    var letters = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
    var symbols = ["1234567890", "*#+-（）—…%", "“”；：、！？"]
    var symbols2 = [["@", "/", "\\", "~", "^", "_", "¥", "€", "$", "£"],
                    ["§", "=", "〈", "〉", "(", ")", "《", "》", "&"],
                    ["'", "\"", ";", ":", "·", "!", "?"]]
    var rows = []
    for (var row = 0; row < letters.length; ++row) {
        var keys = []
        if (row === 2)
            keys.push({type: "shift"})
        for (var index = 0; index < letters[row].length; ++index) {
            keys.push({type: "character", caption: letters[row][index],
                       symView: symbols[row][index], symView2: symbols2[row][index]})
        }
        if (row === 2)
            keys.push({type: "backspace"})
        rows.push({splitIndex: row === 1 ? 5 : -1, keys: keys})
    }
    rows.push({splitIndex: 4, keys: [{type: "symbol"}, {type: "language", caption: ""},
                                   {type: "comma"}, {type: "space", caption: ""},
                                   {type: "splitSpace"}, {type: "period"},
                                   {type: "emoji", caption: ""}, {type: "enter"}]})
    return {version: 1, rows: rows, controlsMigrated: true}
}

function presetLayout(index) {
    var layout = defaultLayout()
    if (index === 1 || index === 2) {
        layout.rows[3] = {splitIndex: 4, keys: [{type: "symbol"}, {type: "emoji"},
            {type: "quickPhrases"}, {type: "space"}, {type: "splitSpace"}, {type: "enter"}]}
    }
    if (index === 1) {
        var numbers = []
        for (var number = 0; number < 10; ++number) {
            var caption = String((number + 1) % 10)
            numbers.push({type: "character", caption: caption, symView: caption, symView2: caption})
        }
        layout.rows.unshift({splitIndex: 5, keys: numbers})
    } else if (index === 2) {
        var characters = []
        for (var rowIndex = 0; rowIndex < 3; ++rowIndex) {
            for (var keyIndex = 0; keyIndex < layout.rows[rowIndex].keys.length; ++keyIndex) {
                var key = layout.rows[rowIndex].keys[keyIndex]
                if (key.type === "character")
                    characters.push(key)
            }
        }
        var rows = []
        var lengths = [7, 7, 6, 6]
        var offset = 0
        for (var row = 0; row < lengths.length; ++row) {
            var keys = characters.slice(offset, offset + lengths[row])
            offset += lengths[row]
            if (row === 3) {
                keys.unshift({type: "shift"})
                keys.push({type: "backspace"})
            }
            rows.push({splitIndex: Math.ceil(keys.length / 2), keys: keys})
        }
        rows.push(layout.rows[3])
        layout.rows = rows
    } else if (index === presetNames.length - 1) {
        layout.custom = true
    }
    return layout
}

function englishLayout() {
    var layout = defaultLayout()
    for (var rowIndex = 0; rowIndex < 3; ++rowIndex) {
        for (var keyIndex = 0; keyIndex < layout.rows[rowIndex].keys.length; ++keyIndex) {
            var key = layout.rows[rowIndex].keys[keyIndex]
            if (key.type === "character") {
                key.accents = ""
                key.accentsShifted = ""
            }
        }
    }
    layout.rows[3] = {splitIndex: 4, keys: [{type: "symbol"}, {type: "language"},
        {type: "character", caption: ",", captionShifted: ",", symView: ",", symView2: ",", fixedWidth: true},
        {type: "space"}, {type: "splitSpace"},
        {type: "character", caption: ".", captionShifted: ".", symView: ".", symView2: ".", fixedWidth: true},
        {type: "enter"}]}
    return layout
}

function t9Layout() {
    var rows = [
        {splitIndex: 2, keys: [
            {type: "character", caption: "1", captionShifted: "1", symView: "1", symView2: "，", accents: "1，。？！、：；", accentsShifted: "1，。？！、：；"},
            {type: "character", caption: "2", captionShifted: "2", symView: "2", symView2: "@", accents: "2abc", accentsShifted: "2ABC"},
            {type: "character", caption: "3", captionShifted: "3", symView: "3", symView2: "/", accents: "3def", accentsShifted: "3DEF"},
            {type: "backspace"}
        ]},
        {splitIndex: 2, keys: [
            {type: "character", caption: "4", captionShifted: "4", symView: "4", symView2: "~", accents: "4ghi", accentsShifted: "4GHI"},
            {type: "character", caption: "5", captionShifted: "5", symView: "5", symView2: "^", accents: "5jkl", accentsShifted: "5JKL"},
            {type: "character", caption: "6", captionShifted: "6", symView: "6", symView2: "_", accents: "6mno", accentsShifted: "6MNO"},
            {type: "comma"}
        ]},
        {splitIndex: 2, keys: [
            {type: "character", caption: "7", captionShifted: "7", symView: "7", symView2: "¥", accents: "7pqrs", accentsShifted: "7PQRS"},
            {type: "character", caption: "8", captionShifted: "8", symView: "8", symView2: "€", accents: "8tuv", accentsShifted: "8TUV"},
            {type: "character", caption: "9", captionShifted: "9", symView: "9", symView2: "$", accents: "9wxyz", accentsShifted: "9WXYZ"},
            {type: "period"}
        ]},
        {splitIndex: 3, keys: [
            {type: "symbol"},
            {type: "language", caption: ""},
            {type: "space", caption: ""},
            {type: "splitSpace"},
            {type: "emoji", caption: ""},
            {type: "enter"}
        ]}
    ]
    return {version: 1, rows: rows, controlsMigrated: true}
}

function presetIndex(layout) {
    var definition = withQuickPhrasesKey(layout)
    delete definition.controlsMigrated
    var text = JSON.stringify(definition)
    for (var index = 0; index < presetNames.length - 1; ++index) {
        var preset = presetLayout(index)
        delete preset.controlsMigrated
        if (text === JSON.stringify(preset))
            return index
    }
    return presetNames.length - 1
}

function withEmojiKey(layout) {
    var result = copy(layout)
    if (result.rows.length === 0)
        return result
    for (var rowIndex = 0; rowIndex < result.rows.length; ++rowIndex) {
        var keys = result.rows[rowIndex].keys
        for (var keyIndex = 0; keyIndex < keys.length; ++keyIndex) {
            if (keys[keyIndex].type === "emoji")
                return result
        }
    }
    var row = result.rows[result.rows.length - 1]
    var insertionIndex = 0
    for (var index = 0; index < row.keys.length; ++index) {
        if (row.keys[index].type === "symbol") {
            insertionIndex = index + 1
            break
        }
    }
    row.keys.splice(insertionIndex, 0, {type: "emoji"})
    if (row.splitIndex > 0 && insertionIndex <= row.splitIndex)
        row.splitIndex += 1
    return result
}

function withQuickPhrasesKey(layout) {
    if (layout.controlsMigrated === true)
        return copy(layout)
    var result = withEmojiKey(layout)
    if (result.rows.length === 0)
        return result
    result.controlsMigrated = true
    for (var rowIndex = 0; rowIndex < result.rows.length; ++rowIndex) {
        for (var keyIndex = 0; keyIndex < result.rows[rowIndex].keys.length; ++keyIndex) {
            if (result.rows[rowIndex].keys[keyIndex].type === "quickPhrases")
                return result
        }
    }
    var row = result.rows[result.rows.length - 1]
    for (var index = row.keys.length - 1; index >= 0; --index) {
        var key = row.keys[index]
        if (key.type === "period") {
            row.keys.splice(index, 1)
            if (row.splitIndex > index)
                row.splitIndex -= 1
        }
    }
    for (var index = 0; index < row.keys.length; ++index) {
        var key = row.keys[index]
        if (key.type === "comma") {
            key.type = "quickPhrases"
            delete key.caption
            return result
        }
    }
    var insertionIndex = 0
    for (var index = 0; index < row.keys.length; ++index) {
        if (row.keys[index].type === "symbol")
            insertionIndex = index + 1
        if (row.keys[index].type === "emoji") {
            insertionIndex = index + 1
            break
        }
    }
    row.keys.splice(insertionIndex, 0, {type: "quickPhrases"})
    if (row.splitIndex > 0 && insertionIndex <= row.splitIndex)
        row.splitIndex += 1
    return result
}

function validateKey(key) {
    if (!key || keyTypes.indexOf(key.type) < 0)
        return "存在不支持的按键类型"
    if (key.type === "character" &&
            (typeof key.caption !== "string" || key.caption.length < 1 || key.caption.length > 8))
        return "字符键需要 1—8 个字符"
    for (var fieldIndex = 0; fieldIndex < characterFields.length; ++fieldIndex) {
        var field = characterFields[fieldIndex]
        if (key.type !== "character" && field !== "caption" && key[field] !== undefined)
            return "该按键类型只支持显示文字"
        if (key[field] !== undefined &&
                (typeof key[field] !== "string" || key[field].length > 64))
            return "按键文字需要为不超过 64 个字符的字符串"
    }
    if (key.implicitWidth !== undefined &&
            (typeof key.implicitWidth !== "number" || !isFinite(key.implicitWidth) ||
             key.implicitWidth <= 0 || key.implicitWidth > 2000))
        return "按键宽度需要大于 0，最多 2000 像素"
    if (key.fixedWidth !== undefined &&
            (key.type !== "character" || typeof key.fixedWidth !== "boolean"))
        return "固定宽度只适用于字符键"
    return ""
}

function validate(layout, allowIncomplete) {
    if (!layout || layout.version !== 1 || !Array.isArray(layout.rows))
        return "布局需要 version 为 1，并包含 rows 数组"
    if (layout.controlsMigrated !== undefined && typeof layout.controlsMigrated !== "boolean")
        return "controlsMigrated 需要为布尔值"
    if ((!allowIncomplete && layout.rows.length < 1) || layout.rows.length > 6)
        return "键盘需要 1—6 行按键"
    var required = {backspace: false, space: false, enter: false}
    for (var rowIndex = 0; rowIndex < layout.rows.length; ++rowIndex) {
        var row = layout.rows[rowIndex]
        if (!row || !Array.isArray(row.keys) || (!allowIncomplete && row.keys.length < 1) || row.keys.length > 24)
            return "第 " + (rowIndex + 1) + " 行需要 1—20 个按键，可另加表情、常用短语、数字和语言切换键"
        if (row.splitIndex !== undefined &&
                (typeof row.splitIndex !== "number" || row.splitIndex % 1 !== 0 ||
                 row.splitIndex < -1 || row.splitIndex > row.keys.length))
            return "splitIndex 需要为 -1 或该行的分割位置"
        if (row.separateButtonSizes !== undefined && typeof row.separateButtonSizes !== "boolean")
            return "separateButtonSizes 需要为布尔值"
        var additionalControls = {}
        for (var keyIndex = 0; keyIndex < row.keys.length; ++keyIndex) {
            var key = row.keys[keyIndex]
            var keyError = validateKey(key)
            if (keyError.length > 0)
                return "第 " + (rowIndex + 1) + " 行第 " + (keyIndex + 1) + " 个按键的设置有误。" + keyError
            if (key.type === "emoji" || key.type === "quickPhrases" || key.type === "number" || key.type === "language")
                additionalControls[key.type] = true
            if (required.hasOwnProperty(key.type))
                required[key.type] = true
        }
        if (row.keys.length > 20 + Object.keys(additionalControls).length)
            return "第 " + (rowIndex + 1) + " 行最多 20 个按键，可另加表情、常用短语、数字和语言切换键"
    }
    var missing = []
    for (var type in required) {
        if (!required[type])
            missing.push(keyNames[keyTypes.indexOf(type)])
    }
    if (!allowIncomplete && missing.length > 0)
        return "缺少必要按键。" + missing.join("、")
    return ""
}

function decode(text) {
    if (!text || text.trim().length === 0)
        return null
    var layout = JSON.parse(text)
    if (layout && layout.version === 2) {
        var active = activeLayout(collectionFromText(text))
        return active
    }
    var error = validate(layout)
    if (error.length > 0)
        throw new Error(error)
    return withQuickPhrasesKey(layout)
}

function profileIndex(collection, id) {
    for (var index = 0; index < collection.profiles.length; ++index) {
        if (collection.profiles[index].id === id)
            return index
    }
    return -1
}

function validateProfileName(name, collection, id) {
    if (typeof name !== "string" || name.trim().length < 1 || name.trim().length > 32)
        return "方案名称需要 1—32 个字符"
    for (var index = 0; index < collection.profiles.length; ++index) {
        var profile = collection.profiles[index]
        if (profile && typeof profile.name === "string" &&
                profile.id !== id && profile.name.trim() === name.trim())
            return "已有同名方案，请使用其他名称"
    }
    if (presetNames.slice(0, builtinIds.length).indexOf(name.trim()) >= 0)
        return "该名称已用于内置方案，请使用其他名称"
    return ""
}

function validateCollection(collection) {
    if (!collection || collection.version !== 2 || !Array.isArray(collection.profiles))
        return "方案列表格式无效"
    var ids = Object.create(null)
    for (var index = 0; index < collection.profiles.length; ++index) {
        var profile = collection.profiles[index]
        if (!profile || typeof profile.id !== "string" || profile.id.length < 1 ||
                profile.id.length > 64 || builtinIds.indexOf(profile.id) >= 0 ||
                Object.prototype.hasOwnProperty.call(ids, profile.id))
            return "自定义方案标识无效或重复"
        ids[profile.id] = true
        var error = validateProfileName(profile.name, collection, profile.id)
        if (error.length === 0)
            error = validate(profile.layout)
        if (error.length > 0)
            return "方案“" + (profile.name || "未命名") + "”的设置有误。" + error
    }
    if (builtinIds.indexOf(collection.active) < 0 && profileIndex(collection, collection.active) < 0)
        return "当前使用的方案不存在"
    if (collection.draft !== undefined) {
        var draft = collection.draft
        if (!draft || typeof draft.id !== "string" || draft.id.length < 1 || draft.id.length > 64 ||
                builtinIds.indexOf(draft.id) >= 0 || typeof draft.name !== "string")
            return "方案草稿格式无效"
        var draftError = validate(draft.layout, true)
        if (draftError.length > 0)
            return "方案草稿的设置有误。" + draftError
    }
    return ""
}

function collectionFromText(text) {
    var collection = {version: 2, active: builtinIds[0], profiles: []}
    if (!text || text.trim().length === 0)
        return collection
    var value = JSON.parse(text)
    if (value && value.version === 2) {
        var collectionError = validateCollection(value)
        if (collectionError.length > 0)
            throw new Error(collectionError)
        for (var index = 0; index < value.profiles.length; ++index)
            value.profiles[index].layout = withQuickPhrasesKey(value.profiles[index].layout)
        return value
    }
    var error = validate(value)
    if (error.length > 0)
        throw new Error(error)
    var preset = presetIndex(value)
    if (preset < builtinIds.length) {
        collection.active = builtinIds[preset]
    } else {
        collection.active = "legacy-custom"
        collection.profiles.push({id: collection.active, name: "自定义方案 1", layout: withQuickPhrasesKey(value)})
    }
    return collection
}

function activeLayout(collection) {
    var builtin = builtinIds.indexOf(collection.active)
    if (builtin >= 0)
        return builtin === 0 ? null : presetLayout(builtin)
    return collection.profiles[profileIndex(collection, collection.active)].layout
}

function nextProfileName(collection) {
    var number = 1
    while (validateProfileName("自定义方案 " + number, collection, "").length > 0)
        number += 1
    return "自定义方案 " + number
}

function newProfileId() {
    return "custom-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 10)
}

function keyProperties(key) {
    var properties = {}
    var fields = characterFields.concat(["implicitWidth", "fixedWidth"])
    for (var index = 0; index < fields.length; ++index) {
        var field = fields[index]
        if (key[field] !== undefined)
            properties[field] = key[field]
    }
    if (key.type !== "character" && properties.caption === "")
        delete properties.caption
    return properties
}

function rowSplitIndex(row) {
    var spaceIndex = -1
    var splitSpaceIndex = -1
    for (var index = 0; index < row.keys.length; ++index) {
        if (row.keys[index].type === "space" && spaceIndex < 0)
            spaceIndex = index
        if (row.keys[index].type === "splitSpace" && splitSpaceIndex < 0)
            splitSpaceIndex = index
    }
    if (splitSpaceIndex >= 0)
        return spaceIndex >= 0 && spaceIndex < splitSpaceIndex ? splitSpaceIndex : splitSpaceIndex + 1
    return row.splitIndex === undefined ? -1 : row.splitIndex
}

function withLetterRows(first, second, third) {
    var letters = [first.toLowerCase(), second.toLowerCase(), third.toLowerCase()]
    if (letters[0].length !== 10 || letters[1].length !== 9 || letters[2].length !== 7)
        throw new Error("快捷编辑的三行需要分别包含 10、9、7 个字母")
    if (letters.join("").split("").sort().join("") !== "abcdefghijklmnopqrstuvwxyz")
        throw new Error("快捷编辑需要包含全部 26 个英文字母，每个字母出现一次")
    var layout = defaultLayout()
    for (var row = 0; row < letters.length; ++row) {
        var offset = row === 2 ? 1 : 0
        for (var index = 0; index < letters[row].length; ++index)
            layout.rows[row].keys[index + offset].caption = letters[row][index]
    }
    return layout
}
