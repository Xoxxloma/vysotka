## Acceptance, task 48.7 (the author: «диалоги всех в убежище переписать… меньше коротких фраз и
## больше литературности, без этих предложений по 2 слова и нейрослопа, не „ПРЕДМЕТ А, а ПРЕДМЕТ Б“»;
## on the sample: «фразы стали лучше, можно так оставить»; the scriptwriter's 751a0395) with rules
## 8як.7б (the talk window: a line up to ~200 signs shown whole, the teacher's long lines not split).
## - The shelter's talks (TALK_*): no sentences of one or two words in a row - but Рыжий's answers
##   (TALK_HERO_*), short by his character (the task's note).
## - The longest line of the shelter's talks fits the talk window whole at 1600 x 900.
## - «не X, а Y»: no rule a machine can read without false alarms («не помню, а ведь…» is no
##   contrast) - the lines that look like it are printed as a NOTE for a human eye.
## The table's keys and their count as before: the talks' tests (test_qa_talk20, test_qa_talks27).
extends "res://tests/qa/qa_base.gd"

const STRINGS_CSV := "res://text/strings.csv"
## A short sentence: this many words or fewer.
const SHORT_WORDS := 2
const WINDOW_SIGNS := 200
const FRAME := Vector2i(1600, 900)


## The table's TALK_ rows: [[key, text], ...].
static func _talks() -> Array[Array]:
	var out: Array[Array] = []
	var file := FileAccess.open(STRINGS_CSV, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 2 and row[0].begins_with("TALK_"):
			out.append([row[0], row[1]])
	return out


static func _sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var found := RegEx.create_from_string("[^.!?…]+[.!?…]+|[^.!?…]+$").search_all(text.strip_edges())
	for each in found:
		var sentence := each.get_string().strip_edges()
		if not sentence.is_empty():
			out.append(sentence)
	return out


static func _words(sentence: String) -> int:
	return RegEx.create_from_string("[А-Яа-яЁёA-Za-z0-9\\-]+").search_all(sentence).size()


## The author: no sentences of one or two words in a row (the three's lines; Рыжий's own short).
func test_no_short_sentences_in_a_row() -> bool:
	var talks := _talks()
	check(talks.size() >= 200, "control: the shelter's talks in the table: %d" % talks.size())
	var telegraph := PackedStringArray()
	var looks_like := PackedStringArray()
	var contrast := RegEx.create_from_string("(?<![А-Яа-яЁё])[Нн]е\\s[^.!?…]{1,60}?[,—–]\\s*а(?![А-Яа-яЁё])")
	for row in talks:
		var key := String(row[0])
		var text := String(row[1])
		if contrast.search(text) != null:
			looks_like.append(key)
		if key.begins_with("TALK_HERO_"):
			continue
		var sentences := _sentences(text)
		for index in range(1, sentences.size()):
			if _words(sentences[index - 1]) <= SHORT_WORDS and _words(sentences[index]) <= SHORT_WORDS:
				telegraph.append("%s: «%s %s»" % [key, sentences[index - 1], sentences[index]])
				break
	check(telegraph.is_empty(), "48.7 no sentences of one or two words in a row: %s" % [telegraph])
	print("NOTE 48.7 lines with «не …, а …» for a human read (%d): %s" % [looks_like.size(), ", ".join(looks_like)])
	return true


## §8як.7б: the longest line of the shelter's talks (those the window shows: not the entry lines'
## bubbles) shown whole in the talk window at 1600 x 900 - every line of it visible, the window in
## the frame.
func test_the_longest_line_fits_the_talk_window() -> bool:
	var longest := ""
	var longest_key := ""
	for row in _talks():
		var key := String(row[0])
		if key.contains("_IN_"):
			continue
		if String(row[1]).length() > longest.length():
			longest = String(row[1])
			longest_key = key
	print("NOTE §8як.7б the longest talk line: %s, %d signs" % [longest_key, longest.length()])
	check(longest.length() <= WINDOW_SIGNS, "§8як.7б a talk line up to ~200 signs: %s %d" % [longest_key, longest.length()])
	var was := tree.root.size
	tree.root.size = FRAME
	await start_main(48701, {&"run/basement": 1.0, &"story/intro": 0.0})
	await physics_frames(3)
	var panel := tree.get_first_node_in_group(TalkPanel.GROUP) as TalkPanel
	check(panel != null, "control: the talk window")
	if panel != null:
		panel.show_speaker(&"teacher", "Учитель", longest, longest.length(), "E — дальше · Esc — уйти")
		await frames(3)
		var line := panel.get(&"_line") as Label
		check(line != null and line.is_visible_in_tree(), "control: its line shown")
		if line != null:
			var all := line.get_line_count()
			var seen := line.get_visible_line_count()
			check(seen >= all, "§8як.7б the longest line whole: %d of %d lines seen" % [seen, all])
			check(not line.clip_text and line.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "§8як.7б no cut of its text")
			var box := panel.get(&"_box") as Control
			var rect := box.get_global_rect() if box != null else Rect2()
			check(box != null and rect.position.y >= 0.0 and rect.end.y <= FRAME.y + 0.5 and rect.end.x <= FRAME.x + 0.5, "§8як.7б the window in the frame: %s" % rect)
			check(line.get_global_rect().end.y <= rect.end.y + 0.5, "§8як.7б its line inside the window")
			check_eq(panel.line_text(), longest, "control: the window says the whole line")
	tree.root.size = was
	await finish()
	return true
