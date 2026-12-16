## Acceptance, rules §8яч.4-6 (task 62.3, cd8864f8, fd101711; the author: «кажется всю эту механику должны
## рассказывать в убежище и где то в настройках еще раз объясняться»):
## - §8яч.6: «Как это работает» - a button of the pause right after «Управление» and the sixth tab of the
##   settings; 23 sections in the rule's order (бой … смерть), the titles on the left, the picked one's text
##   on the right, another title picked - its text;
## - §8яч.4: each of the three - four explanations (teacher: drum, chambers, cards, the ladder; engineer:
##   modules, reflash, armour, trophies after the Trio; doctor: implant psychosis, cobalt, the ampoule, the
##   breakdown), opening by returns 1-4, right after the meeting, before the other talks; each said once - not
##   in the round again, its mark kept as a round begins anew;
## - §8яч.5: «Напомни» in his menu once one is heard - his question, an answer of the hero's for each heard and
##   «Ничего.»; a choice says it again, no answers of the hero's in it.
## The talks by the game's own file (dialogues.json) through ShelterTalks, the save a QA file of its own; the
## menu in the real shelter (main.tscn, the basement).
extends "res://tests/qa/qa_base.gd"

## §8яч.6: the sections' order, by the words of each title. The 16th, «редкость» in §8яч.6, is the cards' levels
## since task 67 (§8яь.1: the rarity gone, its place the levels; 67.4's «Уровни»; R-107 asks §8яч.6's word).
const SECTIONS: Array[Array] = [
	["бой"], ["барабан"], ["случайн", "выстрел"], ["камор", "осечк"], ["модул"], ["перепрош"], ["психоз"],
	["ступен"], ["кобальт"], ["ампул"], ["срыв"], ["фантом"], ["брон", "враг"], ["брон", "геро"], ["улучшен"],
	["уровн"], ["стил"], ["трофе"], ["комнат"], ["норм"], ["лом"], ["убежищ"], ["смерт"],
]
const THREE: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
var META_PATH: String = qa_meta_path("explain62")


func _meta_fresh() -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _meta_done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


static func _titles(view: Node) -> Array[String]:
	var out: Array[String] = []
	var list := view.find_child("Titles", true, false)
	if list != null:
		for child in list.get_children():
			if child is Button:
				out.append((child as Button).text.to_lower())
	return out


func _check_sections(view: Node, where: String) -> void:
	var titles := _titles(view)
	check_eq(titles.size(), SECTIONS.size(), "§8яч.6 %s: 23 sections: %s" % [where, titles])
	for i in mini(titles.size(), SECTIONS.size()):
		var words: Array = SECTIONS[i]
		check(words.all(func(w: String) -> bool: return titles[i].contains(w)), "§8яч.6 %s: section %d «%s» is the rule's %s" % [where, i + 1, titles[i], words])


func test_how_it_works_in_the_pause_and_the_settings() -> bool:
	await start_main(62301, {&"run/structure": 1.0})
	await stage()
	await press_key(KEY_ESCAPE)
	await frames(2)
	var pause := main.get_node(^"PauseOverlay") as PauseOverlay
	var buttons: Array[String] = []
	for node in pause.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and String(node.name) in ["Resume", "Build", "Controls", "Help", "Settings", "ToMenu"]:
			buttons.append(String(node.name))
	check(buttons.find("Help") == buttons.find("Controls") + 1 and buttons.find("Help") > 0, "§8яч.6 «Как это работает» right after «Управление»: %s" % [buttons])
	var help := pause.find_child("Help", true, false) as Button
	check(help != null and help.text == "Как это работает", "§8яч.6 its word: «%s»" % (help.text if help != null else "none"))
	if help != null:
		await click(help)
		await frames(3)
	check(pause.is_help_open(), "§8яч.6 a click opens «Как это работает»")
	var view := pause.help_screen().find_child("HelpView", true, false)
	check(view != null, "control: the sections' view")
	if view != null:
		_check_sections(view, "the pause")
		var first := String(view.call(&"text"))
		var titles := view.find_child("Titles", true, false)
		var cobalt := titles.get_child(8) as Button if titles != null and titles.get_child_count() > 8 else null
		check(not first.is_empty(), "§8яч.6 the first section's text on the right")
		if cobalt != null:
			await click(cobalt)
			await frames(2)
			var said := String(view.call(&"text"))
			check(not said.is_empty() and said != first, "§8яч.6 «Кобальт в крови» picked: its own text")
			check(said.to_lower().contains("кобальт"), "§8яч.1 its text speaks of cobalt: «%s»" % said.left(80))
	await press_key(KEY_ESCAPE)
	await frames(2)
	# The settings: the sixth tab.
	var settings := pause.find_child("Settings", true, false) as Button
	if pause.is_help_open() or not pause.is_paused():
		await press_key(KEY_ESCAPE)
		await frames(2)
	if settings != null:
		await click(settings)
		await frames(3)
	var screen := main.find_child("SettingsScreen", true, false)
	check(screen != null and bool(screen.get(&"visible")), "control: the settings open from the pause")
	if screen != null:
		var tab: Button = screen.call(&"tab", &"help")
		check(tab != null and tab.text.to_lower().contains("как это работает"), "§8яч.6 the settings' tab «Как это работает»: «%s»" % (tab.text if tab != null else "none"))
		var tabs: Array[Button] = []
		for id: StringName in [&"audio", &"screen", &"controls", &"access", &"language", &"help"]:
			tabs.append(screen.call(&"tab", id))
		check(tab != null and tabs.find(tab) == 5, "§8яч.6 it is the sixth tab")
		if tab != null:
			await click(tab)
			await frames(3)
			var page_view := screen.find_child("HelpView", true, false)
			check(page_view != null and page_view.is_visible_in_tree(), "§8яч.6 its page the same sections")
			if page_view != null:
				_check_sections(page_view, "the settings")
	await finish()
	return true


## §8яч.4: by returns 1-4 the three's explanations right after the meeting, each once, the round's talks after.
func test_the_three_explain_once_each_by_their_returns() -> bool:
	_meta_fresh()
	Dialogues.reload()
	var topics := {
		&"teacher": 4, &"engineer": 4, &"doctor": 4,
	}
	for who: StringName in THREE:
		var heard: Array[String] = []
		var after_meet: Array[String] = []
		var firsts: Array[String] = []
		for returns in 5:
			if returns > 0:
				MetaStore.add_story_return()
			# A return: his talks one after another while new ones come.
			for i in 3:
				var conv := ShelterTalks.next_conv(who)
				var id := str(conv.get("id", ""))
				if id.is_empty():
					break
				if i == 0 and returns > 0:
					firsts.append(id)
				after_meet.append(id)
				if id.begins_with("how_"):
					heard.append(id)
		var explained := after_meet.filter(func(id: String) -> bool: return id.begins_with("how_"))
		check_eq(explained.size(), int(topics[who]) - (1 if who == &"engineer" else 0), "§8яч.4 %s: his explanations by returns 1-4 (the engineer's trophies after the Trio): %s" % [who, after_meet])
		check_eq(explained, _unique(explained), "§8яч.4 %s: each once, never in the round again: %s" % [who, after_meet])
		# Each return that opens one: it comes first, before the round's talks.
		var opening := int(topics[who]) - (1 if who == &"engineer" else 0)
		for r in mini(opening, firsts.size()):
			check(firsts[r].begins_with("how_"), "§8яч.4 %s: on return %d his new explanation first: %s" % [who, r + 1, firsts])
		for id: String in heard:
			check(ShelterTalks.heard_conv(who, id), "§8яч.4 %s: «%s» marked heard" % [who, id])
		_meta_fresh()
	_meta_done()
	return true


static func _unique(ids: Array) -> Array:
	var out: Array = []
	for id: Variant in ids:
		if not out.has(id):
			out.append(id)
	return out


## §8яч.5: «Напомни» - none before one is heard; after: his question, an answer per heard and «Ничего.»; said
## again whole with no answers of the hero's in it; in the shelter's menu of the three.
func test_remind_the_heard_ones() -> bool:
	_meta_fresh()
	Dialogues.reload()
	for who: StringName in THREE:
		check(ShelterTalks.remind(who).is_empty(), "§8яч.5 %s: nothing heard - no «Напомни»" % who)
	MetaStore.add_story_return()
	var said: Array[String] = []
	for i in 3:
		var id := str(ShelterTalks.next_conv(&"teacher").get("id", ""))
		if id.begins_with("how_"):
			said.append(id)
	check(not said.is_empty(), "control: the teacher explained on his first return: %s" % [said])
	var remind := ShelterTalks.remind(&"teacher")
	var lines: Array = remind.get("lines", [])
	var ask: Dictionary = lines[0] if not lines.is_empty() else {}
	var answers: Array = (ask.get("answers", []) as Array).map(func(a: Dictionary) -> String: return tr(StringName(str(a["text"]))))
	check_eq(answers.size(), said.size() + 1, "§8яч.5 an answer of the hero's for each heard and «Ничего.»: %s" % [answers])
	check(not answers.is_empty() and answers.back() == "Ничего.", "§8яч.5 the last «Ничего.»: %s" % [answers])
	if not said.is_empty():
		var again := ShelterTalks.conv_again(&"teacher", said[0])
		check(not again.is_empty() and again.all(func(line: Dictionary) -> bool: return (line.get("answers", []) as Array).is_empty()), "§8яч.5 said again whole, no answers in it (%d lines)" % again.size())
	# The shelter's menu: «Напомни» there for the teacher.
	MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
	await start_main(62302, {&"run/basement": 1.0, &"run/structure": 1.0, &"meta/perks": 1.0})
	var teacher: Node3D = null
	for wait in 120:
		await physics_frames(1)
		for ally in director.get_allies():
			if ally.who == &"teacher":
				teacher = ally
		if teacher != null:
			break
	check(teacher != null, "control: the teacher in the shelter (%d of the three there)" % director.get_allies().size())
	if teacher != null:
		player.call(&"teleport", teacher.call(&"talk_from") + Vector3(0.0, 0.0, 0.3))
		await physics_frames(3)
		await frames(1)
		var items: Array = overlay.ally_menu.shown().get("items", [])
		check(items.has("Напомни"), "§8яч.5 the teacher's menu holds «Напомни»: %s" % [items])
	await finish()
	_meta_done()
	return true
