// SPDX-License-Identifier: GPL-3.0-or-later
.pragma library

var defaultPhrases = ["谢谢，放门口", "好的知道了"]

function cleanPhrases(phrases, existing) {
    var result = []
    for (var index = 0; index < phrases.length; ++index) {
        var phrase = phrases[index]
        if (typeof phrase === "string" && phrase.trim().length > 0 && existing.indexOf(phrase) < 0) {
            result.push(phrase)
            existing.push(phrase)
        }
    }
    return result
}

function decodeGroups(text) {
    var defaults = [{id: "default", name: "默认", phrases: defaultPhrases.slice()}]
    if (!text || text.trim().length === 0)
        return defaults
    try {
        var value = JSON.parse(text)
        if (Array.isArray(value))
            return [{id: "default", name: "默认", phrases: cleanPhrases(value, [])}]
        if (!value || value.version !== 2 || !Array.isArray(value.groups) || value.groups.length === 0)
            return defaults
        var groups = []
        var existing = []
        for (var index = 0; index < value.groups.length; ++index) {
            var group = value.groups[index]
            if (!group || typeof group.id !== "string" || group.id.length === 0 ||
                    groupIndex(groups, group.id) >= 0 || typeof group.name !== "string" ||
                    group.name.trim().length === 0 || !Array.isArray(group.phrases))
                return defaults
            groups.push({id: group.id, name: group.name, phrases: cleanPhrases(group.phrases, existing)})
        }
        return groups
    } catch (error) {
        return defaults
    }
}

function encodeGroups(groups) {
    if (groups.length === 1 && groups[0].id === "default" && groups[0].name === "默认")
        return JSON.stringify(groups[0].phrases)
    return JSON.stringify({version: 2, groups: groups})
}

function decode(text) {
    var groups = decodeGroups(text)
    var phrases = []
    for (var index = 0; index < groups.length; ++index)
        phrases = phrases.concat(groups[index].phrases)
    return phrases
}

function groupIndex(groups, id) {
    for (var index = 0; index < groups.length; ++index) {
        if (groups[index].id === id)
            return index
    }
    return -1
}

function phraseGroupIndex(groups, phrase) {
    for (var index = 0; index < groups.length; ++index) {
        if (groups[index].phrases.indexOf(phrase) >= 0)
            return index
    }
    return -1
}

function validateGroupName(name, groups, originalId) {
    if (!name || name.trim().length === 0 || name.trim().length > 32)
        return "分组名称需要 1—32 个字符"
    for (var index = 0; index < groups.length; ++index) {
        if (groups[index].id !== originalId && groups[index].name === name.trim())
            return "已存在同名分组"
    }
    return ""
}

function validate(text, phrases, originalPhrase) {
    if (typeof text !== "string" || text.trim().length === 0)
        return "请输入常用短语"
    if (text !== originalPhrase && phrases.indexOf(text) >= 0)
        return "已存在相同的常用短语"
    return ""
}
