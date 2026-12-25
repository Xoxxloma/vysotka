## Rules §8ш.10, no empty deals: every resident, met in every state a hero may come to him in, has a row to take, and a
## row taken changes what its button says - each number of it, no other. The button's text is the oracle: what a row
## does is read off its words, never off the deal's code.
extends "res://tests/resident_case.gd"

const SOURCE := &"test_resident_states"
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")
const DAMAGE := &"module/damage_scale"
const COOLDOWN := &"player/dash_cooldown"
## The states: the run's scrap, the hero's health (1, whole), psychosis over the cobalt, a drum of its first module or
## full with an overclocked one, the upgrades taken; each of these with each of WHEN.
const STATES := {
	"scrap": [0, 17, 250], "hale": [false, true], "psychosis": [0.0, 50.0], "full": [false, true],
	"cards": ["none", "at their cap", "may grow"],
}
## The stage of the levels' opening and the fights ahead.
const WHEN: Array[Dictionary] = [{"stage": 0, "fights": 0}, {"stage": 1, "fights": 1}, {"stage": 2, "fights": 6}, {"stage": 3, "fights": 0}, {"stage": 4, "fights": 1}]
const COBALT := 30.0
## The rows that open what has its own tests: the swap's list, the competition.
const ELSEWHERE: Array[String] = ["moonshine/opt_2", "foreman/opt_1"]
## What a card come at once gives by itself: its own words, not the row's.
const OF_A_CARD: Array[String] = ["hp", "hp_max", "damage", "dashes", "sooner"]
## The screen's width the buttons must fit, its panel's frame off it.
const SCREEN := 1600.0

var _at: int = 1
var _first: StringName = &""
var _opened: StringName = &""
var _texts: Dictionary[String, bool] = {}
var _signs: Dictionary[String, RegEx] = {}


func _tier() -> int:
	return _at


## The game's defaults: the tier is each test's own (_walk).
func pinned() -> Dictionary:
	return {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_texts.clear()
	super()


## The number after `pattern`'s sign in `text`; 0 with none.
func _said_of(pattern: String, text: String) -> float:
	if not _signs.has(pattern):
		_signs[pattern] = RegEx.create_from_string(pattern)
	var found := _signs[pattern].search(text)
	if found == null:
		return 0.0
	var number := found.get_string(found.get_group_count()).to_float()
	return -number if found.get_string(1) == "−" else number


## What the row of `text` promises to one in the state `was` (_now's fields), the rule's own bounds kept: health to its
## most and never under 1, psychosis never under the cobalt.
func _promised(text: String, was: Dictionary[String, float]) -> Dictionary[String, float]:
	var hp := was["hp"]
	var most := was["hp_max"]
	var over := was["psychosis"] - was["cobalt"]
	var out: Dictionary[String, float] = {}
	out["scrap"] = _said_of("([+−])(\\d+) лома", text) + roundf(_said_of("лом забега (−)(\\d+) %", text) * was["scrap"] / 100.0)
	out["hp_max"] = _said_of("максимум здоровья ([+−])(\\d+)", text)
	var heal := _said_of("([+−])(\\d+) здоровья", text) + _said_of("здоровье (\\+)(\\d+) %", text) * most / 100.0
	out["hp"] = clampf(heal, 1.0 - hp, most - hp) + (out["hp_max"] if out["hp_max"] > 0.0 else minf(most + out["hp_max"] - hp, 0.0))
	out["cobalt"] = _said_of("кобальт (\\+)(\\d+)", text)
	out["psychosis"] = maxf(_said_of("психоз ([+−])(\\d+)", text), -over) + maxf(out["cobalt"] - over, 0.0)
	out["alarm"] = _said_of("тревога яруса ([+−])(\\d+)", text)
	out["armor_max"] = _said_of("броня (\\+)(\\d+)", text)
	out["armor"] = out["armor_max"]
	out["damage"] = _said_of("урон (?:модулей|остальных) (\\+)(\\d+) %", text) / 100.0
	out["fists"] = _said_of("урон кулаков (\\+)(\\d+) %", text) / 100.0
	out["dashes"] = _said_of("(\\+)(\\d+) рыв", text)
	out["sooner"] = _said_of("возвращается на ()(\\d+)%", text) / 100.0
	out["rush"] = _said_of("следующие ()(\\d+) бо", text)
	out["waves"] = 1.0 if text.contains("на волну больше") or text.contains("+1 волна") else 0.0
	out["bare"] = 1.0 if text.contains("элита без щита") else 0.0
	out["held"] = 1.0 if text.contains("психоз не растёт") else 0.0
	out["silent"] = 1.0 if text.contains("молчит") else 0.0
	out["cards"] = 1.0 if text.contains("случайное улучшение") or text.contains("одно улучшение на выбор: уровень +1") else 0.0
	out["modules"] = -1.0 if text.contains("один уходит из барабана, другой") else 0.0
	return out


func _now() -> Dictionary[String, float]:
	var run := _director.run
	var drum := _drum()
	var cards := 0
	for id: StringName in run.upgrades:
		cards += run.card_level(id)
	return {
		"scrap": run.scrap, "hp": _health().hp, "hp_max": _health().max_hp, "psychosis": drum.psychosis_total(), "cobalt": drum.psychosis_floor(),
		"alarm": run.alarm_shift, "armor_max": _health().max_armor, "armor": _health().armor, "damage": Tuning.f(DAMAGE, 1.0),
		"fists": run.punch_tier, "dashes": roundi(Tuning.f(Hero.DASH_CHARGES, Knob.default_of(Hero.DASH_CHARGES))), "sooner": 1.0 - Tuning.f(COOLDOWN, 1.0) / Knob.default_of(COOLDOWN),
		"rush": run.rush_fights, "waves": run.extra_waves, "bare": run.bare_elites, "held": 0.0 if _grows() else 1.0,
		"silent": 0.0 if drum.drum.muted == ModuleDb.NONE else 1.0, "cards": cards, "modules": drum.drum.module_ids().size(),
	}


## Psychosis goes up when something adds to it (tried and put back).
func _grows() -> bool:
	var psychosis := _drum().psychosis
	var was := psychosis.accumulated
	var added := psychosis.add(1.0, _drum().drum.module_ids(), false)
	psychosis.accumulated = was
	return added > 0.0


## The hero comes to him as `state` has it, nothing of the deals before on him.
func _lay(state: Dictionary) -> void:
	var run := _director.run
	var full: bool = state["full"]
	var over: float = state["psychosis"]
	Tuning.remove_modifiers(ResidentDeal.SOURCE)
	run.scrap = state["scrap"]
	run.unlock_stage = state["stage"]
	for field: StringName in [&"alarm_shift", &"extra_waves", &"bare_elites", &"rush_fights"]:
		run.set(field, 0)
	for field: StringName in [&"max_hp", &"armor", &"punch_tier"]:
		run.set(field, 0.0)
	run.upgrades.clear()
	if state["cards"] != "none":
		var grown: bool = state["cards"] == "at their cap"
		for id: StringName in Upgrades.pool().filter(func(each: StringName) -> bool: return Upgrades.LEVELS.has_levels(each)).slice(0, 3):
			run.upgrades[id] = Upgrades.LEVELS.cap(id) if grown else 1
	_director.services.rewards.apply_reward_modifiers()
	_load(full)
	var psychosis := _drum().psychosis
	psychosis.hold(false)
	psychosis.floor_level = COBALT
	psychosis.accumulated = COBALT + over
	_health().hp = _health().max_hp if state["hale"] else 1.0
	_health().armor = 0.0
	var ahead: int = state["fights"]
	for room: Dictionary in _director.plan().rooms.slice(run.room, -1):
		room["type"] = Tiers.SKIRMISH if ahead > 0 else Tiers.REST
		ahead -= 1


func _load(full: bool) -> void:
	var drum := _drum().drum
	drum.muted = ModuleDb.NONE
	for chamber in drum.chamber_count():
		if not drum.is_empty_chamber(chamber):
			drum.exchange(chamber, Drum.EMPTY)
	drum.install(0, _first)
	if full:
		var actives := ModuleDb.augment_actives().filter(func(id: StringName) -> bool: return id != _first)
		for chamber in range(1, drum.chamber_count()):
			var id: StringName = ModuleDb.passive_ids()[chamber] if chamber % 2 == 0 else actives[chamber]
			drum.install(chamber, id, chamber == 1)
	drum.hammer = 0


## Every state there is, each a value a key of STATES.
static func _every_state() -> Array[Dictionary]:
	var out: Array[Dictionary] = WHEN.duplicate()
	for key: String in STATES:
		var more: Array[Dictionary] = []
		for state: Dictionary in out:
			for value: Variant in STATES[key]:
				more.append(state.merged({key: value}))
		out = more
	return out


## The residents of tier `at`, each in every state, each row of his taken.
func _walk(at: int) -> void:
	_at = at
	Tuning.add_modifier(SOURCE, &"run/start_tier", Tuning.Op.SET, float(at))
	var states := _every_state()
	for id: StringName in ResidentEvents.ids().filter(func(each: StringName) -> bool: return NeighbourTalks.is_neighbour(each) and ResidentEvents.def(each).tier == at):
		if _director == null:
			await _meet(id, 119000)
			_first = _drum().drum.module_ids()[0]
			# No screen: a choice of the deal's own falls to its first card, the run's stays open to be read.
			for line: Dictionary in _director.offer_due.get_connections():
				var heard: Callable = line["callable"]
				_director.offer_due.disconnect(heard)
			_director.offer_due.connect(func(offer: Offer) -> void:
				_opened = offer.opens
				_upgrades.assign(offer.options()))
		else:
			await _enter_his_room(id)
		var wrong := 0
		for state in states:
			wrong += _try(id, state)
			if wrong > 3:
				break  # The rest of them would say the same.
	_every_button_fits()


## One of `id` in `state`, a row at a time; how many things are wrong.
func _try(id: StringName, state: Dictionary) -> int:
	var before := failures.size()
	var events := _director.services.events
	_lay(state)
	events.deal = ResidentDeal.make(ResidentEvents.def(id), events.port.deals_now(), &"")
	var rows := events.event_rows()
	check(not rows.is_empty() and rows.all(func(row: Dictionary) -> bool: return row["on"]), "%s in %s: a row to take, none grey: %s" % [id, state, rows])
	for row in rows:
		var choice: StringName = row["id"]
		var text: String = row["text"]
		if not _texts.has(text):
			_said(text)
			_texts[text] = true
		if ELSEWHERE.has("%s/%s" % [id, choice]) or not row["on"]:
			continue
		_lay(state)
		events.deal = ResidentDeal.make(ResidentEvents.def(id), events.port.deals_now(), &"")
		_director.resident().deal = &""
		_take_row(choice, text, "%s in %s" % [id, state])
		events.deal.term_over(false)
	return failures.size() - before


func _take_row(choice: StringName, text: String, told: String) -> void:
	_opened = &""
	var was := _now()
	check(_director.services.events.choose_event(choice), "%s: «%s» taken" % [told, text])
	var now := _now()
	var promised := _promised(text, was)
	for field in was:
		var moved := now[field] - was[field]
		if promised["cards"] > 0.0 and OF_A_CARD.has(field):
			continue
		if absf(moved - promised[field]) > 0.011:
			check(false, "%s: «%s» moves %s by %.2f, says %.2f" % [told, text, field, moved, promised[field]])
	_read_choice(text, told)
	tree.paused = false
	_director.set_state(RunDirector.State.CLEARED)


## The run's own choice the row opened: as many cards as it says, each augmentation with a chamber to go to; the first
## one taken leaves a drum that fires.
func _read_choice(text: String, told: String) -> void:
	var rewards := _director.services.rewards
	var cards := roundi(_said_of("на выбор из ()(\\d+)", text))
	var modules := text.contains("аугментация") or text.contains("новая на выбор") or text.contains("взамен новый")
	var kind: StringName = &"" if cards == 0 else (Offer.AUGMENT_CHOICE if modules else Offer.UPGRADE_CHOICE)
	check_eq(_opened, kind, "%s: «%s»: the choice" % [told, text])
	if kind == &"" or _opened != kind:
		return
	check_eq(_upgrades.size(), cards, "%s: «%s»: its cards" % [told, text])
	if not modules:
		check(_upgrades.all(func(id: StringName) -> bool: return not text.contains("новое улучшение") or not _director.run.upgrades.has(id)), "%s: «%s»: new ones" % [told, text])
		return
	var held := _drum().drum.module_ids().size()
	for id in _upgrades:
		check(not rewards.augment_chambers(id).is_empty(), "%s: «%s»: a chamber for %s" % [told, text, id])
	check(rewards.take_augment(_upgrades[0], rewards.augment_chambers(_upgrades[0])[0]), "%s: «%s»: taken" % [told, text])
	var gone := text.contains("Обмен") or text.contains("уходит")
	if gone or held < _drum().drum.chamber_count():
		check_eq(_drum().drum.module_ids().size() - held, 0 if gone else 1, "%s: «%s»: the drum's modules" % [told, text])
	check(not WHEEL.firing(_drum().drum).is_empty(), "%s: «%s»: the drum fires" % [told, text])


## The buttons said on the way, on the screen of a deal's rows.
func _every_button_fits() -> void:
	var screen := EventChoiceScreen.new()
	add_node(screen)
	var offer := EVENT_OFFER.new("…", [] as Array[Dictionary])
	screen.show_offer(offer)
	for text: String in _texts:
		var one := EVENT_OFFER.new("…", [{"id": OPT, "text": text, "on": true}] as Array[Dictionary])
		screen.show_offer(one)
		var panel := screen.find_child("Panel", true, false) as Control
		check(panel.get_combined_minimum_size().x <= SCREEN, "%.0f of %.0f: «%s»" % [panel.get_combined_minimum_size().x, SCREEN, text])
	tree.paused = false


func test_no_empty_deal_on_tier_1() -> bool:
	await _walk(1)
	return true


func test_no_empty_deal_on_tier_2() -> bool:
	await _walk(2)
	return true


func test_no_empty_deal_on_tier_3() -> bool:
	await _walk(3)
	return true


func test_no_empty_deal_on_tier_4() -> bool:
	await _walk(4)
	return true
