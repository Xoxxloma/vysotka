## Acceptance of the residents of tiers 3 and 4 (rules §8ш.8, §8ш.10) by the player's own keys: E, the talk, the deals'
## screen, «Уйти», back again, the deal. A deal gives and takes what its button says and nothing else, its term ends on
## the stairs after the tier's boss, a run left for the menu leaves none of it to the next. The numbers are §8ш.10's.
extends "res://tests/qa/qa_base.gd"

const ALARM := preload("res://run/alarm.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const RUN_SEED := 1184
const OPT := &"opt_1"
const DASHES := &"player/dash_charges"
const DAMAGE := &"module/damage_scale"
## §8ш.10, the table: what is other the moment the deal is done, by the fields of _state(). A resident not among a
## field's own is not to move it.
const MOVES_BY: Dictionary[StringName, Dictionary] = {
	&"deputy": {"cards": 1, "floor": 20.0, "psychosis": 20.0},
	# A passive at level 1 goes, another grows from 1 to 2; the run's own chamber is not hers to take (§8яяг.2).
	&"chip_keeper": {"modules": -1, "levels": 0},
	&"window_seven": {"cards": 1},
	&"overtime_sleeper": {"alarm": 1},
	&"delivery_man": {},
	&"lightman": {"scrap": -40, "alarm": -1},
	&"prompter": {"psychosis": 15.0},
	&"tuner": {"firing": -1, "damage": 0.25},
	&"fifth_left": {"dashes": 1, "hp_max": -10.0},
	&"guest": {},
}
## The sleeper's half of the most of the health.
const SLEPT := 0.5

var _offer: CARD_OFFER
var _damage_before: float = 1.0
var _unfilled := RegEx.create_from_string("\\{\\w+|%[ds]|EVENT_")


## The run on the stairs before the resident's tier, with something for every deal to take: cards that may grow, a drum
## of four modules, scrap.
func _begin(tier: int, run_seed: int = RUN_SEED) -> void:
	MetaPerks.open_tier(tier)
	await start_main(run_seed + tier, {&"run/start_tier": float(tier), &"story/intro": 0.0})
	no_hit_stop()
	director.offer_due.connect(func(offer: Offer) -> void:
		if offer is CARD_OFFER:
			_offer = offer as CARD_OFFER)
	_furnish()


func _furnish() -> void:
	var run := director.run
	run.unlock_stage = 2
	run.scrap = 100
	var growing := Upgrades.pool().filter(func(id: StringName) -> bool:
		var line: String = Upgrades.card(run, id)["line"]
		return Upgrades.LEVELS.has_levels(id) and Upgrades.LEVELS.cap(id) > 1 and line.findn("здоров") < 0)
	run.upgrades[growing[0]] = 1
	Upgrades.apply(run.upgrades)
	var held := drum.drum.module_ids()
	for id: StringName in ModuleDb.augment_actives().filter(func(each: StringName) -> bool: return not held.has(each)).slice(0, 2) + ModuleDb.passive_ids().slice(0, 1):
		for chamber: int in drum.drum.chamber_count():
			if drum.can_install(chamber, id):
				# One of them overclocked: psychosis has what to grow by (the Guest's first row).
				drum.install(chamber, id)
				if not drum.drum.has_overclocked():
					drum.drum.overclock(id)
				break
	Events.drum_changed.emit()
	check_eq(drum.drum.module_ids().size(), 4, "control: four modules")


## Into the tier's event room, `id` in it, the hero by him.
func _to_him(id: StringName) -> void:
	var room := 0
	for index: int in director.plan().size():
		if director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	check(room > 3, "§8ш.10 tier %d: its event room %d is past the third" % [director.run.level, room])
	director.next_event = id
	director.start_room(room)
	await room_built()
	check_eq(director.services.events.event_id, id, "control: his room")
	place_player(director.resident().global_position + Vector3(0.6, 0.0, 1.4))
	await physics_frames(5)


## The drum as a run has it (§8яяг.2): its chamber and three of the chamber's own passives, none other that fires.
func _a_runs_drum() -> void:
	var own := drum.drum.own_chamber()
	drum.drum.setup_augments(own, ModuleDb.own_passives(own).slice(0, 3))
	drum.drum.open_levels(3)
	Events.drum_changed.emit()
	check_eq(WHEEL.firing(drum.drum), [Drum.OWN] as Array[int], "control: the run's chamber alone fires")


func _screen() -> CanvasItem:
	return tree.get_first_node_in_group(&"event_choice") as CanvasItem


## E at him, E through what is said; the different lines seen. Ends at his deals, or with nobody speaking.
func _talk() -> int:
	var lines := {}
	await tap(&"interact")
	for press: int in 80:
		await frames(2)
		if _screen().visible:
			break
		var panel := tree.get_first_node_in_group(&"talk_panel") as TalkPanel
		if not panel.is_shown():
			break
		lines[panel.line_text()] = true
		await tap(&"interact")
	await frames(2)
	return lines.size()


## What a deal may move, as the player has it now.
func _state() -> Dictionary:
	var run := director.run
	var levels := 0
	for id: StringName in drum.drum.module_ids():
		levels += drum.drum.level_of(id)
	var cards := 0
	for id: StringName in run.upgrades:
		cards += run.card_level(id)
	return {
		"hp": player.health.hp, "hp_max": player.health.max_hp, "psychosis": drum.psychosis_total(), "floor": drum.psychosis_floor(),
		"scrap": run.scrap, "alarm": ALARM.rungs(run), "cards": cards, "modules": drum.drum.module_ids().size(), "levels": levels,
		"firing": WHEEL.firing(drum.drum).size(), "damage": Tuning.f(DAMAGE, 1.0) / _damage_before, "dashes": player.get_max_dash_charges(),
		"fights": director.plan().rooms.filter(func(room: Dictionary) -> bool: return Tiers.FIGHTING.has(room["type"])).size(),
	}


## `now` is `before` moved by `by` and by nothing else.
func _moved(before: Dictionary, now: Dictionary, by: Dictionary, told: String) -> void:
	for field: String in before:
		var was: float = before[field]
		var shift: float = by.get(field, 0.0)
		var got: float = now[field]
		check_near(got - was, shift, "%s: %s from %.2f" % [told, field, was], 0.05)


## A choice of cards up: the first of them by its key; the second choice after it too.
func _pick_cards() -> void:
	for step: int in 2:
		await frames(3)
		var screen := overlay.find_child("CardChoiceScreen", true, false) as CanvasItem
		if not screen.visible:
			return
		var talk := tree.get_first_node_in_group(&"talk_panel") as CanvasItem
		check(not talk.is_visible_in_tree() or is_zero_approx(talk.modulate.a), "§8ш the talk's window is off the cards")
		for word in visible_texts(screen):
			check(_unfilled.search(word) == null, "no unfilled place: «%s»" % word)
		await press_key(KEY_1)


## One resident by the keys: met, left by Esc with nothing moved, met again with his deals still open, the deal done,
## met once more with none.
func _meets(id: StringName) -> void:
	await _to_him(id)
	player.health.hp = 40.0
	_damage_before = Tuning.f(DAMAGE, 1.0)
	var before := _state()
	var whole := await _talk()
	check(whole > 3, "%s: the first meeting is a talk, %d lines" % [id, whole])
	check(_screen().visible, "%s: his deals after it" % id)
	for word in visible_texts(_screen()):
		check(_unfilled.search(word) == null, "%s: no unfilled place: «%s»" % [id, word])
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(not _screen().visible and not tree.paused, "%s: «Уйти» by Esc" % id)
	_moved(before, _state(), {}, "%s left" % id)
	await physics_frames(20)
	var short := await _talk()
	check(short < whole and _screen().visible, "§8ш.8 %s again: a greeting (%d lines), his deals still" % [id, short])
	before = _state()
	await press_key(KEY_E)
	await _pick_cards()
	await physics_frames(3)
	check(not _screen().visible and not tree.paused, "%s: done, the game goes on" % id)
	var by := MOVES_BY[id].duplicate()
	if id == &"overtime_sleeper":
		by["hp"] = player.health.max_hp * SLEPT
	_moved(before, _state(), by, "%s taken" % id)
	for press: int in 6:
		await tap(&"interact")
		await physics_frames(8)
	before = _state()
	await physics_frames(20)
	var last := await _talk()
	check(last > 0 and not _screen().visible, "§8ш.8 %s after the deal: a word (%d lines), no deals" % [id, last])
	_moved(before, _state(), {}, "%s asked twice" % id)


func test_each_of_tier_3_by_the_keys() -> bool:
	for id: StringName in MOVES_BY:
		if ResidentEvents.def(id).tier == 3:
			await _begin(3)
			if id == &"chip_keeper":
				_a_runs_drum()
			await _meets(id)
			await finish()
	return true


func test_each_of_tier_4_by_the_keys() -> bool:
	for id: StringName in MOVES_BY:
		if ResidentEvents.def(id).tier == 4:
			await _begin(4)
			await _meets(id)
			await finish()
	return true


## A deal taken with no talk, its first card of each choice.
func _take(id: StringName) -> void:
	await _to_him(id)
	check(director.services.events.choose_event(OPT), "control: %s takes" % id)
	await _pick_cards()
	await physics_frames(3)


## §8ш.10: the health of the tier's boss goes with the rung, as its crowd's.
func test_the_boss_goes_with_the_rung() -> bool:
	for pair: Array in [[3, &"overtime_sleeper", 1], [4, &"lightman", -1]]:
		var tier: int = pair[0]
		var rungs: int = pair[2]
		var hp: Array[float] = []
		for with: bool in [false, true]:
			await _begin(tier)
			if with:
				await _take(StringName(str(pair[1])))
			director.run.room = director.plan().size()
			director.enter_room(true)
			await room_built()
			await past_the_entrance()
			check_eq(director.room_type(), Tiers.BOSS, "control: the boss's room")
			var most := 0.0
			for enemy: Node in tree.get_nodes_in_group(&"enemies"):
				if enemy is Actor:
					most = maxf(most, (enemy as Actor).health.max_hp)
			hp.append(most)
			await finish()
		check(hp[0] > 0.0, "control: tier %d's boss stands" % tier)
		var step := 0.1 / (1.0 + 0.1 * (tier - 1))
		check_near(hp[1] / hp[0], 1.0 + step * rungs, "§8ш.10 tier %d's boss by a rung: %.0f, then %.0f" % [tier, hp[0], hp[1]], 0.005)
	return true


## §8ш.10: the terms of tier 4's deals end past its boss, the Guest's debt comes there and goes to the roof with the hero.
func test_the_terms_of_tier_4_end_before_the_roof() -> bool:
	await _begin(4)
	var dashes := player.get_max_dash_charges()
	var most := player.health.max_hp
	_damage_before = Tuning.f(DAMAGE, 1.0)
	for id: StringName in [&"fifth_left", &"tuner", &"lightman", &"guest"]:
		await _take(id)
	drum.set_psychosis_total(50.0)
	drum.add_psychosis(30.0)
	check_near(drum.psychosis_total(), 50.0, "§8ш.10 the Guest: psychosis does not grow")
	var silent := drum.drum.muted
	check(silent != ModuleDb.NONE, "control: a chamber silent")
	director.services.rooms.enter_tier(5)
	await physics_frames(5)
	check(director.on_roof() and director.on_stairs(), "control: the stairs to the roof")
	check_near(drum.psychosis_total(), minf(drum.psychosis_floor() + 40.0, 99.0), "§8ш.10 +40 at once past the rest")
	check_eq(player.get_max_dash_charges(), dashes, "§8ш.10 the dash gone with the tier")
	check_near(Tuning.f(DAMAGE, 1.0), _damage_before, "§8ш.10 the damage as it was")
	check_eq(drum.drum.muted, ModuleDb.NONE, "§8ш.9 the felt gone")
	check_eq(director.run.alarm_shift, 0, "§8ш.10 the rung back")
	check_near(player.health.max_hp, most - 10.0, "§8ш.10 the health down till the run's end")
	drum.set_psychosis_total(50.0)
	drum.add_psychosis(5.0)
	check(drum.psychosis_total() > 50.0, "it grows again")
	await finish()
	return true


## The run left for the menu by the pause with four deals on, and a new one begun: nothing of them in it.
func test_a_run_left_for_the_menu_takes_the_deals_with_it() -> bool:
	await _begin(4)
	var dashes := player.get_max_dash_charges()
	var most := player.health.max_hp
	_damage_before = Tuning.f(DAMAGE, 1.0)
	for id: StringName in [&"fifth_left", &"tuner", &"lightman", &"guest", &"prompter"]:
		await _take(id)
	# A pause and back: the deals as they were.
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(tree.paused, "control: the pause")
	await press_key(KEY_ESCAPE)
	await frames(5)
	check(not tree.paused and player.get_max_dash_charges() == dashes + 1 and drum.drum.muted != ModuleDb.NONE, "past a pause the deals are on")
	check(director.quit_run(), "control: the run left")
	await reload(RUN_SEED + 9, {&"run/start_tier": 4.0, &"story/intro": 0.0})
	check_eq(player.get_max_dash_charges(), dashes, "the next run: no dash of hers")
	check_near(Tuning.f(DAMAGE, 1.0), _damage_before, "no damage of his")
	check_near(player.health.max_hp, most, "the health whole")
	check(drum.drum.muted == ModuleDb.NONE and director.run.alarm_shift == 0, "no felt, no rung")
	var was := drum.psychosis_total()
	drum.add_psychosis(5.0)
	check(drum.psychosis_total() > was, "psychosis grows")
	await finish()
	return true


## The Prompter at the edge: his +15 past 100 is the breakdown, and the choice of his prizes is there all the same.
func test_the_prompter_at_the_edge_of_the_breakdown() -> bool:
	await _begin(4)
	await _to_him(&"prompter")
	drum.set_psychosis_total(92.0)
	check(director.services.events.choose_event(OPT), "taken at 92")
	await frames(3)
	check(_offer != null and not _offer.answered(), "the prizes offered")
	await _pick_cards()
	await game_seconds(8.0)
	check(not tree.paused and not player.health.is_dead(), "the hero lives, the game goes on")
	check_near(drum.psychosis_total(), drum.psychosis_floor(), "past the breakdown: %.0f" % drum.psychosis_total(), 0.5)
	await finish()
	return true


## §8ш.10 «боёв впереди нет»: the Prompter's row on the screen says his prize comes past the boss, E takes it.
func test_the_prompter_with_no_fight_ahead() -> bool:
	await _begin(4)
	await _to_him(&"prompter")
	for room: Dictionary in director.plan().rooms.slice(director.run.room):
		if Tiers.FIGHTING.has(room["type"]):
			room["type"] = Tiers.REST
	var before := _state()
	await _talk()
	check(_screen().visible, "control: his deals")
	var said := " ".join(visible_texts(_screen()))
	check(said.contains("после победы над боссом"), "§8ш.10 when: %s" % said)
	await press_key(KEY_E)
	await _pick_cards()
	await physics_frames(3)
	_moved(before, _state(), MOVES_BY[&"prompter"], "the prize promised")
	await finish()
	return true


## §8ш.10 with §8яу.8 (R-115): the Deputy's button names the cobalt there is room for under the floor's ceiling of 60, and
## takes that much; with no room left the deal is open still.
func test_the_deputy_at_the_ceiling_of_the_floor() -> bool:
	var named := RegEx.create_from_string("кобальт \\+(\\d+)")
	for pair: Array in [[30.0, 20.0], [50.0, 10.0], [60.0, 0.0]]:
		var floor_at: float = pair[0]
		var room: float = pair[1]
		await _begin(3)
		await _to_him(&"deputy")
		drum.raise_floor_to(floor_at)
		drum.set_psychosis_total(floor_at)
		check_near(drum.psychosis_floor(), floor_at, "control: the floor")
		await _talk()
		check(_screen().visible, "control: his deals at %.0f" % floor_at)
		var found := named.search(" ".join(visible_texts(_screen())))
		check_near(found.get_string(1).to_float() if found != null else 0.0, room, "the button's cobalt at %.0f" % floor_at)
		var before := _state()
		await press_key(KEY_E)
		await _pick_cards()
		await physics_frames(3)
		_moved(before, _state(), {"cards": 1, "floor": room, "psychosis": room}, "taken at %.0f" % floor_at)
		await finish()
	return true
