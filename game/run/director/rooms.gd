## The run's rooms: a room's start and its waves (a tier's rooms, the stairs between tiers, the rests), the hero's heal.
## A service of the run (docs/engineering.md §14 П1, П6): the room's info and waves its own; it sees its port
## (RoomsPort), names no director and no neighbour; what follows a room's start that is not its own it tells by its
## signals, and the director orders the rest (a room's clear is the director's end_room()).
## No class_name: preload("res://run/director/rooms.gd").
extends Node

## A room begins: its place, kind, layout and marks, a copy (the director's room_started).
signal room_started(info: RoomInfo)
## Rules §8ц.4: the run's room 1 built - the house's summary, once a run.
signal first_room_built
## Rules §8ш: an event's room began, cleared (the director starts its event in `layout`).
signal event_room_reached(layout: RoomLayout)
## Rules §8с.2: the stairs between the tiers built and rested on (the director lays their card and way up).
signal stairs_reached

const CAPTION_REST := &"RUN_CAPTION_REST"
## §8с.13: the rest's caption with the health healed, with both, with nothing.
const CAPTION_REST_HEAL := &"RUN_CAPTION_REST_HEAL"
const CAPTION_REST_BOTH := &"RUN_CAPTION_REST_BOTH"
const CAPTION_REST_PLAIN := &"RUN_CAPTION_REST_PLAIN"
const CAPTION_ARMOR := &"RUN_CAPTION_ARMOR"
## §8яяг.10: the run's chamber a level up on the stairs after a boss.
const CAPTION_CHAMBER_LEVEL := &"RUN_CAPTION_CHAMBER_LEVEL"
const WAVE_THINNING := preload("res://run/wave_thinning.gd")
## The tier's wave: the ramp, the ambush, the full elite.
const TIER_WAVE := preload("res://run/tier_wave.gd")
## The tier's base and its alarm: the room's growth.
const ALARM := preload("res://run/alarm.gd")
## «Сцепка»'s look, warmed with the room (engineering §7).
const COUPLING_LOOK := preload("res://drum/coupling_look.gd")
const IMPLANTS := preload("res://art/implants.gd")
const SHIELD_GLASS := preload("res://art/shield_glass.gd")
## Tier 3's «Пневмопочта» rooms take the post's things.
## The things of the real world the rooms take after the third breakthrough.
const REALITY_THINGS := preload("res://rooms/reality_things.gd")
const RoomsPort := preload("res://run/director/rooms_port.gd")
const WARMING := preload("res://core/warming.gd")
const State := RoomsPort.LIVE.State
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least (the director's MACHINE_CLEAR).
const MACHINE_CLEAR := 0.5

var port: RoomsPort
## The rest's refill made the hero's armour fuller (the rest's caption says it).
var _armor_filled: bool = false
## §13.11: the room's waves were composed as a crowded one (TierComposer.crowded: tier 3's typists' or dense room,
## tier 4's by its count) - its music's and TypistGate's cap (WaveDirector.crowded).
var _crowd: bool = false
## The room in progress as room_started told it (the director's room_info(), the run's log): its type, place,
## waves, marks; null before the first. A room the rooms part does not start sets it whole (set_info), a part adds
## its mark on info().
var _info: RoomInfo
## The stairs' warm-up is on (_warm_on_stairs): their dark waits for it.
var warming: bool = false
## The waves of the room in progress as the tier's plan made them: each a list of {role, elite}. Empty in a rest room.
var room_waves: Array = []


func _init(p_port: RoomsPort) -> void:
	port = p_port
	name = "RoomsPart"
	TIER_WAVE.register()
	ALARM.register()
	REALITY_THINGS.register()


## The room in progress's info as it is, null before the first (the director's room_info() hands out a copy): a part
## marks its own on it (its decree, its event, its stray's board).
func info() -> RoomInfo:
	return _info


## A room this part does not start (the shelter, the hall, an easter's room, the Host's studio): `whole` its info.
func set_info(whole: RoomInfo) -> void:
	_info = whole


## A room with no waves of the tier's (an easter's).
func drop_waves() -> void:
	room_waves = []


## The number of the boss's room in the run's tier (its last).
func boss_room() -> int:
	var plan := port.scene.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == Tiers.BOSS:
			return room
	return plan.size()


## Elites of the tier the player has not killed yet (the module screen's number): alive in the room
## now, and one in every elite room ahead. A dead elite, one that has just dropped its module too, is
## not counted.
func elites_ahead() -> int:
	var run := port.live.run
	var plan := port.scene.plan()
	if run == null or plan == null:
		return 0
	var count := 0
	for enemy in port.scene.waves().get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	for room in range(run.room + 1, plan.size() + 1):
		if plan.type_of(room) == Tiers.ELITE:
			count += 1
	return count


## The room starting now is a rest: the tier's rest or the one before the boss.
func _rest_room() -> bool:
	return [Tiers.REST, Tiers.REST_BOSS].has(port.room_type())


func enter_room(fight: bool) -> void:
	# §8м.2: «Броня» full as a rest starts (the tier's, the one before the boss; the stairs,
	# _start_stairs) - no more in a fight, an event, the boss's.
	if _rest_room():
		_refill_armor_told()
	if fight:
		# §8н.6: the kinds of enemy built once, before the fight.
		warm_enemies.call_deferred()
	# §8н.6: what the loader's threads have finished, held (PropPreload).
	PropPreload.collect()
	# §8яю.2: the tier's growth - laid before the room's enemies come.
	ALARM.enter(port.live.run, fighting_ordinal(), port.scene.plan().added_decrees())
	start_tier_room()


## Rules §8н.6: one of each kind of the run's enemies (the boss has her own
## room's build) and the phantoms, under the floor where the hero stands - the
## first of a kind no more half a second of a fight (EnemyWarmup).
func warm_enemies() -> void:
	var hero := port.scene.hero()
	if not port.live.is_inside_tree() or hero == null or not hero.is_inside_tree():
		return
	var under := port.live
	EnemyWarmup.warm(under, warm_scenes(), hero.global_position)
	# The finds' materials and models, once a game (engineering §7).
	FindLook.warm(under, hero.global_position)
	# The dust of a body struck into another or a wall, once a game.
	DustCloud.warm(under, hero.global_position)
	# The deputy's hologram (rules §8ш), once a game.
	IMPLANTS.warm(under, hero.global_position)
	# An enemy's shield, its glass whole and in shards, once a game.
	SHIELD_GLASS.warm(under, hero.global_position)
	# The water and the steam (the keys' trail the same kind), once a game.
	WaterPuddle.warm(under, hero.global_position)
	# The trophies' «Сцепка» chain, «Горячий цех» billet, «Таран-привод»'s wet floor, once a game.
	COUPLING_LOOK.warm(under, hero.global_position)
	HotBillet.warm(under, hero.global_position)
	WetFloor.warm(under, hero.global_position)
	# The Kadrovik's trophies' plate and sheets, once a game.
	Trophies.warm(under, hero.global_position)


## On the stairs, once the tier's art is loaded: a kind's body a frame while their dark holds, then while the hero
## stands, then in the next door's dark, which waits for the last (DoorsPart.through_dark). Nothing with no picture to
## warm it for (WARMING).
func _warm_on_stairs() -> void:
	var run := port.live.run
	var stairs := port.scene.arena().layout
	var body := port.scene.hero() as CharacterBody3D
	if body == null or not body.is_inside_tree() or not WARMING.has_use():
		return
	warming = true
	await EnemyWarmup.warm_idle(port.live, warm_scenes(), body,
		func() -> bool: return PropPreload.is_done() and (port.in_the_dark() or body.velocity.length() < 0.1),
		func() -> bool: return port.live.run == run and port.scene.arena().layout == stairs)
	warming = false


## Every kind of enemy the tier's fights warm (EnemyWarmup), the kinds of the room in progress and the phantoms too.
func warm_scenes() -> Array[PackedScene]:
	var here: Dictionary[StringName, bool] = {}
	for wave: Array in room_waves:
		for enemy: Dictionary in wave:
			here[enemy["role"]] = true
	var scenes: Array[PackedScene] = []
	var tier := Tiers.def(port.live.run.level)
	for role: StringName in port.scene.enemy_scenes:
		# The bosses have their rooms' builds (the Brigade's workers are brutes, warmed).
		if role == port.scene.boss_role or role == Brigade.ROLE:
			continue
		var def := Roles.of(role)
		if here.has(role) or def == null or tier.brings(def.tier):
			scenes.append(port.scene.enemy_scenes[role])
	scenes.append(Phantom.scene(false))
	scenes.append(Phantom.scene(true))
	return scenes


## One WaveDef per wave of the room's rows; a row is a list of {role, elite} (`delay`, `apart`
## where given), `rules` says for each wave when the next one comes. `wave/count_scale` stays out:
## a tier's rows are counted already (TierPlan).
func _make_waves(rows: Array, rules: Array = []) -> Array[WaveDef]:
	var waves: Array[WaveDef] = []
	for index in rows.size():
		var wave := WaveDef.new()
		for enemy: Dictionary in rows[index]:
			var role: StringName = enemy["role"]
			var scene: PackedScene = port.scene.enemy_scenes.get(role)
			if scene == null:
				push_error("RunDirector: no scene for the enemy role `%s`" % role)
				continue
			wave.add(
				scene, 1, 1 if enemy.get("elite", false) else 0,
				false, enemy.get("delay", 0.0), enemy.get("apart", false)
			)
		var rule: Dictionary = rules[index] if index < rules.size() else {}
		wave.next_share = rule.get("next_share", -1.0)
		wave.next_alive_max = rule.get("next_alive_max", -1)
		var without: Variant = rule.get("next_without")
		if without != null and port.scene.enemy_scenes.has(without):
			wave.next_without.append(port.scene.enemy_scenes[without])
		waves.append(wave)
	return waves


## §8с.13: the rest's caption says what it
## did - «ОТДЫХ: здоровье +N, психоз −N», a part of none left out, «ОТДЫХ» alone
## when it did nothing.
func _rest_caption(healed: float, taken: float) -> void:
	var health := roundi(healed)
	var psychosis := roundi(taken)
	var text := Strings.of(CAPTION_REST_PLAIN)
	if health > 0 and psychosis > 0:
		text = Strings.fill(CAPTION_REST_BOTH, {"health": health, "psychosis": psychosis})
	elif health > 0:
		text = Strings.of(CAPTION_REST_HEAL) % health
	elif psychosis > 0:
		text = Strings.of(CAPTION_REST) % psychosis
	Events.caption_requested.emit(text, Events.CAPTION_INFO)
	# «БРОНЯ ПОЛНАЯ» after it when the rest filled the hero's armour.
	if _armor_filled:
		_armor_filled = false
		var armor := Strings.of(CAPTION_ARMOR)
		port.live.get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(func() -> void: Events.caption_requested.emit(armor, Events.CAPTION_INFO))


## §8яяг.10: the run's chamber a level up, said on the stairs - after the rest's caption and the armour's.
func _say_chamber_grown() -> void:
	var drum := port.scene.drum().drum
	var chamber := drum.own_chamber()
	var text := Strings.fill(CAPTION_CHAMBER_LEVEL, {"module": ModuleDb.get_def(chamber).title, "level": drum.own_level()})
	port.live.get_tree().create_timer(Events.CAPTION_SEC * 2.0, false).timeout.connect(func() -> void: Events.caption_requested.emit(text, Events.CAPTION_INFO))


## §8яц.9: the hero's armour full at a rest and on the stairs; whether it
## grew is kept for the rest's caption.
func _refill_armor_told() -> void:
	var hero := port.scene.hero()
	var before := float(hero.call(&"armor")) if is_instance_valid(hero) and hero.has_method(&"armor") else 0.0
	port.refill_armor()
	_armor_filled = is_instance_valid(hero) and hero.has_method(&"armor") and float(hero.call(&"armor")) > before + 0.001


## heal(`amount`) and the health he really got.
func heal_told(amount: float) -> float:
	var health := port.player_health()
	var before := health.hp if health != null else 0.0
	heal(amount)
	return maxf((health.hp if health != null else 0.0) - before, 0.0)


## Gives the player `amount` of health back and tells what he really got.
func heal(amount: float) -> void:
	var health := port.player_health()
	if amount <= 0.0 or health == null or health.is_dead():
		return
	var before := health.hp
	health.heal(amount)
	if health.hp > before:
		Events.player_healed.emit(health.hp - before)


## §8б.19: the room in progress comes before a fork whose doors are
## spread over its walls - the tier's forks take turns (RoomTemplates.DOOR_SPREAD),
## the first of them by the run's seed and the tier.
func fork_spread() -> bool:
	var run := port.live.run
	var rooms: Array = port.scene.plan().rooms
	if run.room < 1 or run.room > rooms.size() or not bool(rooms[run.room - 1].get("fork_after", false)):
		return false
	var ordinal := 0
	for index in run.room - 1:
		if bool(rooms[index].get("fork_after", false)):
			ordinal += 1
	return RoomTemplates.DOOR_SPREAD.spread_at(ordinal, absi(hash([run.run_seed, run.level, &"fork_spread"])) % 2)


## A room of the tier begins: the room before cleared away, its decree, its place picked, laid and built,
## its waves made, its info told - then its fight or its quiet.
func start_tier_room() -> void:
	var run := port.live.run
	_clear_room_before()
	var slot: Dictionary = port.scene.plan().rooms[run.room - 1]
	var type: StringName = slot["type"]
	var rng := run.rng(RunState.STREAM_TIER)
	var def := Tiers.def(run.level)
	var decree_id := _start_decree(slot, type)
	var boss := port.open_boss_room(type == Tiers.BOSS)
	var pick := _pick_place(type, rng, def, _decree_places(slot), boss)
	if boss != null:
		boss.on_entered()
	var layout := _lay_out(slot, pick)
	var roles := _room_roles(slot, type, layout, def)
	_lay_reality(type, layout, def)
	_build_room(layout)
	var waves := _room_wave_defs(type, _table_waves(slot, type, rng, def, roles, boss), boss)
	port.scene.waves().crowded = _crowd and Tiers.FIGHTING.has(type)
	_info = _told_room(slot, pick, decree_id, layout, waves.size())
	_info.boss_track = boss.track() if boss != null else &""
	_info.lead = boss.music if boss != null else null
	Events.tier_room_started.emit(_info.copy())
	if not waves.is_empty():
		_begin_fight(layout, waves, boss)
	else:
		_begin_quiet(type, layout)
	port.update_drum()


## What the room before left lying is gone with it.
func _clear_room_before() -> void:
	port.drop_rewards()
	port.drop_resident()
	port.drop_upgrades()
	port.drop_augments()
	port.new_room()


## §8ям: the room's decree (the plan's, or F1's) made, the room before's ended; its id, &"" none.
func _start_decree(slot: Dictionary, type: StringName) -> StringName:
	port.end_decree()
	var decree_id := port.decree_for(slot, type)
	port.make_decree(decree_id)
	return decree_id


## §8ям: the places the room is picked from - the decree's own (Капремонт, Уплотнение) before the
## path's; the chief's wide rooms (§8ях); none (the path's pool) else.
func _decree_places(slot: Dictionary) -> Array[StringName]:
	var decree := port.decree()
	if decree != null:
		return decree.templates(port.live.run.path, port.scene.plan().number)
	return ChiefRoom.places() if ChiefRoom.is_chief(slot) else ([] as Array[StringName])


## The room's place {template, mirrored, path}: a fighting room's from the path's pool (marked used), an
## event's, a boss's (its room's arena), a rest's.
func _pick_place(type: StringName, rng: RandomNumberGenerator, def: TierDef, decree_places: Array[StringName], boss: BossRoom) -> Dictionary:
	var run := port.live.run
	var pick := {"template": PlaceKit.TIER_REST, "mirrored": false, "path": run.path}
	if Tiers.FIGHTING.has(type):
		# §8с.13: a room with no machines (the sewing hall) only on an even fighting
		# place - the odd ones keep their machines.
		var machines := not def.base and Workshops.machine_room(fighting_ordinal())
		# §8с.13 (Q-54): the sure pair's last chance on the tier - a place it fits in.
		var fits: Callable = _fits_pair if machines and _pair_last_chance(def) else Callable()
		var drawn := TierPlan.pick_room(run.path, run.tier_used, rng, port.scene.plan().number, machines, decree_places, fits)
		if String(drawn["template"]) != "":
			pick = drawn
		run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
	elif type == Tiers.EVENT:  # §8яп.2: its own small room, no fight's place.
		pick["template"] = port.event_room()
	elif boss != null:
		pick["template"] = boss.arena()
	else:
		# §8с.4: tier 2's rests are the rest room set as the workshops, tier 3's as the
		# institution (RoomTemplates.tier_prefix: "" on tier 1).
		pick["template"] = StringName(RoomTemplates.tier_prefix(run.level) + String(_template_const(&"TIER_REST", PlaceKit.TIER_REST)))
	return pick


## §8с.13 (Q-54): the tier's sure pair («лента + пресс») not laid yet and the room in progress its plan's last
## room with machines (the last odd fighting room, the plan as it stands) - the pair's last chance before the boss.
func _pair_last_chance(def: TierDef) -> bool:
	var ordinal := fighting_ordinal()
	if not def.machines or port.live.run.pair_laid or ordinal < 3:
		return false
	var total := 0
	for room: Dictionary in port.scene.plan().rooms:
		total += 1 if Tiers.FIGHTING.has(room["type"]) else 0
	return ordinal == (total if total % 2 == 1 else total - 1)


## §8с.13 (Q-54): the sure pair fits the place `item` ({template, mirrored}) - laid as the room would lay it (its
## assemblies on a copy of the run's picks, its seeds), Workshops.lay with the pair due.
func _fits_pair(item: Dictionary) -> bool:
	var run := port.live.run
	var template: StringName = item["template"]
	var mirrored: bool = item["mirrored"]
	var layout := RoomTemplates.make(template, mirrored, run.assembly_picks.copy(), hash([run.run_seed, run.level, run.room, &"assemblies"]), fork_spread())
	var laid := Workshops.lay(layout, fighting_ordinal(), hash([run.run_seed, run.level, run.room, &"machines"]), true)
	return laid.get("pair", false) == true


## The room's layout from its place: its assemblies by the run's picks and the room's seed (§8д.3-4),
## its ways on, its neon by the run's path and seed (§8д.12).
func _lay_out(slot: Dictionary, pick: Dictionary) -> RoomLayout:
	var run := port.live.run
	var layout := RoomTemplates.make(pick["template"], pick["mirrored"], run.assembly_picks, hash([run.run_seed, run.level, run.room, &"assemblies"]), fork_spread())
	if not ChiefRoom.is_chief(slot): PlaceKit.lay_fight_kits(layout)
	EventRoom.ways_on(layout, bool(slot["fork_after"]))  # §8яр.1: a second way on only before a fork.
	layout.path = run.path
	layout.dress_seed = hash([run.run_seed, run.level, run.room, &"neon"])
	return layout


## Rules §8с.5, §8с.12: tier 2's machines - a belt or a press in every second
## fighting room of the tier, in place of old hazards.
## §8т.4: tier 2's roles of the room - which, how many
## fixers, where its fused stand (by its machines; three red sources at most). {} on tier 1, off a fight.
func _room_roles(slot: Dictionary, type: StringName, layout: RoomLayout, def: TierDef) -> Dictionary:
	var run := port.live.run
	if def.base or not Tiers.FIGHTING.has(type):
		return {}
	var ordinal := fighting_ordinal()
	# §8с.13: the sure pair from the second machine room on, till one is laid.
	# Tier 2 alone lays machines (TierDef.machines).
	var laid := Workshops.lay(layout, ordinal, hash([run.run_seed, run.level, run.room, &"machines"]), ordinal >= 3 and not run.pair_laid) if def.machines else {}
	if laid.get("pair", false):
		run.pair_laid = true
	# §8яв.2г: the vents' rooms tier 1's tables (no worker); §8яэ.1 tier 3's «Пневмопочта» tier 2's, tier 4's «Изнанка» tier 3's.
	if run.path == Tiers.VENT and not def.vent_roles:
		return {}
	var roles := workshop_roles(type, layout, run.rng(RunState.STREAM_TIER + 9), bool(slot["second_half"]))
	layout.fused_spots = roles["fused_spots"]
	return roles


## §8н.11: a thing of the real world in the room when the tier's next is due, its machines laid already; none in a
## decree's room (it lays its own).
func _lay_reality(type: StringName, layout: RoomLayout, def: TierDef) -> void:
	var run := port.live.run
	if port.decree() != null or not REALITY_THINGS.due(run, type, boss_room() - 1):
		return
	var names: Array[StringName] = []
	names.assign(def.reality.get(run.path, []) as Array)
	var thing := REALITY_THINGS.lay(layout, names, run.reality.keys(), hash([run.run_seed, run.level, run.room, &"reality"]))
	if thing != &"":
		run.reality[thing] = run.level


## The room built from its layout with its decree in it, the hero at its spawn; the house told what it knows.
func _build_room(layout: RoomLayout) -> void:
	var decree := port.decree()
	var arena := port.scene.arena()
	var hero := port.scene.hero()
	# Every zone of the room before goes with it.
	for zone in port.live.get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	if decree != null:
		decree.layout = layout
		decree.shape(layout)
	arena.build(layout)
	if decree != null:
		arena.get_node(^"Geometry").add_child(decree)
	port.announce_intruder()
	# §8ц.4: the house's summary as the run's first room begins.
	if port.live.run.room == 1:
		first_room_built.emit()
	if hero.has_method(&"teleport"):
		hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()


## The room's table of waves (room_waves) by its type, a boss's by its room (BossRoom.waves); the rules of its next
## waves, [] none.
func _table_waves(slot: Dictionary, type: StringName, rng: RandomNumberGenerator, def: TierDef, roles: Dictionary, boss: BossRoom) -> Array:
	var decree := port.decree()
	var run := port.live.run
	if boss != null:
		room_waves = boss.waves(rng)
		return boss.wave_rules(room_waves.size())
	if not Tiers.FIGHTING.has(type):
		room_waves = []
		return []
	var second: bool = slot["second_half"]
	room_waves = tier_waves(type, second, rng, roles, decree.wave_density() if decree != null else 1.0)
	# §8ш.3: the snitch's report - a wave more here, the last one again.
	if run.extra_waves > 0 and not room_waves.is_empty():
		room_waves.append((room_waves[-1] as Array).duplicate(true))
		run.extra_waves -= 1
		# §8яв.1: its copy keeps one inspector a room.
		if not def.base: Workforce.one_inspector(room_waves)
	# Rules §8а.2: the next wave of the horde comes at half of the one before;
	# §8в.15: the others at `tier/wave_next_share` of it killed.
	return TierPlan.wave_rules(type, room_waves.size())


## The room's waves from its table by `rules`: their timeout and their ways in (a boss's room's by its BossRoom).
func _room_wave_defs(type: StringName, rules: Array, boss: BossRoom) -> Array[WaveDef]:
	var waves := _make_waves(room_waves, rules)
	var by_ways_in := boss == null or boss.by_ways_in
	for wave in waves:
		# Rules §8в.15: the next wave no later than `tier/wave_timeout` after this one came.
		if Tiers.FIGHTING.has(type) or (boss != null and boss.timed):
			wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# The boss at her arena's spawn point; the rest by the room's ways in (a stand-in's horde too).
		_enter_by(wave, type, by_ways_in)
	return waves


## The room's info as room_started tells it (the director's room_info(), the run's log); its soft start entered.
func _told_room(slot: Dictionary, pick: Dictionary, decree_id: StringName, layout: RoomLayout, wave_count: int) -> RoomInfo:
	var run := port.live.run
	var type: StringName = slot["type"]
	var is_fight := wave_count > 0
	var told := _room_of(type, layout, is_fight, wave_count)
	# §8а.8: only the place is borrowed from a neighbour's pool; the enemies, rewards, scrap go by the chosen path.
	told.place_path = pick["path"]
	told.template = pick["template"]
	told.mirrored = pick["mirrored"]
	told.second_half = slot["second_half"]
	# §8як.17: its number among the tier's fighting rooms (0 a rest, the boss); §8ят: a soft one.
	told.ordinal = fighting_ordinal()
	told.soft = TierPlan.SOFT_START.enter(run, told.ordinal, port.player_health().hp if port.player_health() != null else -1.0)
	# §8ям: its decree's id, &"" none.
	told.decree = decree_id if port.decree() != null else &""
	# Rules §8а.16: the next room's type is known (a fork chooses its place, not
	# its type); with §8б a fork's path may change it (§8б.18): not said there.
	told.next_type = &"" if slot["fork_after"] and port.rewards_on() else port.scene.plan().type_of(run.room + 1)
	_music_marks(told, slot)
	return told


## A room of the tier's plan as the run tells it: its place in the tier (rules §8с.1: the tier - 1, 2 the workshops -
## and how many the run may go through), its kind and waves, its path; the template its layout's, not mirrored.
func _room_of(type: StringName, layout: RoomLayout, is_fight: bool, wave_count: int) -> RoomInfo:
	var run := port.live.run
	var plan := port.scene.plan()
	var told := RoomInfo.new()
	told.level = run.level
	told.room = run.room
	told.rooms = plan.size()
	told.levels = maxi(run.level, port.last_tier())
	told.fight = is_fight
	told.kind = Tiers.FIGHT if is_fight else Tiers.REST
	told.layout = layout.id
	told.waves = wave_count
	told.type = type
	told.path = run.path
	told.place_path = run.path
	told.template = layout.id
	told.tier_room = run.room
	told.tier_rooms = plan.size()
	told.next_type = plan.type_of(run.room + 1)
	return told


## The room's fight begins: its waves at once, or a boss's room's own start (its entrance first); then the boss's
## room's word on it (BossRoom.on_begun).
func _begin_fight(layout: RoomLayout, waves: Array[WaveDef], boss: BossRoom) -> void:
	var run := port.live.run
	port.to_state(State.FIGHT)
	room_started.emit(_info.copy())
	var took := boss != null and boss.begin(waves)
	if not took:
		# §8ш.3: the snitch's word - the elites to come with no shield.
		port.scene.waves().bare_elites = run.bare_elites
		# §8ц.3: the house's guard of the run.
		port.scene.waves().house_guard = port.house_guard()
		port.scene.waves().start(waves, port.scene.arena(), port.scene.hero(), run.rng(RunState.STREAM_SPAWNS))
		# §8т.2: the fused there from the first wave, at their spots.
		_place_fused(layout)
		# §8ям: the decree, its room built and its first wave on the way.
		port.begin_decree()
	if boss != null:
		boss.on_begun(took)


## A room with no fight: cleared at once - an event's room starts its event, a rest its rest.
func _begin_quiet(type: StringName, layout: RoomLayout) -> void:
	port.scene.waves().stop()
	port.to_state(State.CLEARED)
	if type == Tiers.EVENT and port.event_id() != &"":  # §8ш.7: known as told (drawn with its room, §8яр.1).
		_info.event = port.event_id()
	room_started.emit(_info.copy())
	if type == Tiers.EVENT:
		event_room_reached.emit(layout)
	else:
		_tier_rest()


## §8яэ.3 («Сверхурочные»): the cleared room fights again - its
## doors shut, every wave of its table (room_waves) once more by the room's
## rules; cleared again, it pays its reward again (end_room).
func restart_waves() -> void:
	var run := port.live.run
	var arena := port.scene.arena()
	if port.live.state != State.CLEARED or room_waves.is_empty() or run == null or port.scene.plan() == null:
		return
	var type := port.room_type()
	var waves := _make_waves(room_waves, TierPlan.wave_rules(type, room_waves.size()))
	for wave in waves:
		wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# As the room's own waves came - by its ways in (a fighting room's).
		_enter_by(wave, type, type != Tiers.BOSS)
	for door in arena.get_doors():
		door.close()
	port.to_state(State.FIGHT)
	port.scene.waves().start(waves, arena, port.scene.hero(), run.rng(RunState.STREAM_SPAWNS))


## How a tier room's `wave` comes in (its first time and «Сверхурочные»'s again): by the
## room's ways in with `from_world` (§8д A4), else its marks; §8а.6: in the vents out of
## ambush, nearer the hero; the tier's ambush rooms of the 1-2 nearest ways.
func _enter_by(wave: WaveDef, type: StringName, from_world: bool) -> void:
	wave.from_world = from_world
	wave.ambush = port.live.run.path == Tiers.VENT or TIER_WAVE.is_ambush(type)
	wave.ambush_ways = TIER_WAVE.ambush_ways() if TIER_WAVE.is_ambush(type) else 0


## A constant of RoomTemplates by name (the rest room), `fallback` while it is not there.
static func _template_const(name: StringName, fallback: StringName) -> StringName:
	var templates := load("res://rooms/room_templates.gd") as GDScript
	var constants := templates.get_script_constant_map() if templates != null else {}
	return StringName(str(constants[name])) if constants.has(name) else fallback


## §8яю.2: a full alarm's decrees over the plan's own - as a tier begins; tier 1's at the shelter's door, where the
## run's alarms are fixed.
func add_alarm_decrees() -> void:
	var plan := port.scene.plan()
	if plan != null and port.live.run != null:
		plan.add_decrees(port.live.run.run_seed, ALARM.decrees(port.live.run), port.live.run.path)


## Rules §8с.1-2: on to tier `tier` - its plan (TierPlan.build: tier 2's 8-9
## rooms, its fork), its places counted anew (the same forms, other places) and
## its augmentations (aug/per_tier: «the first elites of the tier»), its first
## path drawn by the seed, its numbers (Tiers.apply_numbers); its stairs first
## (room 0) - or its boss's room with `at_boss` (run/start_at_boss).
func enter_tier(tier: int, at_boss: bool = false) -> void:
	var run := port.live.run
	var drum := port.scene.drum()
	if run == null:
		return
	run.level = tier
	# §8н.6: the tier's art asked of the threads, the tiers' before let go - and with it their enemies' warm-ups.
	PropPreload.enter(tier)
	EnemyWarmup.forget()
	if port.scene.house() != null:
		port.scene.house().tier_now = tier
	port.scene.set_plan(TierPlan.build(run.run_seed, tier))
	run.tier_used = {}
	run.augments_taken = 0
	# §8ш.3: the off-shift's fists last to the tier's end.
	if run.punch_tier > 0.0:
		run.punch_tier = 0.0
		port.apply_reward_modifiers()
	port.draw_tier_paths(tier)
	# §8ям.1: the tier's decrees with its plan and first path.
	port.scene.plan().lay_decrees(run.run_seed, run.path, run.decrees_had)
	add_alarm_decrees()
	port.clear_forks()
	Tiers.apply_numbers(tier)
	# §8яю.2: the growth of the tier left goes with it; this one's rooms lay their own.
	ALARM.clear()
	# §8яа.5: the tier's floor - raised to as it begins.
	if drum != null:
		drum.raise_floor_to(PsychosisLoop.tuned(StringName("psychosis/floor_t%d" % clampi(tier, 1, 5))))
	# §8яяг.10: the boss behind him gives the run's chamber its next level, with no choice.
	var grown := drum != null and drum.drum.open_levels(Tiers.def(tier).drum_level)
	if grown:
		Events.drum_changed.emit()
	if at_boss:
		run.room = boss_room()
		enter_room(true)
		return
	_start_stairs()
	if grown:
		_say_chamber_grown()


## The stairs' card - on the open floor before the turnstiles' gate, on
## the hero's way from the way in, out of E's reach of the way up.
const STAIRS_CARD := Vector2(1.5, 1.2)


## Rules §8с.2: the stairs between the tiers (Stairway) - room 0 of tier 2, no
## fight; a rest as the one in the middle of the tier (§8м: «Перестановка»,
## «Перемена»; psychosis by `psychosis/stairs_relief`) healing t2/stair_heal (§8с.12) and the rest's
## tier/rest_heal (the doctor's «Отдых»); the way up shut,
## E at it (BasementExit, as the shelter's) - to tier 2's room 1.
func _start_stairs() -> void:
	var run := port.live.run
	var arena := port.scene.arena()
	var hero := port.scene.hero()
	var waves := port.scene.waves()
	var drum := port.scene.drum()
	port.end_decree()
	port.drop_resident()
	if waves != null:
		waves.stop()
	port.live.get_tree().paused = false
	port.drop_rewards()
	port.drop_upgrades()
	port.drop_augments()
	port.drop_pickups()
	run.room = 0
	_refill_armor_told()
	PropPreload.collect()
	# §8яг.2: the first arrival on the tier opens it in the shelter («доступно: ярус N»).
	MetaPerks.open_tier(run.level)
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	layout.path = run.path
	layout.dress_seed = hash([run.run_seed, run.level, run.room, &"neon"])
	arena.build(layout)
	port.announce_intruder()
	if hero.has_method(&"teleport"):
		hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()
	room_waves = []
	_info = _room_of(Tiers.STAIRWAY, layout, false, 0)
	_info.room = 0
	_info.tier_room = 0
	_info.template = RoomTemplates.STAIRWAY
	_info.next_type = port.scene.plan().type_of(1)
	Events.tier_room_started.emit(_info.copy())
	port.to_state(State.CLEARED)
	room_started.emit(_info.copy())
	_warm_on_stairs.call_deferred()
	run.rests_taken += 1
	var taken := drum.relieve_rest(PsychosisLoop.tuned(&"psychosis/stairs_relief")) if drum != null else 0.0
	_rest_caption(heal_told(Tiers.knob("stair_heal", run.level) + TierPlan.tuned(&"tier/rest_heal")), taken)
	# §8с.14: the card after a boss (STAIRS_CARD), the style's rung, the way up shut - the director's.
	stairs_reached.emit()
	port.update_drum()


## The number of the room in progress among the fighting rooms of its tier
## (from 1; 0 for a rest or a boss): §8с.12's every second.
func fighting_ordinal() -> int:
	var run := port.live.run
	var plan := port.scene.plan()
	if run == null or plan == null or not Tiers.FIGHTING.has(port.room_type()):
		return 0
	var count := 0
	for index in mini(run.room, plan.size()):
		if Tiers.FIGHTING.has(plan.rooms[index]["type"]):
			count += 1
	return count


## Rules §8с.12: a point of the floor for a thing to lie at - off the belts and
## the presses' plates (no free point): `at` itself when it is off them, else
## the nearest point round it that is free floor and off them.
func off_machines(at: Vector3) -> Vector3:
	var arena := port.scene.arena()
	var layout := arena.layout if arena != null else null
	if layout == null or (layout.belts.is_empty() and layout.presses.is_empty()):
		return at
	var local := arena.to_local(at)
	var flat := Vector2(local.x, local.z)
	if not layout.on_machine(flat, MACHINE_CLEAR):
		return at
	for ring in range(1, 16):
		for step in 16:
			var angle := TAU * float(step) / 16.0
			var tried := flat + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(tried, MACHINE_CLEAR) and not layout.on_machine(tried, MACHINE_CLEAR):
				return arena.to_global(Vector3(tried.x, at.y, tried.y))
	return at


## §8т.4 with §8яв.2-2в: tier 2's roles of a
## fighting room of `type` (not the vents'), as it begins - {type, ordinal,
## assigned, fixers, fused, fused_spots, second_half}. The guarantee's roles first
## (Workforce.assign: the run's unmet ones this room must bring, by the
## fighting rooms of tier 2 left before the Brigade on the worst path still
## possible); then §8яв.2б.1's fixers and fused (mix_roles).
func workshop_roles(type: StringName, layout: RoomLayout, _rng: RandomNumberGenerator, second_half: bool = false) -> Dictionary:
	var run := port.live.run
	var ordinal := fighting_ordinal()
	var left := Workforce.rooms_left(port.scene.plan(), run.room, run.path, run.vent_offer)
	var machine_spots := Workshops.fused_spots(layout, 1, run.rng(RunState.STREAM_TIER + 11))
	var assigned := Workforce.assign(run.met_roles, ordinal, left, not machine_spots.is_empty())
	return mix_roles(type, layout, ordinal, left, assigned, not machine_spots.is_empty(), second_half)


## §8яв.2б.1 with §8як.9 (the fused the
## workshops' healer): the fixers and the fused of a fighting room of tier 2 -
## the met fused in every room, one (in the second half t2/fused_late 2), at a
## machine's spot (Workshops.fused_spots) or else at a wall (Workforce.wall_spots,
## the nearest the room's middle), apart; the met fixers t2/fixers_met; the
## guarantee's one of each (`assigned`) sure. Under t2/red_max: the guarantee's,
## the presses, the fused, the fixers - cut from the end. The guarantee's fused
## with neither spot in the last room before the Brigade on any free floor (§8т.2).
func mix_roles(type: StringName, layout: RoomLayout, ordinal: int, left: int, assigned: Array[StringName], _spot_here: bool, second_half: bool) -> Dictionary:
	var run := port.live.run
	var sure_fixers := 1 if assigned.has(Roles.FIXER) else 0
	var sure_fused := 1 if assigned.has(Roles.FUSED) else 0
	var fused := sure_fused
	if sure_fused == 0 and run.met_roles.has(Roles.FUSED):
		fused = maxi(roundi(Tiers.tuned(&"t2/fused_late")), 1) if second_half else 1
	var fixers := sure_fixers
	if run.met_roles.has(Roles.FIXER) or sure_fixers > 0:
		fixers = maxi(roundi(Tiers.tuned(&"t2/fixers_met")), sure_fixers)
	var red := maxi(roundi(Tiers.knob("red_max", run.level)) - sure_fixers - sure_fused - layout.presses.size(), 0)
	var more_fused := mini(fused - sure_fused, red)
	red -= more_fused
	var more_fixers := mini(fixers - sure_fixers, red)
	fused = sure_fused + more_fused
	fixers = sure_fixers + more_fixers
	var spots := Workshops.fused_spots(layout, fused, run.rng(RunState.STREAM_TIER + 10))
	if spots.size() < fused:
		for at in Workforce.wall_spots(layout, (fused - spots.size()) * 4, run.rng(RunState.STREAM_TIER + 12)):
			if spots.size() >= fused:
				break
			var apart := true
			for taken in spots:
				apart = apart and taken.distance_to(at) >= Workshops.FUSED_APART
			if apart:
				spots.append(at)
	if spots.size() < sure_fused and left <= 1:
		spots.append_array(Workforce.floor_spots(layout, sure_fused - spots.size(), run.rng(RunState.STREAM_TIER + 13)))
	return {"type": type, "ordinal": ordinal, "assigned": assigned, "fixers": fixers, "fused": spots.size(), "fused_spots": spots, "second_half": second_half}


## The waves of a fighting room of `type` of the tier: its elite (§8яв.2в: on
## tier 2 of a met role only; the vents' of tier 1's), the late specials, the
## table (TierPlan.waves_of); on tier 2 but the vents with its workers and the
## roles of `roles` (workshop_roles) - the director's and the tests' (the
## guarantee's 500 seeds) one way. `density`: the room's decree's
## (Decree.wave_density), times tier 2's late one; its compose() last, after §8ян.9's cut (§8ям.12а).
func tier_waves(type: StringName, second: bool, rng: RandomNumberGenerator, roles: Dictionary, density: float = 1.0) -> Array:
	var decree := port.decree()
	var run := port.live.run
	var plan := port.scene.plan()
	_crowd = false
	# §8ях: the chief's room - his one wave, no decree's.
	if ChiefRoom.is_chief(plan.rooms[run.room - 1]):
		return ChiefRoom.waves()
	var workers := not roles.is_empty()
	var elite_role := Workforce.elite_role(second, run.met_roles, rng, type == Tiers.ELITE) if workers else TierPlan.elite_role(second, rng, mini(run.level, 1))
	# §8в.15: 1-2 kamikazes or jumpers in the last wave, drawn only with the knob on.
	var specials := TierPlan.late_specials(type, second, rng)
	# §8ж.3: the brute from the first fight on; the ramp (tier 2's late step with it off), the full elite, the ambush.
	# wave/count_scale above 1 (the tier's growth, ALARM) - more in creeps' places; below 1 the cut at the end.
	var scale := ALARM.count_scale(run, fighting_ordinal(), plan.added_decrees())
	var rows := TierPlan.waves_of(type, second or TIER_WAVE.full_elite(type), true, run.path, elite_role, specials, run.level, TIER_WAVE.density(plan, fighting_ordinal(), late_density()) * density * maxf(scale, 1.0))
	if TIER_WAVE.is_ambush(type):
		rows = TIER_WAVE.ambush(rows, run.level)
	# Rules §8як.17: the rare roles by their shares of the tier's fighting rooms (a
	# stream of their own: the room's other draws as they were); on tier 2's
	# workshops none - §8яв.2б.1's mix (the inspector one a wave by its rule, Workforce.compose_mix).
	if not workers:
		rows = TierPlan.role_shares(rows, fighting_ordinal(), second, run.rng(RunState.STREAM_TIER + 14))
	# §8ят: tier 1's soft room - the brute's, the jumper's and the kamikaze's places creeps (the count the same).
	if TierPlan.SOFT_START.covers(run.level, fighting_ordinal()):
		rows = TierPlan.SOFT_START.creeps_only(rows)
	if workers:
		rows = _with_workshop_roles(rows, roles)
	# §8ян.9: wave/count_scale of each wave, off its mass, by the room's own draw.
	var thin := RandomNumberGenerator.new()
	thin.seed = hash([run.run_seed, run.level, run.room, &"count_scale"])
	rows = WAVE_THINNING.apply(rows, scale, thin)
	# §8ям.12а: the room's decree's own waves in place of the room's as the cut left them (Тяжёлое решение's
	# heavies counted by the wave after the cut).
	if decree != null:
		rows = decree.compose(rows, run.level)
	return rows


## §8ял.6: the
## waves of a fighting room of tier 2 after the tier's first rest (the middle
## one: room 0's stairs are no room of the plan) t2/late_density times larger
## (TierPlan.waves_of); 1 elsewhere - tier 1, before that rest.
func late_density() -> float:
	var run := port.live.run
	var plan := port.scene.plan()
	if run == null or plan == null or Tiers.def(run.level).base:
		return 1.0
	for index in mini(run.room - 1, plan.size()):
		if plan.rooms[index]["type"] == Tiers.REST:
			return Tiers.def(run.level).knob("late_density")
	return 1.0


## §8т.4 with §8яв.2-2в: the waves of `rows` with the workshops' roles of
## `roles` (workshop_roles): tier 2's workers (Workforce.compose - the swap,
## the inspector's slot, the new roles not assigned shock-workers, the assigned
## put in), the fixers in the second wave (the first of one); the run has met
## them all now (the fused too).
func _with_workshop_roles(rows: Array, roles: Dictionary) -> Array:
	var run := port.live.run
	var arena := port.scene.arena()
	var assigned: Array[StringName] = roles.get("assigned", [] as Array[StringName])
	var fixers := int(roles.get("fixers", 0))
	# §8яв.2б.1: the fixers and the fused in shock-workers' places, the share after.
	rows = Workforce.compose_mix(rows, int(roles.get("ordinal", 1)), run.met_roles, assigned, fixers, int(roles.get("fused", 0)))
	# §8ях.3: tier 3's roles - but «Пневмопочта», its tier 2's workers; tier 4's (TierForce).
	var composer := TierForce.compose_room(rows, run.level, run.path, int(roles.get("ordinal", 1)), bool(roles.get("second_half", false)), arena.layout if arena != null else null, port.decree() != null)
	_crowd = composer != null and composer.crowded
	for role: StringName in Workforce.roles_of(rows):
		if Roles.of_tier(2).has(role):
			run.met_roles[role] = true
	if int(roles.get("fused", 0)) > 0:
		run.met_roles[Roles.FUSED] = true
	return rows


## §13.11: the room's music in its info - `music` its tier's fight
## track, a crowded room's its own (MusicVariants.enter), `music_at` the second its
## fight begins it at (MusicEntry; -1 a boss's, the chief's, a room with no fight),
## `crowd` a crowded room (its waves composed as the typists' or the dense
## room, «Аврал» - MusicVariants.crowded), `chief` «Начальник отдела»'s (ChiefRoom).
func _music_marks(told: RoomInfo, slot: Dictionary) -> void:
	told.chief = ChiefRoom.is_chief(slot)
	told.crowd = told.fight and MusicVariants.crowded(_crowd and Tiers.FIGHTING.has(told.type), told.decree)
	told.music = MusicVariants.enter(port.live.run, told.crowd)
	told.music_at = MusicEntry.enter(told.music) if told.fight and told.type != Tiers.BOSS and not told.chief else -1.0


## §8т.2: the room's fused at their spots (RoomLayout.fused_spots), facing its
## middle - in the room's count from its first wave (WaveDirector.adopt).
func _place_fused(layout: RoomLayout) -> void:
	var arena := port.scene.arena()
	var waves := port.scene.waves()
	# §8ях.3: the fused stand by tier 2's machines (TierDef.machines) - tier 3 («Учреждение») has no
	# enemies of tiers 1-2, nor tier 4.
	if not Tiers.def(port.live.run.level).machines or layout.fused_spots.is_empty() or not port.scene.enemy_scenes.has(Roles.FUSED):
		return
	var parent: Node = waves.spawn_parent if waves.spawn_parent != null else waves
	for spot in layout.fused_spots:
		var fused := port.scene.enemy_scenes[Roles.FUSED].instantiate() as Node3D
		if fused == null:
			continue
		var at := arena.to_global(Vector3(spot.x, 0.0, spot.y))
		fused.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		if fused.has_method(&"setup"):
			fused.call(&"setup", port.scene.hero(), arena.nav)
		parent.add_child(fused)
		if fused.has_method(&"face"):
			fused.call(&"face", (Vector3.ZERO - Vector3(spot.x, 0.0, spot.y)).normalized())
		waves.adopt(fused)


## A rest of the tier (rules §8а.2): psychosis taken off, `tier/rest_heal`, the door open.
func _tier_rest() -> void:
	var drum := port.scene.drum()
	port.live.run.rests_taken += 1
	# Rules §8яа.3, §8яа.5: any rest takes psychosis off (the one before the boss too).
	var taken := drum.relieve_rest(PsychosisLoop.tuned(&"psychosis/rest_relief")) if drum != null else 0.0
	_rest_caption(heal_told(TierPlan.tuned(&"tier/rest_heal")), taken)
	port.open_doors()
