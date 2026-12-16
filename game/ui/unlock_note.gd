## Task 67 (the cards' levels; the lead's item 4: «где игрок узнаёт, что открылось»):
## what the run opened between runs - the ceiling of the cards' levels, the styles'
## rungs, the crossings (the opening curve, `meta/unlock_stage`, the author's
## stretched one: «4 яруса + босс»). Its place: the run's summary over the shelter
## (SummaryPlate), the moment the run is told - a strip under its head, «ОТКРЫТО» in
## our UI's ochre (Palette.UI_HEAD) and the openings in the paper's cream, one line.
## None opened: nothing shown, no room taken.
## The summary's keys (the levels' core, game-developer's 67.3а): "unlocked" - the
## lines of what opened (the core's words), or "unlock_from" / "unlock_to" - the
## stage before and after the run, its lines by STAGE_KEYS (every stage passed).
## No class_name: preload("res://ui/unlock_note.gd").
extends PanelContainer

const TITLE_KEY := &"UNLOCK_TITLE"
## Each stage's opening, the stretched curve (docs/tasks/67_card_levels.md, the
## author 16.12): 1 the Three-faced one - level 2; 2 the Brigade - the rungs; 3 tier
## 3's boss - level 3 of the verbs and the neutral cards; 4 tier 4's or the roof -
## the crossings and all the madness.
const STAGE_KEYS: Array[StringName] = [&"", &"UNLOCK_STAGE_1", &"UNLOCK_STAGE_2", &"UNLOCK_STAGE_3", &"UNLOCK_STAGE_4"]
const STAGE_WORDS: Array[String] = ["", "ур. 2 у всех карт и модулей", "ступени стилей", "ур. 3 у глаголов и нейтральных карт", "пересечения и всё безумие"]
const SEP := "  ·  "

var _title: Label
var _words: Label


func _init() -> void:
	name = "UnlockNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.panel_box(Palette.UI_HEAD, Color(Palette.UI_HEAD, 0.12), 1)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	add_theme_stylebox_override(&"panel", box)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	_title = PauseOverlay.ink_label(_word(TITLE_KEY, "ОТКРЫТО"), UiStyle.FONT_BODY, Palette.UI_HEAD, true)
	_title.name = "Title"
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_title)
	_words = PauseOverlay.ink_label("", UiStyle.FONT_BODY, PauseOverlay.PAPER)
	_words.name = "Words"
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_words)
	visible = false


## Shows what `summary` says the run opened; hidden with nothing.
func show_for(summary: Dictionary) -> void:
	var lines := lines_of(summary)
	_words.text = SEP.join(lines)
	visible = not lines.is_empty()


## The words shown ("" hidden).
func text() -> String:
	return "%s %s" % [_title.text, _words.text] if visible else ""


## What `summary` opened, a line each: its "unlocked", else its stages' lines.
static func lines_of(summary: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for line in summary.get("unlocked", []):
		if not str(line).is_empty():
			out.append(str(line))
	if not out.is_empty() or not summary.has("unlock_to"):
		return out
	var from := clampi(int(summary.get("unlock_from", 0)), 0, STAGE_KEYS.size() - 1)
	var to := clampi(int(summary.get("unlock_to", 0)), 0, STAGE_KEYS.size() - 1)
	for stage in range(from + 1, to + 1):
		out.append(_word(STAGE_KEYS[stage], STAGE_WORDS[stage]))
	return out


static func _word(key: StringName, fallback: String) -> String:
	var text := Strings.of(key)
	return fallback if text == String(key) else text
