## The run's rooms: a room's start and its waves (a tier's rooms, the stairs between tiers, the rests), its clear and heal.
## RunDirector's part (RunContext.rooms): the room's info and waves its own; the run's state the director's (`d.`).
extends Node

const CAPTION_REST := &"RUN_CAPTION_REST"
## §8с.13: the rest's caption with the health healed, with both, with nothing.
const CAPTION_REST_HEAL := &"RUN_CAPTION_REST_HEAL"
const CAPTION_REST_BOTH := &"RUN_CAPTION_REST_BOTH"
const CAPTION_REST_PLAIN := &"RUN_CAPTION_REST_PLAIN"
const CAPTION_ARMOR := &"RUN_CAPTION_ARMOR"
const WAVE_THINNING := preload("res://run/wave_thinning.gd")
## Task 68.2: the tier's wave - the ramp, the ambush, the full elite.
const TIER_WAVE := preload("res://run/tier_wave.gd")
## Task 78.2-78.3: the house grows with the stage of the opening.
const HOUSE_STAGE := preload("res://run/house_stage.gd")
## Task 58: «Сцепка»'s look, warmed with the room (engineering §7).
const COUPLING_LOOK := preload("res://drum/coupling_look.gd")
## Task 77.6c: tier 3's «Пневмопочта» rooms take the post's things.
const POSTAL_ROOMS := preload("res://rooms/postal_rooms.gd")
## The boss's room's kind (_hall_of); NONE any other room's.
enum Hall { NONE, BOSS, ROOF, KADROVIK, BRIGADE, STAND_IN }

var d: RunDirector
var ctx: RunContext
## Task 62.3: the rest's refill made the hero's armour fuller (the rest's caption says it).
var _armor_filled: bool = false
## §13.11 (task 76.2): the room's waves were composed as a crowded one of tier 3
## (TierComposer.crowded: the typists' or the dense room) - its music's and TypistGate's cap (WaveDirector.crowded).
var _crowd: bool = false
## The room in progress as room_started told it (RunDirector.room_info(), the run's log): its type, place,
## waves, marks. A room the rooms part does not start sets it whole (set_info), a part adds its mark (mark).
var _info: Dictionary = {}
## The waves of the room in progress as the tier's plan made them: each a list of {role, elite}. Empty in a rest room.
var room_waves: Array = []


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "RoomsPart"
	TIER_WAVE.register()
	HOUSE_STAGE.register()


## The room in progress's info as it is (RunDirector.room_info() hands out a copy).
func info() -> Dictionary:
	return _info


## A room this part does not start (the shelter, the hall, an easter's room, the Host's studio): `whole` its info.
func set_info(whole: Dictionary) -> void:
	_info = whole


## The room in progress's `key` told as `value` (its decree, its event, its stray's board).
func mark(key: String, value: Variant) -> void:
	_info[key] = value


## A room with no waves of the tier's (an easter's).
func drop_waves() -> void:
	room_waves = []


## The number of the boss's room in the run's tier (its last).
func boss_room() -> int:
	for room in range(1, d.run.tier.size() + 1):
		if d.run.tier.type_of(room) == Tiers.BOSS:
			return room
	return d.run.tier.size()


## Elites of the tier the player has not killed yet (the module screen's number): alive in the room
## now, and one in every elite room ahead. A dead elite, one that has just dropped its module too, is
## not counted.
func elites_ahead() -> int:
	if d.run == null or d.run.tier == null:
		return 0
	var count := 0
	for enemy in ctx.waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	for room in range(d.run.room + 1, d.run.tier.size() + 1):
		if d.run.tier.type_of(room) == Tiers.ELITE:
			count += 1
	return count


## The room starting now is a rest: the tier's rest or the one before the boss.
func _rest_room() -> bool:
	return [Tiers.REST, Tiers.REST_BOSS].has(d.room_type())


func enter_room(fight: bool) -> void:
	# Rules §8м.2 with task 59.6 (the author: «наверное надо восстанавливать только
	# в комнатах отдыха»): «Броня» full as a rest starts (the tier's, the one before
	# the boss; the stairs, _start_stairs) - no more in a fight, an event, the boss's.
	if _rest_room():
		_refill_armor_told()
	if fight:
		# Rules §8н.6 (task 19): the kinds of enemy built once, before the fight.
		warm_enemies.call_deferred()
	# §8н.6: what the loader's threads have finished, held (PropPreload).
	PropPreload.collect()
	# Task 78.3: the house's growth by the stage - laid before the room's enemies come.
	HOUSE_STAGE.enter(d.run.level, fighting_ordinal())
	_start_tier_room()


## Rules §8н.6: one of each kind of the run's enemies (the boss has her own
## room's build) and the phantoms, under the floor where the hero stands - the
## first of a kind no more half a second of a fight (EnemyWarmup).
func warm_enemies() -> void:
	if not d.is_inside_tree() or ctx.hero == null or not ctx.hero.is_inside_tree():
		return
	EnemyWarmup.warm(d, warm_scenes(), ctx.hero.global_position)
	# Task 35.8 (engineering §7): the finds' materials and models, once a game.
	FindLook.warm(d, ctx.hero.global_position)
	# Task 47: the water and the steam (the keys' trail the same kind), once a game.
	WaterPuddle.warm(d, ctx.hero.global_position)
	# Task 58: the trophies' «Сцепка» chain, «Горячий цех» billet, «Таран-привод»'s wet floor, once a game.
	COUPLING_LOOK.warm(d, ctx.hero.global_position)
	HotBillet.warm(d, ctx.hero.global_position)
	WetFloor.warm(d, ctx.hero.global_position)
	# Task 101: the Kadrovik's trophies' plate and sheets, once a game.
	Trophies.warm(d, ctx.hero.global_position)


## Every kind of enemy a fight warms (EnemyWarmup), the phantoms too.
func warm_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for role: StringName in ctx.enemy_scenes:
		# The bosses have their rooms' builds (the Brigade's workers are brutes, warmed).
		if role != RunDirector.BOSS and role != Brigade.ROLE:
			scenes.append(ctx.enemy_scenes[role])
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
			var scene: PackedScene = ctx.enemy_scenes.get(role)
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
		if without != null and ctx.enemy_scenes.has(without):
			wave.next_without.append(ctx.enemy_scenes[without])
		waves.append(wave)
	return waves


## Rules §8с.13 (the critic's play-review): the rest's caption says what it
## did - «ОТДЫХ: здоровье +N, психоз −N», a part of none left out, «ОТДЫХ» alone
## when it did nothing.
func _rest_caption(healed: float, taken: float) -> void:
	var health := roundi(healed)
	var psychosis := roundi(taken)
	var text := Strings.of(CAPTION_REST_PLAIN)
	if health > 0 and psychosis > 0:
		text = Strings.of(CAPTION_REST_BOTH) % [health, psychosis]
	elif health > 0:
		text = Strings.of(CAPTION_REST_HEAL) % health
	elif psychosis > 0:
		text = Strings.of(CAPTION_REST) % psychosis
	Events.caption_requested.emit(text, Events.CAPTION_INFO)
	# Task 62.3: «БРОНЯ ПОЛНАЯ» after it when the rest filled the hero's armour.
	if _armor_filled:
		_armor_filled = false
		var armor := Strings.of(CAPTION_ARMOR)
		d.get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(func() -> void: Events.caption_requested.emit(armor, Events.CAPTION_INFO))


## Task 62.3 (§8яц.9): the hero's armour full at a rest and on the stairs; whether it
## grew is kept for the rest's caption.
func _refill_armor_told() -> void:
	var hero := ctx.hero
	var before := float(hero.call(&"armor")) if is_instance_valid(hero) and hero.has_method(&"armor") else 0.0
	ctx.fight.refill_armor()
	_armor_filled = is_instance_valid(hero) and hero.has_method(&"armor") and float(hero.call(&"armor")) > before + 0.001


## heal(`amount`) and the health he really got.
func heal_told(amount: float) -> float:
	var health := ctx.fight.player_health()
	var before := health.hp if health != null else 0.0
	heal(amount)
	return maxf((health.hp if health != null else 0.0) - before, 0.0)


func end_room() -> void:
	if d.state != RunDirector.State.FIGHT:
		return
	# Rules §8ям (task 31): a decree that holds the room lets it go itself
	# (decree_released); the others hear the fight is over.
	if is_instance_valid(ctx.decrees.decree) and ctx.decrees.decree.is_begun():
		if ctx.decrees.decree.holds_clear():
			return
		ctx.decrees.decree.cleared()
	d.set_state(RunDirector.State.CLEARED)
	# Rules §8ы.4-5: the autosave after a room cleared - the run's mark, what it has done.
	ctx.endings.mark_run(ctx.doors.rooms_before_tier + d.run.room)
	heal(d.tuned(&"room/heal"))
	# The boss falls down the chute (Events.boss_fell); its stand-in is won by clearing.
	if d.room_type() == Tiers.BOSS:
		ctx.bosses.win_tier()
		return
	# §8ш.3: the foreman's competition won.
	if d.room_type() == Tiers.EVENT:
		if ctx.events.foreman_fight:
			ctx.events.foreman_prize()
		else:
			d.open_doors()
		return
	if d.rewards_on():
		ctx.rewards.tier_room_rewards()
	else:
		ctx.rewards.offer_rewards()
	# Rules §8ч (task 21): the fused switched off here - their card; a note.
	_open_fused_cards()
	ctx.talks.maybe_drop_note()
	d.open_doors()


## Gives the player `amount` of health back and tells what he really got.
func heal(amount: float) -> void:
	var health := ctx.fight.player_health()
	if amount <= 0.0 or health == null or health.is_dead():
		return
	var before := health.hp
	health.heal(amount)
	if health.hp > before:
		Events.player_healed.emit(health.hp - before)


## Rules §8б.19 (47.4): the room in progress comes before a fork whose doors are
## spread over its walls - the tier's forks take turns (RoomTemplates.DOOR_SPREAD),
## the first of them by the run's seed and the tier.
func fork_spread() -> bool:
	var rooms: Array = d.run.tier.rooms
	if d.run.room < 1 or d.run.room > rooms.size() or not bool(rooms[d.run.room - 1].get("fork_after", false)):
		return false
	var ordinal := 0
	for index in d.run.room - 1:
		if bool(rooms[index].get("fork_after", false)):
			ordinal += 1
	return RoomTemplates.DOOR_SPREAD.spread_at(ordinal, absi(hash([d.run.run_seed, d.run.level, &"fork_spread"])) % 2)


## A room of the tier begins: the room before cleared away, its decree, its place picked, laid and built,
## its waves made, its info told - then its fight or its quiet.
func _start_tier_room() -> void:
	_clear_room_before()
	var slot: Dictionary = d.run.tier.rooms[d.run.room - 1]
	var type: StringName = slot["type"]
	var rng := d.run.rng(RunDirector.STREAM_TIER)
	var def := Tiers.def(d.run.level)
	var decree_id := _start_decree(slot, type)
	var pick := _pick_place(type, rng, def, _decree_places(slot))
	var met_before := _meet_boss() if type == Tiers.BOSS and def.base else true
	var layout := _lay_out(slot, pick, def)
	var roles := _room_roles(slot, type, layout, def)
	_build_room(layout, def)
	var hall := _hall_of(type, def)
	var waves := _room_wave_defs(type, _table_waves(slot, type, rng, def, roles, hall), hall)
	ctx.waves.crowded = _crowd and Tiers.FIGHTING.has(type)
	_info = _told_room(slot, pick, decree_id, layout, waves.size())
	ctx.purchases.reseed_loot()
	Events.tier_room_started.emit(_info.duplicate())
	if not waves.is_empty():
		_begin_fight(layout, waves, hall, met_before)
	else:
		_begin_quiet(type, layout)
	ctx.fight.update_drum()


## What the room before left lying is gone with it.
func _clear_room_before() -> void:
	ctx.rewards.drop_rewards()
	ctx.events.drop_resident()
	ctx.rewards.drop_upgrades()
	ctx.rewards.drop_augments()
	ctx.rewards.new_room()


## Rules §8ям (task 31): the room's decree (the plan's, or F1's) made, the room before's ended; its id, &"" none.
func _start_decree(slot: Dictionary, type: StringName) -> StringName:
	ctx.decrees.end_decree()
	var decree_id := ctx.decrees.decree_for(slot, type)
	ctx.decrees.make_decree(decree_id)
	return decree_id


## Rules §8ям: the places the room is picked from - the decree's own (Капремонт, Уплотнение) before the
## path's; S8: the chief's wide rooms; none (the path's pool) else.
func _decree_places(slot: Dictionary) -> Array[StringName]:
	if ctx.decrees.decree != null:
		return ctx.decrees.decree.templates(d.run.path, d.run.tier.number)
	return ChiefRoom.places() if ChiefRoom.is_chief(slot) else ([] as Array[StringName])


## The room's place {template, mirrored, path}: a fighting room's from the path's pool (marked used), an
## event's, a boss's, a rest's.
func _pick_place(type: StringName, rng: RandomNumberGenerator, def: TierDef, decree_places: Array[StringName]) -> Dictionary:
	var pick := {"template": RoomTemplates.TIER_REST, "mirrored": false, "path": d.run.path}
	if Tiers.FIGHTING.has(type):
		# Rules §8с.13 (the lead after f3c37c7): a room with no machines (the sewing
		# hall) only on an even fighting place - the odd ones keep their machines.
		var machines := not def.base and Workshops.machine_room(fighting_ordinal())
		var drawn := TierPlan.pick_room(d.run.path, d.run.tier_used, rng, d.run.tier.number, machines, decree_places)
		if String(drawn["template"]) != "":
			pick = drawn
		d.run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
	elif type == Tiers.EVENT:  # §8яп.2 (35.3): its own small room, no fight's place (§8ш.3 was the skirmish's).
		pick["template"] = ctx.events.event_room()
	elif type == Tiers.BOSS and not def.base:
		pick["template"] = _upper_boss_template()
	elif type == Tiers.BOSS:
		pick["template"] = _template_const(&"TIER_BOSS", RoomTemplates.TIER_REST)
	else:
		# Rules §8с.4: tier 2's rests are the rest room set as the workshops; task 71
		# S11: tier 3's as the institution (RoomTemplates.tier_prefix: "" on tier 1).
		pick["template"] = StringName(RoomTemplates.tier_prefix(d.run.level) + String(_template_const(&"TIER_REST", RoomTemplates.TIER_REST)))
	return pick


## Tier 1's boss's room: whether she was met before it (Rules §8о.4: the first meeting read before this
## room marks her met); §8а.12: met once, her lines stand on the install screen from then on; §7а.11: the
## fights with her counted (the record: the attempt she fell on).
func _meet_boss() -> bool:
	var met_before := MetaStore.boss_met()
	MetaStore.set_boss_met()
	MetaStore.add_boss_attempt()
	return met_before


## The room's layout from its place: task 13 (§8д.3-4, R-68) its assemblies by the run's picks and the
## room's seed, its ways on, the post's things, its neon by the run's path and seed (§8д.12).
func _lay_out(slot: Dictionary, pick: Dictionary, def: TierDef) -> RoomLayout:
	var layout := RoomTemplates.make(pick["template"], pick["mirrored"], d.run.assembly_picks, hash([d.run.run_seed, d.run.level, d.run.room, &"assemblies"]), fork_spread())
	EventRoom.ways_on(layout, bool(slot["fork_after"]))  # §8яр.1 (39.5): a second way on only before a fork.
	# Tier 3's «Пневмопочта» alone (TierDef.postal): tier 4's «Изнанка» walks the same t2_* forms without the post.
	if def.postal: POSTAL_ROOMS.lay(layout)
	layout.path = d.run.path
	layout.dress_seed = hash([d.run.run_seed, d.run.level, d.run.room, &"neon"])
	return layout


## Rules §8с.5, §8с.12: tier 2's machines - a belt or a press in every second
## fighting room of the tier, in place of old hazards.
## Rules §8т.4 (task 21, idea 4): tier 2's roles of the room - which, how many
## fixers, where its fused stand (by its machines; three red sources at most). {} on tier 1, off a fight.
func _room_roles(slot: Dictionary, type: StringName, layout: RoomLayout, def: TierDef) -> Dictionary:
	if def.base or not Tiers.FIGHTING.has(type):
		return {}
	var ordinal := fighting_ordinal()
	# §8с.13: the sure pair from the second machine room on, till one is laid.
	# Task 77.6 (the author on tier 3: «станки убрать»): tier 2 alone lays machines (TierDef.machines) -
	# tier 3's «Пневмопочта» rooms (tier 2's forms, t2_*) as its own (t3_*, Workshops.lay).
	var laid := Workshops.lay(layout, ordinal, hash([d.run.run_seed, d.run.level, d.run.room, &"machines"]), ordinal >= 3 and not d.run.pair_laid) if def.machines else {}
	if laid.get("pair", false):
		d.run.pair_laid = true
	# §8яв.2г: the vents' rooms tier 1's tables (no worker); §8яэ.1 tier 3's «Пневмопочта» tier 2's, 105.4 tier 4's «Изнанка» tier 3's.
	if d.run.path == Tiers.VENT and not def.vent_roles:
		return {}
	var roles := workshop_roles(type, layout, d.run.rng(RunDirector.STREAM_TIER + 9), bool(slot["second_half"]))
	layout.fused_spots = roles["fused_spots"]
	return roles


## The room built from its layout with its decree in it, the hero at its spawn; the house told what it knows.
func _build_room(layout: RoomLayout, def: TierDef) -> void:
	# Every zone of the room before goes with it.
	for zone in d.get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	if ctx.decrees.decree != null:
		ctx.decrees.decree.layout = layout
		ctx.decrees.decree.shape(layout)
	ctx.arena.build(layout)
	if ctx.decrees.decree != null:
		ctx.arena.get_node(^"Geometry").add_child(ctx.decrees.decree)
	ctx.doors.announce_intruder()
	# §8ц.4: the house's summary as the run's first room begins.
	if d.run.room == 1 and not ctx.talks.house_told:
		ctx.talks.tell_house()
	# §8ц.8: the run reached the Brigade's hall - the boss the house will answer next.
	if ctx.house != null and def.boss == TierDef.BRIGADE and d.run.tier != null and d.run.tier.type_of(d.run.room) == Tiers.BOSS:
		ctx.house.reach(HouseMemory.BRIGADE)
	if ctx.hero.has_method(&"teleport"):
		ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()


## The boss's room's kind, Hall.NONE any other room's: the roof (§8ф), the Kadrovik's hall (§8яэ.4), her
## own arena on tier 1, tier 2's Brigade's hall (§8у.9) or its stand-in's horde with the brigadier (§8с.1).
func _hall_of(type: StringName, def: TierDef) -> Hall:
	if type != Tiers.BOSS:
		return Hall.NONE
	if d.on_roof():
		return Hall.ROOF
	if kadrovik_hall():
		return Hall.KADROVIK
	if def.base:
		return Hall.BOSS
	return Hall.BRIGADE if _brigade_on() else Hall.STAND_IN


## The room's table of waves (room_waves) by its type and hall; the rules of its next waves, [] none.
func _table_waves(slot: Dictionary, type: StringName, rng: RandomNumberGenerator, def: TierDef, roles: Dictionary, hall: Hall) -> Array:
	match hall:
		Hall.ROOF:
			# Rules §8ф.3 with §8ф.7: the horde's first wave as the roof begins; the
			# core calls the others one at a time (_roof_call_wave).
			var roof_rows := ctx.bosses.roof_waves(rng)
			room_waves = [roof_rows[0]] if not roof_rows.is_empty() else []
			return TierPlan.wave_rules(Tiers.HORDE, room_waves.size())
		Hall.BRIGADE:
			room_waves = ctx.bosses.brigade_wave()
		Hall.KADROVIK:
			room_waves = ctx.bosses.kadrovik_waves()
		Hall.STAND_IN:
			room_waves = ctx.bosses.brigade_waves(rng)
			return TierPlan.wave_rules(Tiers.HORDE, room_waves.size())
		Hall.BOSS:
			room_waves = ctx.bosses.boss_waves()
		_:
			if not Tiers.FIGHTING.has(type):
				room_waves = []
				return []
			var second: bool = slot["second_half"]
			room_waves = tier_waves(type, second, rng, roles, ctx.decrees.decree.wave_density() if ctx.decrees.decree != null else 1.0)
			# §8ш.3: the snitch's report - a wave more here, the last one again.
			if d.run.extra_waves > 0 and not room_waves.is_empty():
				room_waves.append((room_waves[-1] as Array).duplicate(true))
				d.run.extra_waves -= 1
				# §8яв.1 (the critic): its copy keeps one inspector a room.
				if not def.base: Workforce.one_inspector(room_waves)
			# Rules §8а.2: the next wave of the horde comes at half of the one before;
			# §8в.15: the others at `tier/wave_next_share` of it killed.
			return TierPlan.wave_rules(type, room_waves.size())
	return []


## The room's waves from its table by `rules`: their timeout and their ways in.
func _room_wave_defs(type: StringName, rules: Array, hall: Hall) -> Array[WaveDef]:
	var waves := _make_waves(room_waves, rules)
	var horde := hall == Hall.STAND_IN or hall == Hall.ROOF
	for wave in waves:
		# Rules §8в.15: the next wave no later than `tier/wave_timeout` after this one came.
		if Tiers.FIGHTING.has(type) or horde or hall == Hall.BRIGADE:
			wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# The boss at her arena's spawn point; the rest by the room's ways in (tier 2's stand-in's horde too).
		_enter_by(wave, type, type != Tiers.BOSS or horde)
	return waves


## The room's info as room_started tells it (RunDirector.room_info(), the run's log); its soft start entered.
func _told_room(slot: Dictionary, pick: Dictionary, decree_id: StringName, layout: RoomLayout, wave_count: int) -> Dictionary:
	var type: StringName = slot["type"]
	var second: bool = slot["second_half"]
	var is_fight := wave_count > 0
	var soft := TierPlan.SOFT_START.enter(d.run, fighting_ordinal(), ctx.fight.player_health().hp if ctx.fight.player_health() != null else -1.0)
	var told := {
		# Rules §8с.1: the tier (1; 2 the workshops) and how many the run may go through.
		"level": d.run.level,
		"room": d.run.room,
		"rooms": d.run.tier.size(),
		"levels": maxi(d.run.level, d.last_tier()),
		"fight": is_fight,
		"kind": Tiers.FIGHT if is_fight else Tiers.REST,
		"choice": false,
		"layout": layout.id,
		"waves": wave_count,
		"type": type,
		# Rules §8а.8 (R-36): only the place is borrowed from a neighbour's pool; the enemies, rewards, scrap go by the chosen path.
		"path": d.run.path,
		"place_path": pick["path"],
		"template": pick["template"],
		"mirrored": pick["mirrored"],
		"tier_room": d.run.room,
		"tier_rooms": d.run.tier.size(),
		"second_half": second,
		# §8як.17: its number among the tier's fighting rooms (0 a rest, the boss); §8ят: soft 1 a soft one.
		"ordinal": fighting_ordinal(), "soft": 1 if soft else 0,
		# Rules §8ям (task 31): its decree's id, &"" none.
		"decree": decree_id if ctx.decrees.decree != null else &"",
		# Rules §8а.16: the next room's type is known (a fork chooses its place, not
		# its type); with §8б a fork's path may change it (§8б.18): not said there.
		"next_type": &"" if slot["fork_after"] and d.rewards_on() else d.run.tier.type_of(d.run.room + 1),
	}
	told.merge(_music_marks(type, slot, told["decree"], is_fight))
	return told


## The room's fight begins: the roof's entrance first, or its waves at once; her entrance in her own hall.
func _begin_fight(layout: RoomLayout, waves: Array[WaveDef], hall: Hall, met_before: bool) -> void:
	d.set_state(RunDirector.State.FIGHT)
	d.room_started.emit(_info.duplicate())
	if hall == Hall.ROOF and d.tuned(&"roof/intro") >= 0.5:
		# §8ф.5: the entrance first - the core held, the hero still, no wave;
		# the fight (its first wave, the room's count) as it ends.
		ctx.bosses.start_roof_fight(false, waves)
		ctx.bosses.start_roof_intro()
	else:
		# §8ш.3: the snitch's word - the elites to come with no shield.
		ctx.waves.bare_elites = d.run.bare_elites
		# §8ц.3: the house's guard of the run.
		ctx.waves.house_guard = d.house_guard()
		ctx.waves.start(waves, ctx.arena, ctx.hero, d.run.rng(RunDirector.STREAM_SPAWNS))
		# §8т.2: the fused there from the first wave, at their spots.
		_place_fused(layout)
		# §8ям: the decree, its room built and its first wave on the way.
		ctx.decrees.begin_decree()
		# §8ф.3: the roof's core and its antennas, in the room's count.
		if hall == Hall.ROOF:
			ctx.bosses.start_roof_fight(true)
	if hall == Hall.BOSS or hall == Hall.KADROVIK:
		ctx.bosses.seed_boss()
		# Rules §8о.4 (task 20): her entrance before the fight - the full one at the
		# first meeting (or with boss/intro_full), the cook's one line after; none in the Kadrovik's hall.
		if d.tuned(&"boss/intro") >= 0.5 and hall != Hall.KADROVIK:
			ctx.bosses.start_boss_intro(not met_before or d.tuned(&"boss/intro_full") >= 0.5)


## A room with no fight: cleared at once - an event's room starts its event, a rest its rest.
func _begin_quiet(type: StringName, layout: RoomLayout) -> void:
	ctx.waves.stop()
	d.set_state(RunDirector.State.CLEARED)
	if type == Tiers.EVENT and ctx.events.event_id != &"":  # §8ш.7: known as told (drawn with its room, §8яр.1).
		_info["event"] = ctx.events.event_id
	d.room_started.emit(_info.duplicate())
	if type == Tiers.EVENT:
		ctx.events.start_event(layout)
	else:
		_tier_rest()


## Rules §8яэ.3 (task 71, «Сверхурочные»): the cleared room fights again - its
## doors shut, every wave of its table (room_waves) once more by the room's
## rules; cleared again, it pays its reward again (end_room).
func restart_waves() -> void:
	if d.state != RunDirector.State.CLEARED or room_waves.is_empty() or d.run == null or d.run.tier == null:
		return
	var type := d.room_type()
	var waves := _make_waves(room_waves, TierPlan.wave_rules(type, room_waves.size()))
	for wave in waves:
		wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# Q-42: as the room's own waves came - by its ways in (a fighting room's).
		_enter_by(wave, type, type != Tiers.BOSS)
	for door in ctx.arena.get_doors():
		door.close()
	d.set_state(RunDirector.State.FIGHT)
	ctx.waves.start(waves, ctx.arena, ctx.hero, d.run.rng(RunDirector.STREAM_SPAWNS))


## How a tier room's `wave` comes in (its first time and «Сверхурочные»'s again,
## Q-42): by the room's ways in with `from_world` (§8д A4), else its marks;
## rules §8а.6: in the vents out of ambush, nearer the hero; R-105 the tier's
## ambush rooms of the 1-2 nearest ways.
func _enter_by(wave: WaveDef, type: StringName, from_world: bool) -> void:
	wave.from_world = from_world
	wave.ambush = d.run.path == Tiers.VENT or TIER_WAVE.is_ambush(type)
	wave.ambush_ways = TIER_WAVE.ambush_ways() if TIER_WAVE.is_ambush(type) else 0


## Rules §8у (§8яэ.2): the Brigade is tier 2's boss (t2boss/brigade) - never
## another tier's.
func _brigade_on() -> bool:
	return d.run != null and Tiers.def(d.run.level).boss == TierDef.BRIGADE and d.tuned(&"t2boss/brigade") >= 0.5


## Rules §8яэ.4 (task 72): tier 3's boss's room is the Kadrovik's hall (TierDef.boss); never the roof.
func kadrovik_hall() -> bool:
	return d.run != null and d.run.tier != null and Tiers.def(d.run.level).boss == TierDef.KADROVIK


## The boss's room of tier 2 and on: the roof (§8ф.2); tier 3's, the Kadrovik's hall
## (§8яэ.4); tier 2's stand-in - a horde with the brigadier (§8с.1), or the
## Brigade's assembly hall (§8у.9).
func _upper_boss_template() -> StringName:
	if d.on_roof():
		return RoomTemplates.ROOF
	if kadrovik_hall():
		return OfficeRooms.BOSS_HALL_ID
	if _brigade_on():
		return AssemblyHall.ID
	# 105.4: tier 4's stand-in in the palace.
	return RoomTemplates.T4_BOSS if Tiers.def(d.run.level).boss == TierDef.T4_STUB else RoomTemplates.TIER2_BOSS


## A constant of RoomTemplates by name (the boss's arena and the rest room of
## game-developer2), `fallback` while it is not there.
static func _template_const(name: StringName, fallback: StringName) -> StringName:
	var templates := load("res://rooms/room_templates.gd") as GDScript
	var constants := templates.get_script_constant_map() if templates != null else {}
	return StringName(str(constants[name])) if constants.has(name) else fallback


## Rules §8с.1-2: on to tier `tier` - its plan (TierPlan.build: tier 2's 8-9
## rooms, its fork), its places counted anew (the same forms, other places) and
## its augmentations (aug/per_tier: «the first elites of the tier»), its first
## path drawn by the seed, its numbers (Tiers.apply_numbers); its stairs first
## (room 0) - or its boss's room with `at_boss` (run/start_at_boss).
func enter_tier(tier: int, at_boss: bool = false) -> void:
	if d.run == null:
		return
	d.run.level = tier
	if ctx.house != null:
		ctx.house.tier_now = tier
	d.run.tier = TierPlan.build(d.run.run_seed, tier)
	d.run.tier_used = {}
	d.run.augments_taken = 0
	# §8ш.3: the off-shift's fists last to the tier's end.
	if d.run.punch_tier > 0.0:
		d.run.punch_tier = 0.0
		ctx.rewards.apply_reward_modifiers()
	ctx.doors.draw_tier_paths(tier)
	# Rules §8ям.1 (task 31): the tier's decrees with its plan and first path.
	d.run.tier.lay_decrees(d.run.run_seed, d.run.path)
	ctx.doors.fork_edits = {}
	Tiers.apply_numbers(tier)
	# Rules §8яа.5 (task 22): the tier's floor - raised to as it begins.
	if ctx.drum != null:
		ctx.drum.raise_floor_to(PsychosisLoop.tuned(StringName("psychosis/floor_t%d" % clampi(tier, 1, 5))))
	if at_boss:
		d.run.room = boss_room()
		enter_room(true)
		return
	_start_stairs()


## Task 51.7: the stairs' card - on the open floor before the turnstiles' gate, on
## the hero's way from the way in, out of E's reach of the way up.
const STAIRS_CARD := Vector2(1.5, 1.2)


## Rules §8с.2: the stairs between the tiers (Stairway) - room 0 of tier 2, no
## fight; a rest as the one in the middle of the tier (§8м: «Перестановка»,
## «Перемена»; psychosis -½) healing t2/stair_heal (§8с.12) and, task 79.8, the
## rest's tier/rest_heal (the doctor's «Отдых» +10/+20/+30); the way up shut,
## E at it (BasementExit, as the shelter's) - to tier 2's room 1.
func _start_stairs() -> void:
	ctx.decrees.end_decree()
	ctx.events.drop_resident()
	if ctx.waves != null:
		ctx.waves.stop()
	d.get_tree().paused = false
	ctx.rewards.drop_rewards()
	ctx.rewards.drop_upgrades()
	ctx.rewards.drop_augments()
	ctx.purchases.drop_pickups()
	d.run.room = 0
	_refill_armor_told()
	PropPreload.collect()
	# §8яг.2: the first arrival on the tier opens it in the shelter («доступно: ярус N»).
	MetaPerks.open_tier(d.run.level)
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	layout.path = d.run.path
	layout.dress_seed = hash([d.run.run_seed, d.run.level, d.run.room, &"neon"])
	ctx.arena.build(layout)
	ctx.doors.announce_intruder()
	if ctx.hero.has_method(&"teleport"):
		ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()
	room_waves = []
	_info = {
		"level": d.run.level, "room": 0, "rooms": d.run.tier.size(), "levels": maxi(d.run.level, d.last_tier()),
		"fight": false, "kind": Tiers.REST, "choice": false, "layout": layout.id, "waves": 0,
		"type": Tiers.STAIRWAY, "path": d.run.path, "place_path": d.run.path,
		"template": RoomTemplates.STAIRWAY, "mirrored": false,
		"tier_room": 0, "tier_rooms": d.run.tier.size(), "second_half": false,
		"next_type": d.run.tier.type_of(1),
	}
	ctx.purchases.reseed_loot()
	Events.tier_room_started.emit(_info.duplicate())
	d.set_state(RunDirector.State.CLEARED)
	d.room_started.emit(_info.duplicate())
	d.run.rests_taken += 1
	# As the middle rest (§8с.2): psychosis to the floor.
	var taken := ctx.drum.relieve_rest() if ctx.drum != null else 0.0
	_rest_caption(heal_told(Tiers.knob("stair_heal", d.run.level) + TierPlan.tuned(&"tier/rest_heal")), taken)
	# §8с.14 (task 51.7): the card after a boss, the choice of three, lies on the stairs.
	if d.rewards_on():
		ctx.rewards.lay_upgrades(1, STAIRS_CARD)
	# Task 67: the leading style's rung after the run's first boss.
	if d.rewards_on():
		ctx.rewards.grant_stairs_rung()
	# The way up, shut: E at it.
	ctx.talks.open_way_up()
	ctx.fight.update_drum()


## The number of the room in progress among the fighting rooms of its tier
## (from 1; 0 for a rest or a boss): §8с.12's every second.
func fighting_ordinal() -> int:
	if d.run == null or d.run.tier == null or not Tiers.FIGHTING.has(d.room_type()):
		return 0
	var count := 0
	for index in mini(d.run.room, d.run.tier.size()):
		if Tiers.FIGHTING.has(d.run.tier.rooms[index]["type"]):
			count += 1
	return count


## Rules §8с.12: a point of the floor for a thing to lie at - off the belts and
## the presses' plates (no free point): `at` itself when it is off them, else
## the nearest point round it that is free floor and off them.
func off_machines(at: Vector3) -> Vector3:
	var layout := ctx.arena.layout if ctx.arena != null else null
	if layout == null or (layout.belts.is_empty() and layout.presses.is_empty()):
		return at
	var local := ctx.arena.to_local(at)
	var flat := Vector2(local.x, local.z)
	if not layout.on_machine(flat, RunDirector.MACHINE_CLEAR):
		return at
	for ring in range(1, 16):
		for step in 16:
			var angle := TAU * float(step) / 16.0
			var tried := flat + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(tried, RunDirector.MACHINE_CLEAR) and not layout.on_machine(tried, RunDirector.MACHINE_CLEAR):
				return ctx.arena.to_global(Vector3(tried.x, at.y, tried.y))
	return at


## Rules §8т.4 (task 21, idea 4) with §8яв.2-2в (task 24): tier 2's roles of a
## fighting room of `type` (not the vents'), as it begins - {type, ordinal,
## assigned, fixers, fused, fused_spots, second_half}. The guarantee's roles first
## (Workforce.assign: the run's unmet ones this room must bring, by the
## fighting rooms of tier 2 left before the Brigade on the worst path still
## possible); then §8яв.2б.1's fixers and fused (mix_roles).
func workshop_roles(type: StringName, layout: RoomLayout, _rng: RandomNumberGenerator, second_half: bool = false) -> Dictionary:
	var ordinal := fighting_ordinal()
	var left := Workforce.rooms_left(d.run.tier, d.run.room, d.run.path, d.run.vent_offer)
	var machine_spots := Workshops.fused_spots(layout, 1, d.run.rng(RunDirector.STREAM_TIER + 11))
	var assigned := Workforce.assign(d.run.met_roles, ordinal, left, not machine_spots.is_empty())
	return mix_roles(type, layout, ordinal, left, assigned, not machine_spots.is_empty(), second_half)


## Rules §8яв.2б.1 (task 30.12) with §8як.9 (the fused the
## workshops' healer): the fixers and the fused of a fighting room of tier 2 -
## the met fused in every room, one (in the second half t2/fused_late 2), at a
## machine's spot (Workshops.fused_spots) or else at a wall (Workforce.wall_spots,
## the nearest the room's middle), apart; the met fixers t2/fixers_met; the
## guarantee's one of each (`assigned`) sure. Under t2/red_max: the guarantee's,
## the presses, the fused, the fixers - cut from the end. The guarantee's fused
## with neither spot in the last room before the Brigade on any free floor (§8т.2).
func mix_roles(type: StringName, layout: RoomLayout, ordinal: int, left: int, assigned: Array[StringName], _spot_here: bool, second_half: bool) -> Dictionary:
	var sure_fixers := 1 if assigned.has(Roles.FIXER) else 0
	var sure_fused := 1 if assigned.has(Roles.FUSED) else 0
	var fused := sure_fused
	if sure_fused == 0 and d.run.met_roles.has(Roles.FUSED):
		fused = maxi(roundi(Tiers.tuned(&"t2/fused_late")), 1) if second_half else 1
	var fixers := sure_fixers
	if d.run.met_roles.has(Roles.FIXER) or sure_fixers > 0:
		fixers = maxi(roundi(Tiers.tuned(&"t2/fixers_met")), sure_fixers)
	var red := maxi(roundi(Tiers.knob("red_max", d.run.level)) - sure_fixers - sure_fused - layout.presses.size(), 0)
	var more_fused := mini(fused - sure_fused, red)
	red -= more_fused
	var more_fixers := mini(fixers - sure_fixers, red)
	fused = sure_fused + more_fused
	fixers = sure_fixers + more_fixers
	var spots := Workshops.fused_spots(layout, fused, d.run.rng(RunDirector.STREAM_TIER + 10))
	if spots.size() < fused:
		for at in Workforce.wall_spots(layout, (fused - spots.size()) * 4, d.run.rng(RunDirector.STREAM_TIER + 12)):
			if spots.size() >= fused:
				break
			var apart := true
			for taken in spots:
				apart = apart and taken.distance_to(at) >= Workshops.FUSED_APART
			if apart:
				spots.append(at)
	if spots.size() < sure_fused and left <= 1:
		spots.append_array(Workforce.floor_spots(layout, sure_fused - spots.size(), d.run.rng(RunDirector.STREAM_TIER + 13)))
	return {"type": type, "ordinal": ordinal, "assigned": assigned, "fixers": fixers, "fused": spots.size(), "fused_spots": spots, "second_half": second_half}


## The waves of a fighting room of `type` of the tier: its elite (§8яв.2в: on
## tier 2 of a met role only; the vents' of tier 1's), the late specials, the
## table (TierPlan.waves_of); on tier 2 but the vents with its workers and the
## roles of `roles` (workshop_roles) - the director's and the tests' (the
## guarantee's 500 seeds) one way. `density`: the room's decree's
## (Decree.wave_density), times tier 2's late one; its compose() last (§8ям.12а).
func tier_waves(type: StringName, second: bool, rng: RandomNumberGenerator, roles: Dictionary, density: float = 1.0) -> Array:
	_crowd = false
	# §8ях (task 71, S8): the chief's room - his one wave, no decree's.
	if ChiefRoom.is_chief(d.run.tier.rooms[d.run.room - 1]):
		return ChiefRoom.waves()
	var workers := not roles.is_empty()
	var elite_role := Workforce.elite_role(second, d.run.met_roles, rng, type == Tiers.ELITE) if workers else TierPlan.elite_role(second, rng, mini(d.run.level, 1))
	# Rules §8в.15 (R-52): 1-2 kamikazes or jumpers in the last wave, drawn only with the knob on.
	var specials := TierPlan.late_specials(type, second, rng)
	# Rules §8ж.3 (task 14): the brute from the first fight on.
	# Task 68.2: the ramp (tier 2's late step with it off), the full elite, the ambush.
	# Task 78.2: wave/count_scale above 1 (the house's growth, HOUSE_STAGE) - more in creeps' places; below 1 the cut at the end.
	var scale := HOUSE_STAGE.count_scale(d.run.level, fighting_ordinal())
	var rows := TierPlan.waves_of(type, second or TIER_WAVE.full_elite(type), true, d.run.path, elite_role, specials, d.run.level, TIER_WAVE.density(d.run.tier, fighting_ordinal(), late_density()) * density * maxf(scale, 1.0))
	if TIER_WAVE.is_ambush(type):
		rows = TIER_WAVE.ambush(rows, d.run.level)
	# Rules §8як.17: the rare roles by their shares of the tier's fighting rooms (a
	# stream of their own: the room's other draws as they were); on tier 2's
	# workshops none - §8яв.2б.1's mix (the inspector one a wave by its rule, Workforce.compose_mix).
	if not workers:
		rows = TierPlan.role_shares(rows, fighting_ordinal(), second, d.run.rng(RunDirector.STREAM_TIER + 14))
	# Rules §8ят: tier 1's soft room - the brute's, the jumper's and the kamikaze's places creeps (the count as it was).
	if TierPlan.SOFT_START.covers(d.run.level, fighting_ordinal()):
		rows = TierPlan.SOFT_START.creeps_only(rows)
	if workers:
		rows = _with_workshop_roles(rows, roles)
	# §8ям.12а: the room's decree's own waves in their place (Тяжёлое решение's heavies).
	if ctx.decrees.decree != null:
		rows = ctx.decrees.decree.compose(rows, d.run.level)
	# §8ян.9 (33.13): wave/count_scale of each wave, off its mass, by the room's own draw.
	var thin := RandomNumberGenerator.new()
	thin.seed = hash([d.run.run_seed, d.run.level, d.run.room, &"count_scale"])
	return WAVE_THINNING.apply(rows, scale, thin)


## §8ял.6 (the author after task 30: «врагов бы ещё чуть больше в конце»): the
## waves of a fighting room of tier 2 after the tier's first rest (the middle
## one: room 0's stairs are no room of the plan) t2/late_density times larger
## (TierPlan.waves_of); 1 elsewhere - tier 1, before that rest.
func late_density() -> float:
	if d.run == null or d.run.tier == null or Tiers.def(d.run.level).base:
		return 1.0
	for index in mini(d.run.room - 1, d.run.tier.size()):
		if d.run.tier.rooms[index]["type"] == Tiers.REST:
			return Tiers.def(d.run.level).knob("late_density")
	return 1.0


## §8т.4 with §8яв.2-2в: the waves of `rows` with the workshops' roles of
## `roles` (workshop_roles): tier 2's workers (Workforce.compose - the swap,
## the inspector's slot, the new roles not assigned shock-workers, the assigned
## put in), the fixers in the second wave (the first of one); the run has met
## them all now (the fused too).
func _with_workshop_roles(rows: Array, roles: Dictionary) -> Array:
	var assigned: Array[StringName] = roles.get("assigned", [] as Array[StringName])
	var fixers := int(roles.get("fixers", 0))
	# §8яв.2б.1: the fixers and the fused in shock-workers' places, the share after.
	rows = Workforce.compose_mix(rows, int(roles.get("ordinal", 1)), d.run.met_roles, assigned, fixers, int(roles.get("fused", 0)))
	# §8ях.3 (task 71, S10): tier 3's roles - but «Пневмопочта», its tier 2's workers; task 105.4 tier 4's (TierForce).
	var composer := TierForce.compose_room(rows, d.run.level, d.run.path, int(roles.get("ordinal", 1)), bool(roles.get("second_half", false)), ctx.arena.layout if ctx.arena != null else null, ctx.decrees.decree != null)
	_crowd = composer != null and composer.crowded
	for role: StringName in Workforce.roles_of(rows):
		if Roles.of_tier(2).has(role):
			d.run.met_roles[role] = true
	if int(roles.get("fused", 0)) > 0:
		d.run.met_roles[Roles.FUSED] = true
	return rows


## §13.11 (tasks 52, 76.2): the room's music in its info - `music` its tier's fight
## track (tier 3: the room's own, MusicVariants.enter), `music_at` the second its
## fight begins it at (MusicEntry; -1 a boss's, the chief's, a room with no fight),
## `crowd` a crowded room of tier 3 (its waves composed as the typists' or the dense
## room, «Аврал» - MusicVariants.crowded), `chief` «Начальник отдела»'s (ChiefRoom).
func _music_marks(type: StringName, slot: Dictionary, decree: StringName, is_fight: bool) -> Dictionary:
	var chief := ChiefRoom.is_chief(slot)
	var crowd := is_fight and MusicVariants.crowded(_crowd and Tiers.FIGHTING.has(type), decree)
	var music := MusicVariants.enter(d.run, crowd)
	var at := MusicEntry.enter(music) if is_fight and type != Tiers.BOSS and not chief else -1.0
	return {"music": music, "music_at": at, "crowd": crowd, "chief": chief}


## §8т.2: the room's fused at their spots (RoomLayout.fused_spots), facing its
## middle - in the room's count from its first wave (WaveDirector.adopt).
func _place_fused(layout: RoomLayout) -> void:
	# §8ях.3 (task 73.2): the fused stand by tier 2's machines (TierDef.machines) - tier 3 («Учреждение») has no
	# enemies of tiers 1-2, nor tier 4 (105.4).
	if not Tiers.def(d.run.level).machines or layout.fused_spots.is_empty() or not ctx.enemy_scenes.has(Roles.FUSED):
		return
	var parent: Node = ctx.waves.spawn_parent if ctx.waves.spawn_parent != null else ctx.waves
	for spot in layout.fused_spots:
		var fused := ctx.enemy_scenes[Roles.FUSED].instantiate() as Node3D
		if fused == null:
			continue
		var at := ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))
		fused.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		if fused.has_method(&"setup"):
			fused.call(&"setup", ctx.hero, ctx.arena.nav)
		parent.add_child(fused)
		if fused.has_method(&"face"):
			fused.call(&"face", (Vector3.ZERO - Vector3(spot.x, 0.0, spot.y)).normalized())
		ctx.waves.adopt(fused)


## A rest of the tier (rules §8а.2): psychosis taken off, `tier/rest_heal`, the door open.
func _tier_rest() -> void:
	d.run.rests_taken += 1
	# Rules §8яа.3, §8яа.5: any rest takes psychosis to the floor (the one before the boss too).
	var taken := ctx.drum.relieve_rest() if ctx.drum != null else 0.0
	_rest_caption(heal_told(TierPlan.tuned(&"tier/rest_heal")), taken)
	d.open_doors()


## Rules §8ч.2: a fused switched off at the room's end (no death of his) - his card.
func _open_fused_cards() -> void:
	for node in d.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node is Fused and not (node as Fused).powered:
			Archive.open_card(Fused.ROLE)
			return
