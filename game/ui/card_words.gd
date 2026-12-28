## The words of a thing's card (rules §8яяг.26): «Берёт: рывок» and «Даёт: стена» in a row, the lines apart when it has no
## room for both. A word whose other half is in the build (`words` - run/run_build.gd's) stands on a plate; a bare one
## promises nothing bad, the hero may do it himself. The choice of cards and the pause's «Прокачка» both show it. No class_name: preload("res://ui/card_words.gd").
extends RefCounted

const NODE := "Words"
const TEXTS := &"BUILD"
const WORD_TEXTS := &"BUILD_WORD"
const ORDER: Array[String] = ["takes", "gives"]
const GAP := 14
const WORD_GAP := 5
## The plate's room at the word's sides.
const PLATE_PAD := 6.0


## The row of `words` (a card's "words": a row's key -> {word: paired}) in `ink`, the paired ones on their plates.
static func row(words: Dictionary, ink: Color) -> HFlowContainer:
	var out := HFlowContainer.new()
	out.name = NODE
	out.alignment = FlowContainer.ALIGNMENT_CENTER
	out.add_theme_constant_override(&"h_separation", GAP)
	out.add_theme_constant_override(&"v_separation", 0)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ORDER:
		if words.has(key):
			var said: Dictionary = words[key]
			out.add_child(_group(key, said, ink))
	return out


static func _group(key: String, said: Dictionary, ink: Color) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.name = key.capitalize()
	group.add_theme_constant_override(&"separation", WORD_GAP)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(UiStyle.label(Strings.of(Strings.key_of(TEXTS, key)), UiStyle.FONT_SMALL, Palette.UI_HEAD))
	for word: StringName in said:
		var last: bool = word == said.keys()[-1]
		var paired: bool = said[word]
		var comma := "" if last or paired else ","  # A plate parts it from the next one itself.
		var label := UiStyle.label(Strings.of(Strings.key_of(WORD_TEXTS, word)) + comma, UiStyle.FONT_SMALL, ink)
		label.name = String(word)
		if paired:
			label.add_theme_stylebox_override(&"normal", _plate())
		group.add_child(label)
	return group


static func _plate() -> StyleBoxFlat:
	var box := UiStyle.chip_box(Palette.UI_HEAD)
	box.content_margin_left = PLATE_PAD
	box.content_margin_right = PLATE_PAD
	box.content_margin_top = 0.0
	box.content_margin_bottom = 0.0
	return box
