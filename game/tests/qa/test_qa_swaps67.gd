## Acceptance, rules design.md §8яу.56-58, 62-64 and §8яь.5, in the real game (res://main.tscn) with the real keys:
##   - §8яу.57 a held module comes into the augments' choice «ур. 2», taken it goes up a level and takes no
##     chamber: no circle, the drum's chambers as they were, «АУГМЕНТАЦИЯ: «…» — ур. 2»;
##   - §8яу.62 «Перемена» a rest's action: E on the stairs - the list of the cards held, one given up (ур. 3),
##     three new in its place at one level under (ур. 2); `rest/swap_per_run` 1 - a second E opens nothing;
##   - §8яу.64 the moonshiner, the hero whole: «Обменять улучшение» in place of his drink; hurt - his drink;
##     his swap his own (the record says `moonshiner`);
##   - an old save (§8яу.63, §8яь.5): a player's meta.cfg sections as an old file has them, with
##     purchases, «Допуск» 2 steps and the page 2 test done (the old «Перемена»): the game starts on it, the test
##     gives +1 swap (2 a run), «Допуск» acts, the stage is 2 (no new keys, tier 3 - the Trio and the Brigade won), the file keeps all it held.
extends "res://tests/qa/qa_base.gd"

const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")

const LOOP := {
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 1000.0,
}
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
## The run's actives with nothing bought (MetaPerks' start pool): all of them in the drum, so the choice's
## active place can only be a level up (§8яу.57 «или в гарантированном, если новых своего рода нет»).
const START_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"slowtime", &"rail", &"harpoon"]


## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
## §8яь.3: the first tier's choices raise nothing - its rooms stand here for any tier's, so its limit is off
## (level/tier1_cap 3); the limit itself - test_first_tier_cards.
func pinned() -> Dictionary:
	return super().merged({&"meta/unlock_stage": 4.0, &"level/tier1_cap": 3.0})


func _meta(name: String) -> void:
	MetaStore.path = qa_meta_path(name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.forget()


func _done() -> void:
	tree.paused = false
	await finish()
	Upgrades.clear()
	if MetaStore.path != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path + ".bak"))
	MetaStore.path = ""
	MetaStore.forget()


func _hold(levels: Dictionary) -> void:
	for id: StringName in levels:
		director.run.upgrades[id] = int(levels[id])
	Upgrades.apply(director.run.upgrades)


func _swap_events() -> Array:
	var events: Array = (main.get(&"run_log") as RunLog).snapshot().get("events", [])
	return events.filter(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "swap")


# --- §8яу.57 a module's level ---------------------------------------------------------------

func test_a_held_module_comes_at_2_and_takes_no_chamber() -> bool:
	_meta("swaps67_module")
	await start_main(67311, LOOP)
	no_hit_stop()
	# Every chamber filled with the start pool's actives; the run's pool those held - no new active left, so the
	# choice's active place is a held one's level up (§8яу.57).
	var held: Array[StringName] = []
	for chamber in drum.drum.chamber_count():
		var id := drum.drum.module_at(chamber)
		if id == ModuleDb.NONE:
			for want in START_ACTIVES:
				if not drum.drum.module_ids().has(want) and drum.can_install(chamber, want):
					drum.install(chamber, want)
					id = want
					break
		if id != ModuleDb.NONE and not ModuleDb.is_passive(id):
			held.append(id)
	director.services.purchases.run_pool = held
	await physics_frames(3)
	var before := drum.drum.module_ids().duplicate()
	var to := arena.global_position - player.global_position
	to.y = 0.0
	var elite := spawn(&"creep", player.global_position + (to.normalized() if to.length() > 0.5 else Vector3.FORWARD) * 2.0, false, true)
	var until := clock.now + 1.5
	while not elite.is_active() and clock.now < until:
		await physics_frames(1)
	kill(elite)
	await physics_frames(3)
	var boxes: Array = director.get_augment_pickups()
	check_eq(boxes.size(), 1, "control: the elite's container")
	await clear_room(120.0)
	await physics_frames(5)
	if boxes.is_empty():
		await _done()
		return true
	place_player((boxes[0] as Node3D).global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	var cards: Array = (overlay.screen(&"cards") as CardChoiceScreen).cards()
	var raise := -1
	for index in cards.size():
		if before.has(StringName((cards[index] as Dictionary).get("id", &""))):
			raise = index
	check(raise >= 0, "§8яу.57 the drum holds every active of the pool: a held one's level up on offer: %s" % [cards.map(func(c: Dictionary) -> String: return String(c.get("id", "")))])
	if raise >= 0:
		var card: Dictionary = cards[raise]
		var id: StringName = card.get("id", &"")
		check_eq(int(card.get("level", -1)), 2, "§8яу.57 «%s» comes «ур. 2»" % card.get("title", id))
		var said := captions.size()
		await press_key(CARD_KEYS[raise])
		await physics_frames(5)
		check(not (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "§8яу.57 a level up takes no chamber: no circle")
		check_eq(drum.drum.module_ids(), before, "§8яу.56-57 the chambers as they were")
		check_eq(drum.drum.level_of(id), 2, "§8яу.56 its level 2, the module's")
		var want := "АУГМЕНТАЦИЯ: «%s» — ур. 2" % card.get("title", id)
		var shown := false
		for index in range(said, captions.size()):
			shown = shown or captions[index].contains(want)
		check(shown, "§8яу.57 the caption «%s»: %s" % [want, captions.slice(said)])
		check(not tree.paused, "control: the game goes on")
	await _done()
	return true


# --- §8яу.62 «Перемена» on a rest ----------------------------------------------------------------

## A floor spot of the room 3 m and more from the stairs' way up and from every card.
func _rest_spot() -> Vector3:
	var away: Array[Vector3] = []
	var exit: Node3D = director.basement_exit()
	if exit != null:
		away.append(exit.global_position)
	for card: Node3D in director.get_upgrade_pickups():
		away.append(card.global_position)
	var half: Vector2 = arena.layout.size * 0.5
	var best := Vector3.INF
	var x := -half.x + 1.5
	while x <= half.x - 1.5:
		var z := -half.y + 1.5
		while z <= half.y - 1.5:
			var at := arena.to_global(Vector3(x, 0.0, z))
			var ok := not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)
			for far in away:
				ok = ok and flat_distance(at, far) >= 3.0
			if ok and (best == Vector3.INF or at.length() < best.length()):
				best = at
			z += 0.5
		x += 0.5
	return best


func test_a_rest_s_swap_brings_new_cards_a_level_under() -> bool:
	_meta("swaps67_rest")
	await start_main(67312, LOOP.merged({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true))
	no_hit_stop()
	await physics_frames(5)
	check(director.on_stairs() and director.is_rest_room(), "control: the stairs, a rest room")
	var given := &"keen_eye"
	_hold({given: 3})
	var spot := _rest_spot()
	check(spot.is_finite(), "control: a spot off the way up and the card")
	place_player(spot)
	await physics_frames(3)
	check(overlay.rest_hint_text() != "", "§8яу.62 the hint «E — обменять улучшение» on a rest")
	await tap(&"interact")
	await physics_frames(3)
	check(overlay.screen(SWAP_OFFER.KIND).is_open(), "§8яу.62 E: the list of the cards held")
	await press_key(KEY_ENTER)
	await physics_frames(3)
	check(not director.run.upgrades.has(given), "§8яу.62 the card given up whole (its 3 levels)")
	var offered: Array = director.services.rewards.offered_upgrades()
	check(offered.size() == 3 and not offered.has(given), "§8яу.62 three in its place, not it: %s" % [offered])
	for id: StringName in offered:
		var card: Dictionary = Upgrades.card(director.run if director != null else null, id)
		if int(card.get("level", -1)) >= 0:
			check_eq(int(card.get("level", -1)), 2, "§8яу.62 «%s» comes a level under the one given up (3 -> 2)" % card.get("title", id))
	if not offered.is_empty():
		var first: StringName = (overlay.screen(&"cards") as CardChoiceScreen).cards()[0].get("id", &"")
		await press_key(KEY_1)
		await physics_frames(3)
		check_eq(int(director.run.upgrades.get(first, 0)), 2, "§8яу.62 taken: «%s» at 2" % Upgrades.title_of(first))
	var events := _swap_events()
	check(events.size() == 1 and str(events[0].get("where", "")) == "rest" and int(events[0].get("left", -1)) == 0, "§8яу.70 the record's swap: rest, none left: %s" % [events])
	if events.size() == 1:
		# §8яу.70 «Событие swap — id, where, level отданной»: the level given up (3), not the tier's (Q-40).
		check_eq(int(events[0].get("level", 0)), 3, "§8яу.70 the swap's `level`: the card given up's (3), not the tier's (%d)" % int(director.run.level))
	place_player(spot)
	await physics_frames(3)
	await tap(&"interact")
	await physics_frames(3)
	check(not overlay.screen(SWAP_OFFER.KIND).is_open() and overlay.rest_hint_text() == "", "§8яу.62 `rest/swap_per_run` 1: no second swap, no hint")
	await _done()
	return true


# --- §8яу.64 the moonshiner ---------------------------------------------------------------------

## Tier 1's event room with the moonshiner (the director's order: the next event, the room started).
func _moonshiner(run_seed: int) -> Node3D:
	await start_main(run_seed, LOOP.merged({&"tier/event_rooms": 1.0}, true))
	no_hit_stop()
	var room := 0
	for index in director.plan().size():
		if director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	director.run.room = room
	director.next_event = ResidentEvents.MOONSHINE
	director.start_room()
	await physics_frames(5)
	return director.resident()


## E by him, E through his lines: true once his deals are on the screen.
func _talk_to(who: Node3D) -> bool:
	place_player(who.global_position + (player.global_position - who.global_position).normalized() * 1.2)
	await physics_frames(3)
	for press in 15:
		if (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open():
			return true
		await tap(&"interact")
		await game_seconds(0.2)
	return (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open()


func test_the_moonshiner_swaps_for_one_whole() -> bool:
	_meta("swaps67_moon")
	var who := await _moonshiner(67313)
	check(who != null, "control: the moonshiner in the event room")
	if who == null:
		await _done()
		return true
	_hold({&"karepin": 2})
	var health := player.health
	health.apply_hit(HitInfo.make(health.max_hp * 0.5, HitInfo.KIND_AREA))
	check_eq(director.services.events.event_rows().map(func(row: Dictionary) -> StringName: return StringName(row["id"])), [&"opt_1"], "§8яу.64 hurt (50 %%): his drink as before")
	health.heal(health.max_hp)
	check(await _talk_to(who), "control: E by him - his deals")
	var texts := " | ".join(visible_texts((overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen)))
	check(texts.contains("Обменять улучшение"), "§8яу.64 whole: «Обменять улучшение» in place of «Выпить»: %s" % texts)
	check(not texts.contains("Выпить"), "§8яу.64 no drink offered when whole: %s" % texts)
	await press_key(KEY_ENTER)
	await physics_frames(5)
	check(overlay.screen(SWAP_OFFER.KIND).is_open(), "§8яу.64 his swap: the list of the cards held")
	await press_key(KEY_ENTER)
	await physics_frames(3)
	var offered: Array = director.services.rewards.offered_upgrades()
	check(offered.size() == 3 and not offered.has(&"karepin"), "§8яу.64 three in place of «Карепин»: %s" % [offered])
	for id: StringName in offered:
		if int(Upgrades.card(director.run if director != null else null, id).get("level", -1)) >= 0:
			check_eq(int(Upgrades.card(director.run if director != null else null, id).get("level", -1)), 1, "§8яу.64 «%s» a level under the one given up (2 -> 1)" % Upgrades.title_of(id))
	if not offered.is_empty():
		await press_key(KEY_1)
		await physics_frames(3)
	var events := _swap_events()
	check(events.size() == 1 and str(events[0].get("where", "")) == "moonshiner", "§8яу.70 the record: the moonshiner's swap: %s" % [events])
	if events.size() == 1:
		check_eq(int(events[0].get("left", -1)), 1, "§8яу.64 the run's rest swap untouched (1 left)")
	await _done()
	return true


# --- an old save ----------------------------------------------------------------------------------

## An old player's meta.cfg (its sections and keys as such a file has them), plus the purchases with «Допуск»
## 2 steps and the teacher's page 2 test done (it opened «Перемена» in the old saves).
func _author_save(path: String) -> void:
	var config := ConfigFile.new()
	config.set_value("story", "intro_seen", true)
	config.set_value("story", "passes", 5)
	config.set_value("story", "breakthroughs", 4)
	config.set_value("story", "returns", 13)
	config.set_value("story", "ending", "stay")
	config.set_value("save", "version", 3)
	config.set_value("hints", "drum_full", true)
	config.set_value("hints", "rung", true)
	config.set_value("archive", "cards", PackedStringArray(["creep", "shooter", "brute", "boss", "brigade"]))
	config.set_value("meta", "scrap", 3761)
	config.set_value("meta", "boss_met", true)
	config.set_value("meta", "boss_attempts", 10)
	config.set_value("meta", "tier_reached", 3)
	config.set_value("meta", "tasks_done", [String(TeacherTasks.TEST_BOSS70), String(TeacherTasks.DRILL_VENT)])
	config.set_value("meta", "paid", [["notebook", 1, 60], ["notebook", 2, 120], ["blat", 1, 90], ["blat", 2, 190], ["aim", 1, 55]])
	config.set_value("steps", "notebook", 2)
	config.set_value("steps", "blat", 2)
	config.set_value("steps", "aim", 1)
	config.set_value("house", "trio_head", "cleaner")
	config.set_value("house", "brigade_form", "ring")
	config.set_value("house", "runs", [{"boss": "brigade", "paths": {"1": {"flats": 1, "stairs": 1}}, "shots": {"arson": 17}}])
	config.set_value("last_run", "rooms", 17)
	config.set_value("last_run", "end", "death")
	config.set_value("last_run", "reach_best", "t2")
	config.save(path)


func test_the_author_s_old_save() -> bool:
	_meta("swaps67_author")
	_author_save(MetaStore.path)
	await start_main(67314, LOOP.merged({&"meta/unlock_stage": -1.0}, true))
	no_hit_stop()
	check(director.run != null and director.state == RunDirector.State.FIGHT, "the game starts on the old save: a run, room 1's fight")
	# §8яь.5: no counters, `tier_reached` 3 - the Trio and the Brigade won once.
	check_eq(int(director.run.unlock_stage), 2, "§8яь.5 an old save at tier 3, no wins_t*/runs keys: stage 2")
	check_eq([MetaStore.count("wins_t1"), MetaStore.count("wins_t2"), MetaStore.count("wins_t3")], [1, 1, 0], "§8яь.5 the wins from the tier reached")
	check(Upgrades.LEVELS.rungs_open(), "§8яь.5-6 stage 2: the styles' rungs")
	check_eq(MetaStore.count("runs"), 1, "§8яь.5 the run counted from this version on")
	check_eq(TeacherTasks.swap_bonus(), 1, "§8яу.63 the page 2 test done (the old «Перемена»): +1 swap")
	check_eq(int(director.services.purchases.swaps_left()), 2, "§8яу.62-63 two swaps a run on this save (1 + 1)")
	var said := ""
	for row: Dictionary in TeacherTasks.tasks():
		if StringName(row.get("id", &"")) == TeacherTasks.TEST_BOSS70:
			said = String(row.get("perk", ""))
	check_eq(said, "+1 обмен улучшения на отдыхе", "§8яу.63 the notebook says what the test gives")
	check_eq(MetaPerks.steps_acting(&"blat"), 2, "§8яу.28 «Допуск» 2 steps acting")
	# «Допуск»: 5 % a step that a card comes a level higher - 2 steps 10 % (the director's own draw of the levels).
	# Stage 2 caps every card at 2 (§8яь.5): «Допуск» lifts a new one to 2, never past it.
	check_eq(Upgrades.LEVELS.offer_level(&"serum", 0, 1), 2, "§8яь.3, 5 stage 2: a plain new card to 2 by «Допуск»")
	check_eq(Upgrades.LEVELS.offer_level(&"serum", 1, 1), 2, "§8яь.5 stage 2: a held one lifted by «Допуск» not past 2")
	var ids: Array[StringName] = [&"tsiatim", &"nobrakes"]
	var higher := 0
	var rolls := 0
	var rewards := director.services.rewards
	# Each roll its own draw: the room's draws counted from 0, one more after each roll.
	rewards.new_room()
	for _n in 500:
		rewards.roll_levels(ids)
		rewards.next_upgrade_draw()
		for id in ids:
			rolls += 1
			if Upgrades.offered_level(director.run, id) > 1:
				higher += 1
	Upgrades.offer_levels(director.run, {})
	var share := float(higher) / float(rolls)
	check(absf(share - 0.10) <= 3.0 * sqrt(0.09 / float(rolls)), "§8яь.3 «Допуск» 2 steps: a new card at 2 in %.3f of %d (10 %%)" % [share, rolls])
	await _done_keeping_file()
	var after := ConfigFile.new()
	check_eq(after.load(MetaStore.path), OK, "the file reads after the run")
	check_eq([int(after.get_value("steps", "blat", 0)), int(after.get_value("meta", "tier_reached", 0)), int(after.get_value("meta", "scrap", 0)) >= 3761, int(after.get_value("save", "version", 0))], [2, 3, true, 3], "the save keeps its purchases, tier, scrap, version")
	check((after.get_value("meta", "tasks_done", []) as Array).has(String(TeacherTasks.TEST_BOSS70)), "the save keeps the test done")
	check_eq([int(after.get_value("meta", "wins_t1", 0)), int(after.get_value("meta", "wins_t2", 0)), int(after.get_value("meta", "runs", 0))], [1, 1, 1], "R-106 the wins written once, the run counted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path + ".bak"))
	MetaStore.path = ""
	MetaStore.forget()
	return true


func _done_keeping_file() -> void:
	tree.paused = false
	await finish()
	Upgrades.clear()
