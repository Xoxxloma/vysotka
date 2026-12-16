## Acceptance, task 67 «Уровни карт» (rules design.md §8яь; the catalog's table of levels), in the real game
## (res://main.tscn) with the real keys - E by a card, 1-3 for one of its three, LMB for a punch:
##   - §8яь.5 stage 0 (a new save, the run's first): every card to level 1, a style's verb to 2 - the real
##     choices of three rooms bring no card past it, a held plain card at 1 never comes, a held verb comes at 2;
##   - §8яь.6 stage 2 (the 10th run): the leading style's rung comes on the stairs after the Trio, not before;
##     stage 1 (the Trio won once) - none;
##   - §8яь.1, catalog: a card a level up in the choice says «было → станет» and its number rises - «Карепин»
##     +23 % -> +45 % (the game's power 1.5), measured on real punches;
##   - §8яь.3: a risky room's choice (a decree's room) brings each card a level higher - a held one +2, a new
##     one at 2; a plain room's: a held one +1, a new one at 1;
##   - §8яь.4: the crit's chance from three sources together («Глазомер» ур. 3 +40 %, «Прицел» 3 steps +20 %,
##     «Термоконтур» +5 %) never over 60 % - counted on real punches.
## Stage pinned 4 by TestCase.pin (all open); a test of the curve sets `meta/unlock_stage` -1 (the save's).
extends "res://tests/qa/qa_base.gd"

const STAGE := &"meta/unlock_stage"
const RUN := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0, &"reward/upgrade_every": 1.0,
}
## §8яь.5: the styles' verbs (the rules' names).
const VERB_TITLES: Array[String] = ["Торсион", "Молот", "Глазомер", "Выпад", "Конденсатор", "Циатим-46", "Перепрошивка", "Без тормозов"]
## Catalog, «Карепин» in the game (power 1.5): ур. 1 +23 %, ур. 2 +45 % (0.15 and 0.30 at power 1, ×1.5) of
## the blow - added to the fists' share (§8яь.4: «Карепин» first under `upgrade/fists_max`).
const KAREPIN_L1 := 0.225
const KAREPIN_L2 := 0.45
## §2.1: the series' first blow 10.
const FIRST_BLOW := 10.0
## §8яь.4: crit/chance_max.
const CRIT_MAX := 0.6
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]


func _meta(name: String, counts: Dictionary = {}) -> void:
	MetaStore.path = qa_meta_path(name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.forget()
	for key: String in counts:
		for i in int(counts[key]):
			MetaStore.add_count(key)


func _done() -> void:
	tree.paused = false
	await finish()
	Upgrades.clear()
	if MetaStore.path != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	MetaStore.forget()


func _said(part: String, from: int = 0) -> bool:
	for index in range(from, captions.size()):
		if captions[index].contains(part):
			return true
	return false


func _id_titled(title: String) -> StringName:
	for id in Upgrades.pool():
		if Upgrades.title_of(id) == title:
			return id
	return &""


func _hold(levels: Dictionary) -> void:
	for id: StringName in levels:
		director.run.upgrades[id] = int(levels[id])
	Upgrades.apply(director.run.upgrades)


## E by the room's card: its choice open - the ids offered ([] when none lies or it did not open).
func _open_card() -> Array:
	var cards: Array = director.call(&"get_upgrade_pickups")
	if cards.is_empty():
		return []
	var card := cards[0] as Node3D
	place_player(card.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	if director.state != RunDirector.State.CHOOSE:
		return []
	return director.call(&"offered_upgrades")


## The key of card `id` on the choice's screen (its place there); the card taken.
func _take(id: StringName) -> bool:
	var shown: Array = overlay.cards.cards()
	for index in shown.size():
		if StringName((shown[index] as Dictionary).get("id", &"")) == id and index < CARD_KEYS.size():
			await press_key(CARD_KEYS[index])
			await physics_frames(3)
			return not tree.paused and int(director.run.upgrades.get(id, 0)) > 0
	return false


## Through an open door to the next room (a fight's first).
func _next_room() -> bool:
	await physics_frames(8)
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_FLATS, Door.KIND_STAIRS]:
		if door_of(kind) != null:
			return await walk_through(kind)
	for door in arena.get_doors():
		if door.is_open():
			return await walk_through(door.kind)
	return false


# --- §8яь.5 stage 0 ------------------------------------------------------------------

func test_stage_0_every_card_to_1_a_verb_to_2() -> bool:
	_meta("levels67_s0")
	await start_main(67301, RUN.merged({STAGE: -1.0, Styles.KEY: 1.0, Styles.STEP_KEY: 2.0}, true))
	no_hit_stop()
	check_eq(int(director.run.unlock_stage), 0, "§8яь.5 a new save, the first run: stage 0, fixed at its door")
	check_eq(MetaStore.count("runs"), 1, "§8яь.5 the run counted at its door")
	var verb := _id_titled("Глазомер")
	check(verb != &"", "control: «Глазомер» in the choice's pool (step 2)")
	# Every card of the pool held at 1: at stage 0 a plain one is at its cap and never comes, a verb comes at 2.
	var all := {}
	for id in Upgrades.pool():
		if Upgrades.LEVELS.has_levels(id):
			all[id] = 1
	_hold(all)
	var verbs := 0
	var choices := 0
	var verb_seen := -1
	for room in 6:
		if choices >= 3:
			break
		await clear_room()
		var offered := await _open_card()
		if offered.is_empty():
			if not await _next_room():
				break
			continue
		choices += 1
		var texts := " | ".join(visible_texts(overlay.cards))
		for id: StringName in offered:
			var card: Dictionary = Upgrades.card(id)
			var level := int(card.get("level", -1))
			if level < 0:
				continue
			var is_verb := VERB_TITLES.has(Upgrades.title_of(id))
			var cap := 2 if is_verb else 1
			check(id != Upgrades.KAREPIN, "§8яь.5 stage 0: «Карепин» held at 1 (its cap) never comes: %s" % [offered])
			check_eq(int(card.get("level_cap", -1)), cap, "§8яь.5 stage 0: «%s»'s ceiling %d (%s)" % [card.get("title"), cap, "a verb" if is_verb else "not a verb"])
			check(level <= cap, "§8яь.5 stage 0: «%s» comes at %d, its cap %d: %s" % [card.get("title"), level, cap, texts])
			check(is_verb, "§8яь.5 stage 0, every card held at 1: only a verb comes (a level up): «%s»" % card.get("title"))
			if is_verb:
				verbs += 1
				check_eq(level, 2, "§8яь.5 stage 0: the verb «%s» held at 1 comes at 2" % card.get("title"))
			if id == verb:
				verb_seen = level
		var first: StringName = offered[0]
		check(await _take(first), "control: «%s» taken by its key" % Upgrades.title_of(first))
		if not await _next_room():
			break
	check(choices >= 2 and verbs >= 3, "control: two real choices or more at stage 0 (%d), verbs offered %d" % [choices, verbs])
	if verb_seen >= 0:
		check_eq(verb_seen, 2, "§8яь.5 stage 0: the verb «Глазомер» held at 1 comes at 2")
	print("NOTE 67 stage 0: %d choices, «Глазомер» %s" % [choices, "came at %d" % verb_seen if verb_seen >= 0 else "not drawn"])
	await _done()
	return true


# --- §8яь.6 the rung on the stairs ---------------------------------------------------------

func _her() -> Node3D:
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy.get(&"persona") != null:
			return enemy
	return null


## The Trio falls for real (her health to nought, her creeps killed); true at Events.boss_fell.
func _her_fall() -> bool:
	var fell_now: Array[bool] = [false]
	var on_fell := func(_boss: Node3D) -> void: fell_now[0] = true
	Events.boss_fell.connect(on_fell)
	var steps := 0
	while not fell_now[0] and steps < 60 * 25:
		var boss := _her()
		if boss != null and steps % 30 == 0:
			var health: Variant = boss.get(&"health")
			if not (health is Health) and boss.has_node(^"Health"):
				health = boss.get_node(^"Health")
			if health is Health and (health as Health).hp > 0.0:
				(health as Health).invulnerable = false
				(health as Health).apply_hit(HitInfo.make((health as Health).hp + 10000.0, HitInfo.KIND_MELEE, player))
		for enemy in waves.get_enemies():
			if enemy != boss and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
		steps += 1
	Events.boss_fell.disconnect(on_fell)
	await physics_frames(10)
	return fell_now[0]


## A run at the Trio holding three cards of «Тяжеловес»; she falls, her door - the stairs. The rungs said.
func _trio_to_the_stairs(run_seed: int, meta: Dictionary) -> Array:
	_meta("levels67_rung", meta)
	await start_main(run_seed, RUN.merged({STAGE: -1.0, Styles.KEY: 1.0, Styles.STEP_KEY: 2.0, &"run/tiers": 2.0,
		&"run/start_tier": 1.0, &"run/start_at_boss": 1.0, &"player/max_hp": 1000.0}, true))
	no_hit_stop()
	var rungs: Array = []
	director.style_rung.connect(func(style: StringName, rung: StringName) -> void: rungs.append([style, rung]))
	for title: String in ["Карепин", "Торсион", "Молот"]:
		var id := _id_titled(title)
		director.run.upgrades[id] = 1
		Styles.take(director.run, id)
	Upgrades.apply(director.run.upgrades)
	await physics_frames(3)
	check(rungs.is_empty(), "§8яь.6 the third card of the style brings no rung")
	check(await _her_fall(), "control: the Trio fell")
	check(rungs.is_empty(), "§8яь.6 no rung in her room")
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check(not open.is_empty() and await walk_through((open[0] as Door).kind), "control: out by her door")
	await physics_frames(5)
	check(bool(director.call(&"on_stairs")), "control: the stairs after her: %s" % room_label())
	return rungs


func test_stage_2_the_rung_on_the_stairs_after_the_trio() -> bool:
	var rungs := await _trio_to_the_stairs(67302, {"runs": 9})
	check_eq(int(director.run.unlock_stage), 2, "§8яь.5 the 10th run (`meta/unlock_runs_2` 10): stage 2")
	check_eq(rungs.size(), 1, "§8яь.6 stage 2: one rung on the stairs after the first boss: %s" % [rungs])
	if rungs.size() == 1:
		var rung: StringName = rungs[0][1]
		check_eq(StringName(rungs[0][0]), Styles.HEAVY, "§8яь.6 the leading style's - «Тяжеловес» (three cards)")
		check_eq(int(director.run.upgrades.get(rung, 0)), 1, "§8яь.6 the rung held, no levels (1)")
		check(_said(StyleCards.title(rung)), "§8яь.6 its caption on the stairs («%s»): %s" % [StyleCards.title(rung), captions])
		check_eq(int(Upgrades.card(rung).get("level", 0)), -1, "§8яь.6 a rung has no level on its card")
	await _done()
	return true


func test_stage_1_no_rung_on_the_stairs() -> bool:
	var rungs := await _trio_to_the_stairs(67303, {"wins_t1": 1})
	check_eq(int(director.run.unlock_stage), 1, "§8яь.5 the Trio won once, 1 run: stage 1")
	check(rungs.is_empty(), "§8яь.5-6 stage 1: no rung on the stairs: %s" % [rungs])
	await _done()
	return true


# --- §8яь.1 a level up raises the number ------------------------------------------------------

## The first blow of a fresh series on `target` standing 1.2 m ahead: its damage (-1 none).
func _punch(target: Enemy, spot: Vector3) -> float:
	await game_seconds(1.0)
	place_player(spot)
	target.global_position = spot + Vector3.RIGHT * 1.2
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.25)
	var hits := hits_on(target, from)
	return float(hits[0].get("amount", -1.0)) if not hits.is_empty() else -1.0


func test_a_level_up_in_the_choice_raises_the_number() -> bool:
	await start_main(67304, RUN.merged({&"upgrade/power": 1.5, &"upgrade/nobrakes_per": 0.0, &"creep/hp": 100000.0}, true))
	no_hit_stop()
	# Every old card held at its ceiling but «Карепин»: it alone can come.
	var all := {}
	for id in Upgrades.ALL:
		if id != Upgrades.KAREPIN:
			all[id] = 3
	_hold(all)
	var spot := player.global_position
	var target := spawn(&"creep", spot + Vector3.RIGHT * 1.2)
	await physics_frames(10)
	var bare := await _punch(target, spot)
	_hold({Upgrades.KAREPIN: 1})
	var one := await _punch(target, spot)
	check(bare > 0.0 and one > 0.0, "control: the punches landed (%.2f, %.2f)" % [bare, one])
	if bare > 0.0:
		check_near(one - bare, FIRST_BLOW * KAREPIN_L1, "catalog «Карепин» ур. 1 in the game: +23 %% of the first blow 10 (%.2f -> %.2f)" % [bare, one], 0.05)
	await clear_room()
	var offered := await _open_card()
	check(offered.has(Upgrades.KAREPIN), "control: «Карепин» in the choice: %s" % [offered])
	if offered.has(Upgrades.KAREPIN):
		var card: Dictionary = Upgrades.card(Upgrades.KAREPIN)
		check_eq([int(card.get("level_from", -1)), int(card.get("level", -1))], [1, 2], "§8яь.1 a held card comes «ур. N+1»: 1 -> 2")
		var texts := " | ".join(visible_texts(overlay.cards))
		check(texts.contains("+23 → +45%"), "§8яь.8 the card says «было → станет»: «+23 → +45%%»: %s" % texts)
		check(await _take(Upgrades.KAREPIN), "control: taken by its key")
		check_eq(int(director.run.upgrades.get(Upgrades.KAREPIN, 0)), 2, "§8яь.1 taken: its level 2, no second card")
		var fresh := spawn(&"creep", spot + Vector3.RIGHT * 1.2)
		await physics_frames(10)
		var two := await _punch(fresh, spot)
		if bare > 0.0 and two > 0.0:
			check_near(two - bare, FIRST_BLOW * KAREPIN_L2, "catalog «Карепин» ур. 2 in the game: +45 %% of the first blow on a real punch (%.2f -> %.2f)" % [bare, two], 0.05)
		else:
			check(false, "control: the punch after the rise landed (%.2f)" % two)
	await _done()
	return true


# --- §8яь.3 a risky room +1 ------------------------------------------------------------------

## E at the stairs' way up: true once in tier's room 1.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until and not tree.paused:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## One room's choice checked: each card at its held level + 1 + `step`, never past 3. Returns the levels seen.
func _check_choice(offered: Array, step: int, where: String) -> Array:
	var seen: Array = []
	for id: StringName in offered:
		var card: Dictionary = Upgrades.card(id)
		var level := int(card.get("level", -1))
		if level < 0:
			continue
		var held := int(director.run.upgrades.get(id, 0))
		var want := mini(held + 1 + step, 3)
		check_eq(level, want, "§8яь.3 %s: «%s» held %d comes at %d" % [where, card.get("title"), held, want])
		seen.append([String(id), held, level])
	return seen


func test_a_risky_room_brings_a_level_more() -> bool:
	MetaStore.reach_tier(2)
	await start_main(67305, RUN.merged({&"run/tiers": 2.0, &"run/start_tier": 2.0, &"t2/enemy_dmg": 0.0,
		&"decree/force": float(Decree.ORDER.find(&"jog") + 1)}, true))
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	if int(director.run.room) == 0:
		check(await _up_the_stairs(), "control: up the stairs to tier 2's room 1")
	_hold({Upgrades.KAREPIN: 1})
	var plain_seen := 0
	var risky_seen := 0
	for room in 6:
		var risky: bool = StringName(director.call(&"decree_id")) != &""
		await clear_room()
		var offered := await _open_card()
		if not offered.is_empty():
			var seen := _check_choice(offered, 1 if risky else 0, "room %d %s" % [int(director.run.room), "with a decree (a risk)" if risky else "plain"])
			print("NOTE 67 room %d risky=%s: %s" % [int(director.run.room), risky, seen])
			if risky:
				risky_seen += 1
			else:
				plain_seen += 1
			await _take(offered[0])
		if risky_seen >= 2:
			break
		if not await _next_room():
			break
	# `decree/force` gives every fighting room its decree: the plain room's +1 (a held card N+1, a new one
	# at 1) is test_a_level_up_in_the_choice_raises_the_number's room 1.
	check(risky_seen >= 2, "control: two decree rooms' choices seen (%d; plain %d)" % [risky_seen, plain_seen])
	await _done()
	return true


# --- §8яь.4 the crit's ceiling ------------------------------------------------------------------

func test_the_crit_ceiling_60_with_three_sources() -> bool:
	_meta("levels67_crit")
	MetaStore.set_steps(&"aim", 3)
	await start_main(67306, RUN.merged({&"upgrade/power": 1.5, &"creep/hp": 1000000.0, &"creep/speed": 0.0, Styles.KEY: 1.0, Styles.STEP_KEY: 2.0}, true))
	no_hit_stop()
	var keen := _id_titled("Глазомер")
	check(keen != &"", "control: «Глазомер» (step 2)")
	_hold({keen: 3})
	check(drum.take_trophy(&"thermo_loop") >= 0, "control: «Термоконтур» in its slot")
	await physics_frames(5)
	var raw := Tuning.f(&"crit/chance", 0.0)
	check(raw >= 0.649, "control: three sources add 65 %% (40 + 20 + 5): %.3f" % raw)
	waves.stop()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(5)
	var spot := player.global_position
	var places: Array[Vector3] = []
	for deg: float in [-40.0, 0.0, 40.0]:
		places.append(spot + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(deg)) * 1.4)
	var targets: Array[Enemy] = []
	for at in places:
		targets.append(spawn(&"creep", at))
	await physics_frames(20)
	var counts := [0, 0]
	var tags := {}
	# The fists' blows only: «Термоконтур»'s puddles (its trophy's tag) and a body's slam into a wall are no punch.
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if hit != null and hit.kind == HitInfo.KIND_MELEE and targets.has(enemy) and not ModuleDb.is_trophy(hit.tag) and hit.tag != &"wall":
			counts[0] += 1
			tags[hit.tag] = int(tags.get(hit.tag, 0)) + 1
			if hit.crit:
				counts[1] += 1
	Events.enemy_hit.connect(on_hit)
	for n in 700:
		if counts[0] >= 1800:
			break
		place_player(spot)
		for index in targets.size():
			if is_instance_valid(targets[index]):
				targets[index].global_position = places[index]
				targets[index].velocity = Vector3.ZERO
		aim(Vector3.RIGHT)
		await tap(&"punch")
		await game_seconds(0.3)
	Events.enemy_hit.disconnect(on_hit)
	var share := float(counts[1]) / maxf(float(counts[0]), 1.0)
	var sigma := sqrt(CRIT_MAX * (1.0 - CRIT_MAX) / maxf(float(counts[0]), 1.0))
	check(counts[0] >= 1200, "control: %d punches on the three" % counts[0])
	check(absf(share - CRIT_MAX) <= 3.0 * sigma, "§8яь.4 the crit's chance of all sources never over 60 %%: %.3f of %d (±%.3f)" % [share, counts[0], 3.0 * sigma])
	print("NOTE 67 crit: %d of %d = %.3f (raw %.3f), tags %s" % [counts[1], counts[0], share, raw, tags])
	await _done()
	return true
