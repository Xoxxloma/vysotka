## The words of a thing's card (rules §8яяг.26): «Берёт: рывок» and «Даёт: стена» in a row, the lines apart when it has no
## room for both. A word whose other half is in the build is lit (`words` - run/run_build.gd's), the others dim. The choice
## of cards and the pause's «Прокачка» both show it. No class_name: preload("res://ui/card_words.gd").
extends RefCounted

const NODE := "Words"
const TEXTS := &"BUILD"
const WORD_TEXTS := &"BUILD_WORD"
const ORDER: Array[String] = ["takes", "gives"]
const GAP := 14
const WORD_GAP := 5


## The row of `words` (a card's "words": a row's key -> {word: lit}) with the lit ones in `lit`, the others in `dim`.
static func row(words: Dictionary, lit: Color, dim: Color) -> HFlowContainer:
	var out := HFlowContainer.new()
	out.name = NODE
	out.alignment = FlowContainer.ALIGNMENT_CENTER
	out.add_theme_constant_override(&"h_separation", GAP)
	out.add_theme_constant_override(&"v_separation", 0)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ORDER:
		if words.has(key):
			var said: Dictionary = words[key]
			out.add_child(_group(key, said, lit, dim))
	return out


static func _group(key: String, said: Dictionary, lit: Color, dim: Color) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.name = key.capitalize()
	group.add_theme_constant_override(&"separation", WORD_GAP)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(UiStyle.label(Strings.of(Strings.key_of(TEXTS, key)), UiStyle.FONT_SMALL, Palette.UI_HEAD))
	for word: StringName in said:
		var last: bool = word == said.keys()[-1]
		var label := UiStyle.label(Strings.of(Strings.key_of(WORD_TEXTS, word)) + ("" if last else ","), UiStyle.FONT_SMALL, lit if said[word] else dim)
		label.name = String(word)
		group.add_child(label)
	return group
