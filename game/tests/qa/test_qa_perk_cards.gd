## Acceptance, rules §8яяг, §8яс.11 (docs/tasks/129_chamber_build.md): the words of the perks whose numbers changed on
## 29 December, at their three levels - the same in the choice (an elite's, the radio's), in the accountant's exchange and
## in the pause, whole on a screen of 1600 x 900.
extends "res://tests/resident_case.gd"

const BUILD := preload("res://ui/pause_build_screen.gd")
const FRAME := Vector2i(1600, 900)
const LEVELS: Array[int] = [1, 2, 3]

## What each card says at levels 1, 2, 3.
const SAYS: Dictionary[StringName, Array] = {
	&"arson_two": ["Удар канистр сильнее на 20%.", "Удар канистр сильнее на 40%. Огонь сильнее на 8%.", "Удар канистр сильнее на 60%. Огонь сильнее на 15%."],
	&"arson_trail": ["8 урона рывком, полоса горит 3 с.", "12 урона рывком, полоса горит 3,6 с.", "16 урона рывком, полоса горит 4,2 с."],
	&"arson_spread": ["двоих ближайших. 6 урона и огонь, до 4 м.", "двоих ближайших. 9 урона и огонь, до 4 м.", "двоих ближайших. 12 урона и огонь, до 4 м."],
	&"chain_heir": ["двоих ближайших. 15 урона и оглушение на 1 с, до 6 м.", "двоих ближайших. 20 урона и оглушение на 1 с, до 6 м.", "двоих ближайших. 25 урона и оглушение на 1 с, до 6 м."],
	&"wave_hurt": ["Удар слабее на 20%. Волна: 70% урона, раз в 8 с.", "Удар слабее на 30%. Волна: 85% урона, раз в 7 с.", "Удар слабее на 40%. Волна: 100% урона, раз в 6 с."],
	&"hammer": ["в 4 м вокруг: 60% урона", "в 4 м вокруг: 70% урона", "в 4,5 м вокруг: 80% урона"],
}
## The same as a level up: the numbers that grow, «было → станет»; a line longer than before as it is.
const RISES: Dictionary[StringName, Array] = {
	&"arson_two": ["Удар канистр сильнее на 40%. Огонь сильнее на 8%.", "Удар канистр сильнее на 40 → 60%. Огонь сильнее на 8 → 15%."],
	&"arson_trail": ["8 → 12 урона рывком, полоса горит 3 → 3,6 с", "12 → 16 урона рывком, полоса горит 3,6 → 4,2 с"],
	&"arson_spread": ["6 → 9 урона", "9 → 12 урона"],
	&"chain_heir": ["15 → 20 урона", "20 → 25 урона"],
	&"wave_hurt": ["слабее на 20 → 30%. Волна: 70 → 85% урона, раз в 8 → 7 с", "слабее на 30 → 40%. Волна: 85 → 100% урона, раз в 7 → 6 с"],
	&"hammer": ["в 4 м вокруг: 60 → 70% урона", "в 4 → 4,5 м вокруг: 70 → 80% урона"],
}
const DRUMS: Array[Array] = [
	[&"arson", &"arson_two", &"arson_trail", &"arson_spread", &"rail"],
	[&"chain", &"chain_heir", &"rail"],
	[&"wave", &"wave_hurt", &"rail"],
]

var _size_was: Vector2i = Vector2i.ZERO
## The cards the pause has shown large.
var _seen: Dictionary[StringName, bool] = {}


func pin() -> void:
	super()
	_size_was = tree.root.size
	tree.root.size = FRAME


func cleanup() -> void:
	tree.root.size = _size_was
	super()


## The drum of the run holds `layout`, its passives under test at `level`.
func _hold(layout: Array, level: int) -> void:
	var ids: Array[StringName] = []
	ids.assign(layout)
	var held := _drum().drum
	var cap := held.level_cap
	held.setup_augments(ids)
	held.level_cap = cap  # The tier's ceiling: a drum laid anew begins at 1.
	for id in ids:
		while SAYS.has(id) and held.level_of(id) < level:
			if not held.raise_level(id, level):
				break
		check(not SAYS.has(id) or held.level_of(id) == level, "control: `%s` at %d" % [id, level])
	Events.drum_changed.emit()


func _cards() -> CardChoiceScreen:
	return _scene.overlay.screen(&"cards") as CardChoiceScreen


## The card of `id` on the open screen says `line`, all its words within it and it within the screen.
func _says(id: StringName, line: String, about: String) -> void:
	var screen := _cards()
	check(screen.is_open(), "%s: the cards are up" % about)
	for index in screen.cards().size():
		if StringName(str(screen.cards()[index]["id"])) != id:
			continue
		var button := screen.card_button(index)
		var shown := button.find_child("Line", true, false) as Label
		check(shown.text.replace("\u00a0", " ").contains(line), "%s: «%s» in «%s»" % [about, line, shown.text])
		check(screen.get_viewport_rect().encloses(button.get_global_rect()), "%s: the card on the screen: %s" % [about, button.get_global_rect()])
		_holds_its_words(button, about)
		return
	check(false, "%s: there is a card" % about)


func _holds_its_words(holder: Control, about: String) -> void:
	var room := holder.get_global_rect()
	for node in holder.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree():
			continue
		check(room.grow(1.0).encloses(label.get_global_rect()), "%s: within it «%s» %s in %s" % [about, label.text, label.get_global_rect(), room])
		check(label.get_visible_line_count() >= label.get_line_count(), "%s: whole «%s»" % [about, label.text])


## §8ш.10: she takes a module as it stands, then shows the others a level up.
func test_the_exchange_says_the_same() -> bool:
	await _meet(&"chip_keeper", 118600)
	for layout in DRUMS:
		for level in LEVELS:
			_hold(layout, level)
			_take()
			await frames(3)
			for id: StringName in layout:
				if SAYS.has(id):
					var line: String = SAYS[id][level - 1]
					_says(id, line, "given, `%s` at %d" % [id, level])
			check(_offer.choose(&"rail"), "control: the rail is given")
			await frames(3)
			for id: StringName in layout:
				if level < 3 and RISES.has(id):
					var rise: String = RISES[id][level - 1]
					_says(id, rise, "raised, `%s` from %d" % [id, level])
			_offer.choose(layout[0] as StringName)
			await frames(2)
			await _enter_his_room(&"chip_keeper")
	return true


## The elite's and the radio's choice (§8ш.3): a new one at 1; the same card a level up.
func test_the_choice_says_the_same() -> bool:
	await _meet(&"radio", 118600)
	var rewards := _director.services.rewards
	for layout in DRUMS:
		for id: StringName in layout:
			if not SAYS.has(id):
				continue
			_hold([layout[0], Drum.EMPTY], 1)
			rewards.open_augment_choice([id] as Array[StringName])
			await frames(3)
			var line: String = SAYS[id][0]
			_says(id, line, "new, `%s`" % id)
			_cards().close()
			_offer = null
			tree.paused = false
	return true


## The pause's «Прокачка»: what is held, at its level.
func test_the_pause_says_the_same() -> bool:
	await _meet(&"radio", 118600)
	var pause := tree.get_first_node_in_group(PauseOverlay.GROUP) as PauseOverlay
	for layout in DRUMS:
		for level in LEVELS:
			_hold(layout, level)
			_director.run.upgrades = {&"hammer": level} as Dictionary[StringName, int]
			pause.set_paused(true)
			pause.open_build()
			await frames(3)
			var build := pause.find_children("*", "Control", true, false).filter(func(node: Node) -> bool: return node is BUILD)[0] as BUILD
			for node in build.find_children("*", "Button", true, false):
				var button := node as Button
				if not button.is_visible_in_tree() or button.focus_mode == Control.FOCUS_NONE:
					continue
				button.grab_focus()
				await frames(1)
				var id := build.shown_id()
				if not SAYS.has(id):
					continue
				var about := "the pause, `%s` at %d" % [id, level]
				var shown := build.find_child("Line", true, false) as Label
				var line: String = SAYS[id][level - 1]
				check(shown.text.replace("\u00a0", " ").contains(line), "%s: «%s» in «%s»" % [about, line, shown.text])
				check(build.get_viewport_rect().encloses(shown.get_global_rect()), "%s: on the screen %s" % [about, shown.get_global_rect()])
				_seen[id] = true
			pause.set_paused(false)
			await frames(2)
	check_eq(_seen.keys().size(), SAYS.size(), "control: each was shown: %s" % [_seen])
	return true
