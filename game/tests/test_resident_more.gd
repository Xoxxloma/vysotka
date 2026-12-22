## Rules §8ш.3 with the critic's §8ш.6 (task 21, idea 10, slice C): the foreman's
## competition and the stray thing; the choices' sizes said as they are. The
## foreman (tier 2): after his line the room shuts, an elite shock-worker comes;
## its fall - +40 scrap and a choice of upgrades, the doors open. The stray thing
## (after breakthrough 2): the thing alone; touched - its own deal, the next
## note from reality marked (game-developer2's §8ч), the room's board a leak.
## Task 79.1 (the author on build task-78: «тетрадь капельница дают обе психоз при
## чем в открытую»): the jacket «Коснуться», psychosis +10 as before; the drip
## «Подключиться» - health for psychosis, both on its row; the notebook «Открыть», no
## number - one of four by the run's seed (health and armour on their most for the
## run, psychosis, scrap), said by a caption only as it is given.
extends TestCase

const SOURCE := &"test_resident_more"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node
var _director: RunDirector
var _breakthroughs: int = -1
var _captions: Array[String] = []


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func cleanup() -> void:
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	_captions.clear()
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	# The run's gains (§8б) live as TierRewards' modifiers till the next run begins: none here.
	Tuning.remove_modifiers(TierRewards.SOURCE)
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
	_knob(&"wave/spawn_telegraph", 0.0)
	MetaPerks.open_tier(tier)
	# A seed whose tier has an event room (a skirmish from room 4 on).
	var found := seed
	for tried in range(seed, seed + 60):
		var plan := TierPlan.build(tried, tier)
		var has := false
		for index in plan.size():
			has = has or plan.type_of(index + 1) == Tiers.EVENT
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
		if _director.run.tier.type_of(index + 1) == Tiers.EVENT:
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
	check(_director.choose_event(&"opt_1"), "touched")
	# §8ч.6 (game-developer2): the note from reality at once, by the thing.
	var real := tree.get_nodes_in_group(Groups.NOTE_PICKUPS).filter(func(node: Node) -> bool: return Archive.is_real((node as NotePickup).note))
	check(real.size() == 1 and Flat.of((real[0] as Node3D).global_position).distance_to(Flat.of(thing.global_position)) < 2.0, "§8ш.3 with §8ч.6 a note from reality at once, by the thing")
	var boards := (_scene.get(&"arena") as Arena).find_children("*", "LedBoard", true, false)
	for board in boards:
		check((board as LedBoard).leaking, "§8ш.7 the board's line cut: the leak at once")
	return true


## Task 79.1: the stray thing's room with its thing `thing` (DRIP, JACKET, NOTEBOOK).
func _the_thing(thing: StringName, seed: int) -> Resident:
	_breakthroughs = MetaStore.breakthroughs()
	MetaStore.set_breakthroughs(2)
	var who := await _in_the_event(ResidentEvents.STRAY_THING, 1, seed)
	_director.ctx.events.event_stray = thing
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	return who


func _digits(text: String) -> bool:
	for c in text:
		if c >= "0" and c <= "9":
			return true
	return false


func test_the_jacket_as_before_psychosis_10_said() -> bool:
	check(await _the_thing(&"JACKET", 7911) != null, "control: the jacket")
	var drum := _scene.get(&"drum") as DrumController
	var text := String(_row(&"opt_1").get("text", ""))
	check(text.begins_with("Коснуться") and text.contains("+10"), "79.1 the jacket's row as before: %s" % text)
	var psychosis := drum.psychosis_accumulated()
	check(_director.choose_event(&"opt_1"), "touched")
	check_near(drum.psychosis_accumulated() - psychosis, 10.0, "§8ш.3 the jacket: psychosis +10", 0.01)
	return true


func test_the_drip_health_for_psychosis_both_said() -> bool:
	check(await _the_thing(&"DRIP", 7912) != null, "control: the drip")
	var heal := ResidentEvents.tuned(&"event/stray_thing/drip_heal")
	var price := ResidentEvents.tuned(&"event/stray_thing/drip_psychosis")
	check(heal >= 20.0 and price > 0.0, "79.1 health for psychosis: +%d for +%d" % [heal, price])
	var text := String(_row(&"opt_1").get("text", ""))
	check(text.begins_with("Подключиться") and text.contains("+%d здоровья" % roundi(heal)) and text.contains("психоз +%d" % roundi(price)), "79.1 its numbers on its row: %s" % text)
	var health := (_scene.get(&"player") as Node).get(&"health") as Health
	health.hp = health.max_hp - heal - 15.0
	var hp := health.hp
	var drum := _scene.get(&"drum") as DrumController
	var psychosis := drum.psychosis_accumulated()
	check(_director.choose_event(&"opt_1"), "plugged in")
	check_near(health.hp - hp, heal, "79.1 the drip: health +%d" % roundi(heal), 0.01)
	check_near(drum.psychosis_accumulated() - psychosis, price, "79.1 the drip: psychosis +%d" % roundi(price), 0.01)
	var real := tree.get_nodes_in_group(Groups.NOTE_PICKUPS).filter(func(node: Node) -> bool: return Archive.is_real((node as NotePickup).note))
	check_eq(real.size(), 1, "§8ш.3 a note from reality as before")
	return true


func test_the_notebook_no_number_then_one_gift_said() -> bool:
	check(await _the_thing(&"NOTEBOOK", 7913) != null, "control: the notebook")
	var text := String(_row(&"opt_1").get("text", ""))
	check(text == "Открыть" and not _digits(text), "79.1 «Открыть», no number before: %s" % text)
	var given: Array[Dictionary] = []
	_director.event_done.connect(func(info: Dictionary) -> void: given.append(info))
	var drum := _scene.get(&"drum") as DrumController
	var psychosis := drum.psychosis_accumulated()
	var scrap := _director.run.scrap
	var health := (_scene.get(&"player") as Node).get(&"health") as Health
	var most := health.max_hp
	var armor := health.max_armor
	check(_director.choose_event(&"opt_1"), "opened")
	check_eq(given.size(), 1, "control: the record")
	var gift := StringName(given[0].get("gift", "")) if not given.is_empty() else &""
	check(ResidentEvents.NOTEBOOK_GIFTS.has(gift), "79.1 one of the four: %s" % gift)
	var amount := ResidentEvents.notebook_amount(gift) if gift != &"" else 0.0
	var changed := [health.max_hp - most, health.max_armor - armor, drum.psychosis_accumulated() - psychosis, float(_director.run.scrap - scrap)]
	var at := ResidentEvents.NOTEBOOK_GIFTS.find(gift)
	for index in changed.size():
		check_near(float(changed[index]), amount if index == at else 0.0, "79.1 the %s gift: %s by %.1f" % [gift, ResidentEvents.NOTEBOOK_GIFTS[index], changed[index]], 0.01)
	check(_captions.any(func(line: String) -> bool: return line.begins_with("ТЕТРАДЬ") and line.contains("+%d" % roundi(amount))), "79.1 what it gave said: %s" % [_captions])
	var real := tree.get_nodes_in_group(Groups.NOTE_PICKUPS).filter(func(node: Node) -> bool: return Archive.is_real((node as NotePickup).note))
	check_eq(real.size(), 1, "§8ш.3 a note from reality as before")
	return true


## Task 79.1: each of the notebook's four - by the run's seed (another room another
## draw), all four come; each gives its own and only its own, said by its caption.
## Health and armour stay on their most through the run's rewards anew and the next room.
func test_the_notebook_s_four_gifts_each_its_own() -> bool:
	var counts := {}
	for seed in 400:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var gift := ResidentEvents.notebook_gift(rng)
		counts[gift] = int(counts.get(gift, 0)) + 1
	for gift: StringName in ResidentEvents.NOTEBOOK_GIFTS:
		check(int(counts.get(gift, 0)) >= 60, "79.1 the %s about a quarter of 400 draws: %d" % [gift, int(counts.get(gift, 0))])
	check(await _the_thing(&"NOTEBOOK", 7914) != null, "control: the notebook")
	var health := (_scene.get(&"player") as Node).get(&"health") as Health
	var drum := _scene.get(&"drum") as DrumController
	var seen := {}
	for room in range(1, 60):
		if seen.size() == ResidentEvents.NOTEBOOK_GIFTS.size():
			break
		_director.run.room = room
		var before := [health.max_hp, health.max_armor, drum.psychosis_accumulated(), float(_director.run.scrap)]
		_captions.clear()
		var info := {"scrap": 0, "psychosis": 0.0}
		_director.ctx.events._notebook_gift(info)
		var gift := StringName(info.get("gift", ""))
		if seen.has(gift):
			continue
		seen[gift] = true
		var at := ResidentEvents.NOTEBOOK_GIFTS.find(gift)
		var amount := ResidentEvents.notebook_amount(gift)
		var after := [health.max_hp, health.max_armor, drum.psychosis_accumulated(), float(_director.run.scrap)]
		for index in after.size():
			check_near(float(after[index]) - float(before[index]), amount if index == at else 0.0, "79.1 %s: %s" % [gift, ResidentEvents.NOTEBOOK_GIFTS[index]], 0.01)
		check(_captions.size() == 1 and _captions[0].begins_with("ТЕТРАДЬ") and _captions[0].contains("+%d" % roundi(amount)), "79.1 %s said: %s" % [gift, _captions])
		if gift == &"armor":
			check_near(health.armor, health.max_armor, "79.1 the armour full at once")
	check_eq(seen.size(), ResidentEvents.NOTEBOOK_GIFTS.size(), "79.1 all four by the seed: %s" % [seen.keys()])
	# The run's rewards laid anew (a reward taken): the armour and the health stay.
	var armor := health.armor
	var most := health.max_hp
	health.hp = most - 50.0
	_director.ctx.rewards._apply_reward_modifiers()
	check_near(health.armor, armor, "79.1 the armour kept through the rewards anew")
	check_near(health.max_hp, most, "79.1 the health's most kept")
	# Task 79.8 (as 9401bb8b's serum): no dip and back - no heal of the run's +health.
	check_near(health.hp, most - 50.0, "79.8 the rewards anew heal nothing")
	return true
