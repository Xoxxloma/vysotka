## Rules §8ш.3 with the critic's §8ш.6 (task 21, idea 10, slice C): the foreman's
## competition and the stray thing; the choices' sizes said as they are. The
## foreman (tier 2): after his line the room shuts, an elite shock-worker comes;
## its fall - +40 scrap and a choice of upgrades, the doors open. The stray thing
## (after breakthrough 2): the thing alone; touched - psychosis +10, the next
## note from reality marked (game-developer2's §8ч), the room's board a leak.
extends TestCase

const SOURCE := &"test_resident_more"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node
var _director: RunDirector
var _breakthroughs: int = -1


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if _breakthroughs >= 0:
		MetaStore.set_breakthroughs(_breakthroughs)
	_breakthroughs = -1
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in the event room of tier `tier` with `event`.
func _in_the_event(event: StringName, tier: int, seed: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	_knob(&"wave/spawn_telegraph", 0.0)
	MetaPerks.open_tier(tier)
	# A seed whose tier has an event room (a skirmish from room 4 on).
	var found := seed
	for tried in range(seed, seed + 60):
		var plan := TierPlan.build(tried, tier)
		var has := false
		for index in plan.size():
			has = has or plan.type_of(index + 1) == TierPlan.EVENT
		if has:
			found = tried
			break
	(load("res://main.gd") as GDScript).set(&"pending_seed", found)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	if _director.on_stairs():
		_director.basement_talk().exit_asked.emit()
		await physics_frames(4)
	var room := 0
	for index in _director.run.tier.size():
		if _director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	check(room >= 4, "control: tier %d's event room: %d" % [tier, room])
	_director.run.room = room
	_director.next_event = event
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	return _director.resident()


func _row(choice: StringName) -> Dictionary:
	for row in _director.event_rows():
		if StringName(row["id"]) == choice:
			return row
	return {}


func test_the_choices_sizes_are_said_as_they_are() -> bool:
	await _in_the_event(ResidentEvents.GRANNY, 1, 2701)
	check(String(_row(&"opt_1").get("text", "")).contains("из %d" % Upgrades.choice_size()), "the granny's: %s" % _row(&"opt_1").get("text"))
	_director.next_event = ResidentEvents.RADIO
	_director.call(&"_start_tier_room")
	await physics_frames(2)
	check(String(_row(&"opt_2").get("text", "")).contains("из 2"), "the radio's: %s" % _row(&"opt_2").get("text"))
	_director.next_event = ResidentEvents.STOREKEEPER
	_director.call(&"_start_tier_room")
	await physics_frames(2)
	check(String(_row(&"opt_1").get("text", "")).contains("из 3"), "the storekeeper's: %s" % _row(&"opt_1").get("text"))
	for row in _director.event_rows():
		check(not String(row["text"]).contains("%"), "no sign left: %s" % row["text"])
	return true


func test_the_foreman_s_competition_and_its_prize() -> bool:
	var who := await _in_the_event(ResidentEvents.FOREMAN, 2, 2702)
	check(who != null, "the foreman")
	if who == null:
		return true
	check(String(_row(&"opt_1").get("text", "")).contains("40"), "§8ш.3 +40 scrap said")
	var scrap := _director.run.scrap
	check(_director.choose_event(&"opt_1"), "the competition")
	var talk := _director.resident_talk()
	if talk != null:
		talk.end()
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.FIGHT, "§8ш.3 a fight in his room")
	var drum := _scene.get(&"drum") as DrumController
	check(not drum.input_enabled, "§8ш.7 the duel on fists: the drum off")
	for door in (_scene.get(&"arena") as Arena).get_doors():
		check(not door.is_open(), "the room shut")
	var waves := _scene.get(&"waves") as WaveDirector
	var rival: Enemy = null
	for step in 200:
		await physics_frames(2)
		for enemy in waves.get_enemies():
			if enemy is Shock:
				rival = enemy
		if rival != null and rival.is_active():
			break
	check(rival != null and rival.is_elite, "§8ш.3 one elite shock-worker")
	var offered: Array[StringName] = []
	_director.upgrade_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	if rival is Shock:
		await _the_norm(rival as Shock)
	var augments := _director.run.augments_taken
	check(_director.rewards_on() and _director.augment_due(), "control: an elite of the tier would drop an augmentation here")
	if rival != null:
		# Past its shield (an elite of the loop may have one).
		var blow := HitInfo.make(99999.0, HitInfo.KIND_MELEE, _scene.get(&"player"))
		blow.true_damage = true
		rival.health.apply_hit(blow)
	for step in 120:
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			break
	check_eq(_director.state, RunDirector.State.CHOOSE, "§8ш.3 won: the choice of an upgrade")
	check_eq(offered.size(), Upgrades.choice_size(), "its cards")
	check(_director.run.scrap >= scrap + 40, "§8ш.3 +40 scrap: %d from %d" % [_director.run.scrap, scrap])
	# Task 59.2 (the author: «с него падает и карточка и аугментация»): his prize alone -
	# no augmentation of an elite (red on 4376aab2: fight.gd's _on_enemy_died dropped one).
	check(_director.get_augment_pickups().is_empty(), "59.2 §8ш.3 no augmentation off the foreman's man: %d" % _director.get_augment_pickups().size())
	check_eq(_director.run.augments_taken, augments, "59.2 no elite's augmentation counted")
	if not offered.is_empty():
		_director.take_upgrade(offered[0])
	await physics_frames(2)
	var open := false
	for door in (_scene.get(&"arena") as Arena).get_doors():
		open = open or door.is_open()
	check(open, "the doors open")
	var log: RunLog = _scene.get(&"run_log")
	var won := (log.snapshot().get("events", []) as Array).filter(func(event: Dictionary) -> bool: return event.get("type", "") == "resident" and event.get("choice", "") == "won")
	check_eq(won.size(), 1, "§8ш.4 the record: won")
	tree.paused = false
	return true



## §8яц.3 (task 59.1, the author: «элитный враг в одиночку слишком просто»; his pick
## «Норма»): the competition's man - health ×3 over the elite's (420 by the
## rules' 140), a shield in front always: a blow from the front takes nothing, from
## behind it breaks it and lands; 4 s on it stands again; his plan a step every
## 1.5 s (not shock/step_sec 4) up to +60 %. An elite of another room as it was.
## Red on f9a63fd2: 140 health, a shield by elite/shield_share, a step every 4 s.
func _the_norm(rival: Shock) -> void:
	var expected := float(rival.call(&"_max_hp")) * rival.tune(&"elite/hp_scale") * 3.0
	check_near(rival.health.max_hp, expected, "§8яц.3 his health ×3 over the elite's: %.0f" % rival.health.max_hp, 0.5)
	check_near(rival.health.hp, rival.health.max_hp, "full")
	var shield: EliteShield = null
	for holder: Node in [rival.visual, rival]:
		if holder != null and shield == null:
			shield = holder.get_node_or_null(^"Shield") as EliteShield
	check(shield != null and shield.is_intact(), "§8яц.3 a shield in front always")
	if shield == null:
		return
	var hero := _scene.get(&"player") as Node3D
	var front := HitInfo.make(10.0, HitInfo.KIND_MELEE, hero, -rival.facing)
	hero.global_position = rival.global_position + rival.facing * 1.5
	var hp := rival.health.hp
	rival.health.apply_hit(front)
	check_near(rival.health.hp, hp, "§8яц.3 a blow from the front: nothing", 0.01)
	check(shield.is_intact(), "the shield stands")
	hero.global_position = rival.global_position - rival.facing * 1.5
	rival.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, hero, rival.facing))
	check(not shield.is_intact(), "§8яц.3 a blow from behind breaks it")
	check(rival.health.hp < hp, "and lands")
	hero.global_position = rival.global_position + Vector3(8.0, 0.0, 0.0)
	await seconds(3.8)
	check(not shield.is_intact(), "§8яц.3 not before 4 s")
	await seconds(0.4)
	check(shield.is_intact() and shield.is_shown(), "§8яц.3 4 s on it stands again")
	check_near(rival.growth(), minf(floorf(rival.lived / 1.5) * 0.1, 0.6), "§8яц.3 his plan +10 %% every 1.5 s: lived %.1f s" % rival.lived, 0.001)
	check(rival.growth() >= 0.2, "§8яц.3 the plan grown in ~4 s by 1.5 s steps: %.1f" % rival.growth())
	var other := Shock.new()
	other.lived = 3.9
	check_near(other.growth(), 0.0, "§8яц.3 another room's shock-worker: shock/step_sec 4 as it was")
	other.free()

func test_the_stray_thing_after_breakthrough_two() -> bool:
	check(not ResidentEvents.pool(1, {}, 1).has(ResidentEvents.STRAY_THING), "§8ш.5 not at breakthrough 1")
	check(ResidentEvents.pool(1, {}, 2).has(ResidentEvents.STRAY_THING), "§8ш.5 at 2, tier 1")
	check(ResidentEvents.pool(2, {}, 2).has(ResidentEvents.STRAY_THING), "and tier 2")
	_breakthroughs = MetaStore.breakthroughs()
	MetaStore.set_breakthroughs(2)
	var thing := await _in_the_event(ResidentEvents.STRAY_THING, 1, 2703)
	check(thing != null, "the thing")
	if thing == null:
		return true
	check(thing.find_children("*", "CharacterVisual", true, false).is_empty(), "§8ш.3 no one by it")
	check(thing.get_node_or_null(^"Thing") != null, "the thing itself")
	check(thing.get_node_or_null(^"ColdLight") != null, "§8ш.7 a faint cold light over it")
	var line := (_scene.get(&"overlay") as RunOverlay).hud.get_room_text()
	check(line.contains(Strings.of(&"ROOM_STRAY")) and not line.split(" · дальше")[0].contains(Strings.of(&"ROOM_EVENT")), "§8ш.7 the HUD «находка», no resident: %s" % line)
	var player: Node3D = _scene.get(&"player")
	player.call(&"teleport", thing.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	var hint := thing.get_node_or_null(^"Hint") as Label3D
	check(hint != null and hint.visible and hint.text.contains("осмотреть"), "§8ш.7 «E — осмотреть»: %s" % (hint.text if hint != null else "none"))
	var drum := _scene.get(&"drum") as DrumController
	var psychosis := drum.psychosis_accumulated()
	check(String(_row(&"opt_1").get("text", "")).contains("10"), "§8ш.3 psychosis +10 said")
	check(_director.choose_event(&"opt_1"), "touched")
	check_near(drum.psychosis_accumulated() - psychosis, 10.0, "§8ш.3 psychosis +10", 0.01)
	# §8ч.6 (game-developer2): the note from reality at once, by the thing.
	var real := tree.get_nodes_in_group(NotePickup.GROUP).filter(func(node: Node) -> bool: return Archive.is_real((node as NotePickup).note))
	check(real.size() == 1 and Enemy.flat((real[0] as Node3D).global_position).distance_to(Enemy.flat(thing.global_position)) < 2.0, "§8ш.3 with §8ч.6 a note from reality at once, by the thing")
	var boards := (_scene.get(&"arena") as Arena).find_children("*", "LedBoard", true, false)
	for board in boards:
		check((board as LedBoard).leaking, "§8ш.7 the board's line cut: the leak at once")
	return true
