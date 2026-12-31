## Extension probe «a second voice in a neighbour's talk» (rules §8ш.8; docs/engineering.md §14 П4): someone by him
## breaks in on his lines. Green means, with no file of the game edited: a row given at run time (what it comes after,
## who says it, its lines) is heard in his talk, his deal, after it and at every return - by its own plate, with his
## portrait while it has none of its own; of several lines at one place none comes twice till all are said; the other
## neighbours' talks stay as they were.
extends TestCase

const STAGE_CUE := preload("res://core/stage_cue.gd")
const WHO := ResidentEvents.MOONSHINE
const PROBE := "PROBE_NAME"
const ROWS: Dictionary[String, Array] = {
	"TALK_1": [PROBE, "PROBE_TALK"], "LINE_2": [PROBE, "PROBE_DEAL"], "OPT_1": [PROBE, "PROBE_TAKEN"],
	NeighbourTalks.GREET_ANY: [PROBE, "PROBE_GREET_1", "PROBE_GREET_2", "PROBE_GREET_3"], "AGAIN": [PROBE, "PROBE_AGAIN"],
}

var _table: Translation


func cleanup() -> void:
	NeighbourTalks.take(WHO)
	if _table != null:
		TranslationServer.remove_translation(_table)
	_table = null
	Input.action_release(&"interact")
	super()


func _give() -> void:
	_table = Translation.new()
	_table.locale = TranslationServer.get_locale()
	_table.add_message(ResidentEvents.key(WHO, PROBE), "Аппарат")
	for at: String in ROWS:
		for part: String in ROWS[at].slice(1):
			_table.add_message(ResidentEvents.key(WHO, part), "Слова %s." % part)
	TranslationServer.add_translation(_table)
	NeighbourTalks.give(WHO, ROWS)


static func _said(part: String) -> String:
	return Strings.of(ResidentEvents.key(WHO, part))


static func _texts(entries: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for entry in entries:
		var text: String = entry["text"]
		out.append(text)
	return out


static func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func test_a_second_voice_breaks_in_where_its_row_says() -> bool:
	var before := _texts(NeighbourTalks.opening(WHO, _rng(), NeighbourTalks.TALK))
	var other := _texts(NeighbourTalks.opening(ResidentEvents.SNITCH, _rng(), NeighbourTalks.TALK))
	_give()
	var talk := NeighbourTalks.opening(WHO, _rng(), NeighbourTalks.TALK)
	var want := before.duplicate()
	want.insert(1, _said("PROBE_TALK"))
	want.append(_said("PROBE_DEAL"))
	check_eq(_texts(talk), want, "his talk whole, its lines after his TALK_1 and his LINE_2")
	var plate: String = talk[1]["name"]
	var picture: StringName = talk[1]["who"]
	var hero: bool = talk[1]["hero"]
	check_eq(plate, "Аппарат", "its own plate")
	check_eq(picture, NeighbourTalks.portrait_of(WHO), "with no portrait of its own: his")
	check(not hero, "no hero's line")
	check_eq(_texts(NeighbourTalks.after(WHO, &"opt_1", &"")), [_said("PROBE_TAKEN"), _said("AFTER_1")] as Array[String], "the deal taken: its word, then his")
	check_eq(_texts(NeighbourTalks.again(WHO, &"", _rng())), [_said("AGAIN"), _said("PROBE_AGAIN")] as Array[String], "back after the deal: his short line, then its")
	check_eq(_texts(NeighbourTalks.opening(ResidentEvents.SNITCH, _rng(), NeighbourTalks.TALK)), other, "another's talk as it was")
	NeighbourTalks.take(WHO)
	check_eq(_texts(NeighbourTalks.opening(WHO, _rng(), NeighbourTalks.TALK)), before, "taken back: his talk as before")
	return true


func test_its_greetings_go_round_with_no_repeat() -> bool:
	_give()
	var rng := _rng()
	var count := ROWS[NeighbourTalks.GREET_ANY].size() - 1
	for lap in 2:
		var heard: Array[String] = []
		for visit in count:
			var texts := _texts(NeighbourTalks.opening(WHO, rng, NeighbourTalks.GREET))
			check_eq(texts.size(), 4, "his greeting, its line, his deal, its word on it: %s" % [texts])
			check(texts[1].begins_with("Слова PROBE_GREET_"), "its line after his greeting: %s" % texts[1])
			check(not heard.has(texts[1]), "lap %d: none twice till all are said: %s" % [lap, texts[1]])
			heard.append(texts[1])
	return true


## The lines after a deal on the stage: each on its speaker's plate, E to the next, the last over by itself; no deals.
func test_the_lines_after_a_deal_are_shown_in_turn() -> bool:
	_give()
	var panel := TalkPanel.new()
	add_node(panel)
	var talk := ResidentTalk.new()
	add_node(talk)
	await frames(1)
	var ends: Array[bool] = []
	var deals: Array[bool] = []
	var cue := STAGE_CUE.new(STAGE_CUE.TALK)
	cue.title = _said("NAME")
	cue.portrait = NeighbourTalks.portrait_of(WHO)
	cue.say = STAGE_CUE.SAY_ENTRIES
	cue.finished.connect(func(skipped: bool) -> void: ends.append(skipped))
	talk.play(cue)
	check(talk.is_waiting(), "control: the deals open")
	cue.lines_done.connect(func() -> void: deals.append(true))
	cue.after(NeighbourTalks.after(WHO, &"opt_1", &""))
	check_eq([panel.name_text(), panel.line_text()], ["Аппарат", _said("PROBE_TAKEN")], "its word first, on its plate")
	# The line typed whole, then E: the next.
	await seconds(1.0)
	check(not talk.is_typing(), "control: the line typed")
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await frames(2)
	check_eq([panel.name_text(), panel.line_text()], [_said("NAME"), _said("AFTER_1")], "then his, on his")
	check(ends.is_empty(), "not over before the last line")
	await seconds(ResidentTalk.AFTER_SEC + 0.5)
	check_eq(ends.size(), 1, "over by itself after the last, once")
	check(not panel.is_shown(), "the window shut")
	check(deals.is_empty(), "no deals after it")
	return true
