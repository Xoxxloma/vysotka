## The run's rooms: a room's start and its waves (a tier's rooms, the stairs between tiers, the rests), its clear and heal.
## RunDirector's part (task 32 T2): its state stays on the director till the next pass, hence `d.`.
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

var d: RunDirector
## Task 62.3: the rest's refill made the hero's armour fuller (the rest's caption says it).
var _armor_filled: bool = false
## §13.11 (task 76.2): the room's waves were composed as a crowded one of tier 3
## (OfficeForce.crowd_room: the typists' or the dense room) - its music's.
var _crowd: bool = false


func _init(director: RunDirector) -> void:
	d = director
	name = "RoomsPart"
	TIER_WAVE.register()
	HOUSE_STAGE.register()


## The number of the boss's room in the run's tier (its last).
func _boss_room() -> int:
	for room in range(1, d.run.tier.size() + 1):
		if d.run.tier.type_of(room) == TierPlan.BOSS:
			return room
	return d.run.tier.size()


## Elites of this level the player has not killed yet (the install screen shows
## the number): the ones alive in the room now, the ones of its waves that have
## not come yet, and the ones of the rooms of this level still ahead. The room
## behind the two doors counts only once the player has gone into it. A dead
## elite, also one that has just dropped its module, is not counted.
func elites_ahead() -> int:
	if d.run == null:
		return 0
	if d.run.tier != null:
		return _tier_elites_ahead()
	var count := 0
	for enemy in d._waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	# The waves of this room that are still to come; none once the waves are stopped.
	if d._waves.wave_index >= 0:
		for index in range(d._waves.wave_index + 1, d._room_waves.size()):
			for enemy: Dictionary in d._room_waves[index]:
				if enemy.get("elite", false):
					count += 1
	var elites := roundi(Tuning.f(RunDirector.ELITES_KEY, LevelTable.DEFAULTS[RunDirector.ELITES_KEY]))
	for slot in LevelTable.elite_slots(d.run.level, elites):
		var room: int = slot["room"]
		# Ahead and not behind the doors of a choice the player has not made yet.
		if room > d.run.room and not LevelTable.is_choice_room(room):
			count += 1
	return count


## The room starting now is a rest: the tier's rest or the one before the boss; on
## the old levels (no tier) one entered not to fight (`fight` false, its rest door).
func _rest_room(fight: bool) -> bool:
	if d.run == null or d.run.tier == null:
		return not fight
	return [TierPlan.REST, TierPlan.REST_BOSS].has(d.room_type())


func _start_room(fight: bool) -> void:
	# Rules §8м.2 with task 59.6 (the author: «наверное надо восстанавливать только
	# в комнатах отдыха»): «Броня» full as a rest starts (the tier's, the one before
	# the boss; the stairs, _start_stairs) - no more in a fight, an event, the boss's.
	if _rest_room(fight):
		_refill_armor_told()
	if fight:
		# Rules §8н.6 (task 19): the kinds of enemy built once, before the fight.
		d._warm_enemies.call_deferred()
	# §8н.6: what the loader's threads have finished, held (PropPreload).
	PropPreload.collect()
	if d.run.tier != null:
		# Task 78.3: the house's growth by the stage - laid before the room's enemies come.
		HOUSE_STAGE.enter(d.run.level, _fighting_ordinal())
		_start_tier_room()
		return
	var elites := roundi(Tuning.f(RunDirector.ELITES_KEY, LevelTable.DEFAULTS[RunDirector.ELITES_KEY]))
	var row := LevelTable.room(d.run.level, d.run.room, fight, elites)
	var layout := RoomTemplates.make(row["template"], row["mirrored"])
	d._arena.build(layout)
	d._announce_intruder()
	if d._player.has_method(&"teleport"):
		# The player's own hard cut: clears velocity, dash and interpolation.
		d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	d._room_waves = row["waves"]
	var waves := _make_waves(d._room_waves, row.get("wave_rules", []), row.get("scaled", true))
	for wave in waves:
		wave.from_world = row.get("from_world", false)
	var is_fight: bool = row["kind"] == LevelTable.FIGHT
	d._room_info = {
		"level": d.run.level,
		"room": d.run.room,
		"rooms": LevelTable.room_count(),
		"levels": LevelTable.level_count(),
		"fight": is_fight,
		"kind": row["kind"],
		"choice": row["choice"],
		"layout": layout.id,
		"waves": waves.size(),
	}
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	if is_fight:
		d._set_state(RunDirector.State.FIGHT)
		d.room_started.emit(d._room_info.duplicate())
		d._waves.start(waves, d._arena, d._player, d.run.rng(RunDirector.STREAM_SPAWNS))
	else:
		d._waves.stop()
		d._set_state(RunDirector.State.CLEARED)
		d.room_started.emit(d._room_info.duplicate())
		_rest()
	d._update_drum()


## Rules §8н.6: one of each kind of the run's enemies (the boss has her own
## room's build) and the phantoms, under the floor where the hero stands - the
## first of a kind no more half a second of a fight (EnemyWarmup).
func _warm_enemies() -> void:
	if not d.is_inside_tree() or d._player == null or not d._player.is_inside_tree():
		return
	EnemyWarmup.warm(d, _warm_scenes(), d._player.global_position)
	# Task 35.8 (engineering §7): the finds' materials and models, once a game.
	FindLook.warm(d, d._player.global_position)
	# Task 47: the water and the steam (the keys' trail the same kind), once a game.
	WaterPuddle.warm(d, d._player.global_position)
	# Task 58: the trophies' «Сцепка» chain, «Горячий цех» billet, «Таран-привод»'s wet floor, once a game.
	COUPLING_LOOK.warm(d, d._player.global_position)
	HotBillet.warm(d, d._player.global_position)
	WetFloor.warm(d, d._player.global_position)
	# Task 101: the Kadrovik's trophies' plate and sheets, once a game.
	Trophies.warm(d, d._player.global_position)


## Every kind of enemy a fight warms (EnemyWarmup), the phantoms too.
func _warm_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for role: StringName in d._enemy_scenes:
		# The bosses have their rooms' builds (the Brigade's workers are brutes, warmed).
		if role != RunDirector.BOSS and role != Brigade.ROLE:
			scenes.append(d._enemy_scenes[role])
	scenes.append(Phantom.scene(false))
	scenes.append(Phantom.scene(true))
	return scenes


## One WaveDef per wave of the level table; a wave there is a list of {role,
## elite} (and in the task 2 set `delay`, `apart`), `rules` says for each wave
## when the next one comes, `scaled` false keeps `wave/count_scale` out.
func _make_waves(rows: Array, rules: Array = [], scaled: bool = true) -> Array[WaveDef]:
	var waves: Array[WaveDef] = []
	for index in rows.size():
		var wave := WaveDef.new()
		for enemy: Dictionary in rows[index]:
			var role: StringName = enemy["role"]
			var scene: PackedScene = d._enemy_scenes.get(role)
			if scene == null:
				push_error("RunDirector: no scene for the enemy role `%s`" % role)
				continue
			wave.add(
				scene, 1, 1 if enemy.get("elite", false) else 0,
				scaled and not LevelTable.UNSCALED_ROLES.has(role), enemy.get("delay", 0.0), enemy.get("apart", false)
			)
		var rule: Dictionary = rules[index] if index < rules.size() else {}
		wave.next_share = rule.get("next_share", -1.0)
		wave.next_alive_max = rule.get("next_alive_max", -1)
		var without: Variant = rule.get("next_without")
		if without != null and d._enemy_scenes.has(without):
			wave.next_without.append(d._enemy_scenes[without])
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
	Events.caption_requested.emit(text, RunDirector.CAPTION_KIND)
	# Task 62.3: «БРОНЯ ПОЛНАЯ» after it when the rest filled the hero's armour.
	if _armor_filled:
		_armor_filled = false
		var armor := Strings.of(CAPTION_ARMOR)
		d.get_tree().create_timer(ShotCaption.SHOW_SEC, false).timeout.connect(func() -> void: Events.caption_requested.emit(armor, RunDirector.CAPTION_KIND))


## Task 62.3 (§8яц.9): the hero's armour full at a rest and on the stairs; whether it
## grew is kept for the rest's caption.
func _refill_armor_told() -> void:
	var hero := d._player
	var before := float(hero.call(&"armor")) if is_instance_valid(hero) and hero.has_method(&"armor") else 0.0
	d._refill_armor()
	_armor_filled = is_instance_valid(hero) and hero.has_method(&"armor") and float(hero.call(&"armor")) > before + 0.001


## _heal(`amount`) and the health he really got.
func _heal_told(amount: float) -> float:
	var health := d._player_health()
	var before := health.hp if health != null else 0.0
	_heal(amount)
	return maxf((health.hp if health != null else 0.0) - before, 0.0)


## A rest room: accumulated psychosis goes down, nobody is there, the door is open.
func _rest() -> void:
	d.run.rests_taken += 1
	var taken := d._drum.relieve_rest() if d._drum != null else 0.0
	_rest_caption(_heal_told(d._tuned(&"rest/heal")), taken)
	d._open_doors()


func _on_room_cleared() -> void:
	if d.state != RunDirector.State.FIGHT:
		return
	# Rules §8ям (task 31): a decree that holds the room lets it go itself
	# (decree_released); the others hear the fight is over.
	if is_instance_valid(d._decree) and d._decree.is_begun():
		if d._decree.holds_clear():
			return
		d._decree.cleared()
	d._set_state(RunDirector.State.CLEARED)
	# Rules §8ы.4-5: the autosave after a room cleared - the run's mark, what it has done.
	d._mark_run(d._rooms_before_tier + d.run.room)
	_heal(d._tuned(&"room/heal"))
	if d.run.tier != null:
		# The boss falls down the chute (Events.boss_fell); its stand-in is won by clearing.
		if d.room_type() == TierPlan.BOSS:
			d._win_tier()
			return
		# §8ш.3: the foreman's competition won.
		if d.room_type() == TierPlan.EVENT:
			if d._foreman_fight:
				d._events_part._foreman_prize()
			else:
				d._open_doors()
			return
		if d.rewards_on():
			d._rewards_part._tier_room_rewards()
		else:
			d._rewards_part._offer_rewards()
		# Rules §8ч (task 21): the fused switched off here - their card; a note.
		_open_fused_cards()
		d._talks_part._maybe_drop_note()
		d._open_doors()
		return
	if d.run.level >= LevelTable.level_count() and d.run.room >= LevelTable.room_count():
		d._close_run(true)
		d._set_state(RunDirector.State.VICTORY)
		d.run_ended.emit(d.summary())
		return
	d._open_doors()


## Gives the player `amount` of health back and tells what he really got.
func _heal(amount: float) -> void:
	var health := d._player_health()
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


func _start_tier_room() -> void:
	# What the room before left lying is gone with it.
	d._drop_rewards()
	d._events_part._drop_resident()
	d._rewards_part._drop_upgrades()
	d._rewards_part._drop_augments()
	d._upgrades_drawn = 0
	d._bonus_upgrades = 0
	var slot: Dictionary = d.run.tier.rooms[d.run.room - 1]
	var type: StringName = slot["type"]
	var rng := d.run.rng(RunDirector.STREAM_TIER)
	var pick := {"template": LevelTable.REST_TEMPLATE, "mirrored": false, "path": d.run.path}
	# Rules §8ям (task 31): the room's decree (the plan's, or F1's), its own
	# places (Капремонт, Уплотнение) before the path's.
	d._end_decree()
	var decree_id := d._decrees_part._decree_for(slot, type)
	var decree_places: Array[StringName] = ChiefRoom.places() if ChiefRoom.is_chief(slot) else ([] as Array[StringName])  # S8: his wide rooms.
	if decree_id != &"":
		d._decree = Decree.make(decree_id)
	if d._decree != null:
		d._decree.setup(d, d._arena, d._player, d._waves, hash([d.run.run_seed, d.run.level, d.run.room, &"decree"]))
		decree_places = d._decree.templates(d.run.path, d.run.tier.number)
	var met_before := true
	if TierPlan.FIGHTING.has(type):
		# Rules §8с.13 (the lead after f3c37c7): a room with no machines (the sewing
		# hall) only on an even fighting place - the odd ones keep their machines.
		var machines := d.run.level >= 2 and TierPlan.FIGHTING.has(type) and Workshops.machine_room(_fighting_ordinal())
		pick = TierPlan.pick_room(d.run.path, d.run.tier_used, rng, d.run.tier.number, machines, decree_places)
		if String(pick["template"]) == "": pick = {"template": LevelTable.REST_TEMPLATE, "mirrored": false, "path": d.run.path}
		d.run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
	elif type == TierPlan.EVENT:  # §8яп.2 (35.3): its own small room, no fight's place (§8ш.3 was the skirmish's).
		pick["template"] = d._events_part._event_room()
	elif type == TierPlan.BOSS and d.run.level >= 2:
		pick["template"] = _upper_boss_template()
	elif type == TierPlan.BOSS:
		pick["template"] = _template_const(&"TIER_BOSS", LevelTable.REST_TEMPLATE)
		# Rules §8о.4: the first meeting read before this room marks her met.
		met_before = MetaStore.boss_met()
		# Rules §8а.12: met once, her lines stand on the install screen from then on.
		MetaStore.set_boss_met()
		# Rules §7а.11: the fights with her counted (the record: the attempt she fell on).
		MetaStore.add_boss_attempt()
	else:
		pick["template"] = _template_const(&"TIER_REST", LevelTable.REST_TEMPLATE)
		# Rules §8с.4: tier 2's rests are the rest room set as the workshops; task 71
		# S11: tier 3's as the institution (RoomTemplates.tier_prefix: "" on tier 1).
		pick["template"] = StringName(RoomTemplates.tier_prefix(d.run.level) + String(pick["template"]))
	# Task 13 (§8д.3-4, R-68): its assemblies by the run's picks and the room's seed.
	var layout := RoomTemplates.make(pick["template"], pick["mirrored"], d.run.assembly_picks, hash([d.run.run_seed, d.run.level, d.run.room, &"assemblies"]), fork_spread())
	EventRoom.ways_on(layout, bool(slot["fork_after"]))  # §8яр.1 (39.5): a second way on only before a fork.
	if layout.id == StudioRoom.ID: StudioRoom.open_exit(layout)  # §8яэ.2: the stub's way on to the roof.
	# Tier 3's «Пневмопочта» alone: tier 4's «Изнанка» walks the same t2_* forms without the post.
	if d.run.level == 3: POSTAL_ROOMS.lay(layout)
	# Task 13 (§8д.12): its neon by the run's path and the run's seed.
	layout.path = d.run.path
	layout.dress_seed = hash([d.run.run_seed, d.run.level, d.run.room, &"neon"])
	# Rules §8с.5, §8с.12: tier 2's machines - a belt or a press in every second
	# fighting room of the tier, in place of old hazards.
	# Rules §8т.4 (task 21, idea 4): tier 2's roles of the room - which, how many
	# fixers, where its fused stand (by its machines; three red sources at most).
	var roles := {}
	if d.run.level >= 2 and TierPlan.FIGHTING.has(type):
		var ordinal := _fighting_ordinal()
		# §8с.13: the sure pair from the second machine room on, till one is laid.
		# Task 77.6 (the author on tier 3: «станки убрать»): tier 3 lays no machines -
		# its «Пневмопочта» rooms (tier 2's forms, t2_*) as its own (t3_*, Workshops.lay).
		var laid := {} if d.run.level >= 3 else Workshops.lay(layout, ordinal, hash([d.run.run_seed, d.run.level, d.run.room, &"machines"]), ordinal >= 3 and not d.run.pair_laid)
		if laid.get("pair", false):
			d.run.pair_laid = true
		# §8яв.2г: the vents' rooms tier 1's tables (no worker); §8яэ.1 tier 3's «Пневмопочта» tier 2's, 105.4 tier 4's «Изнанка» tier 3's.
		if d.run.path != TierPlan.VENT or d.run.level >= 3:
			roles = _workshop_roles(type, layout, d.run.rng(RunDirector.STREAM_TIER + 9), bool(slot["second_half"]))
			layout.fused_spots = roles["fused_spots"]
	# Every zone of the room before goes with it.
	for zone in d.get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	if d._decree != null:
		d._decree.layout = layout
		d._decree.shape(layout)
	d._arena.build(layout)
	if d._decree != null:
		d._arena.get_node(^"Geometry").add_child(d._decree)
	d._announce_intruder()
	# §8ц.4: the house's summary as the run's first room begins.
	if d.run.room == 1 and not d._house_told:
		d._talks_part._tell_house()
	# §8ц.8: the run reached the Brigade's hall - the boss the house will answer next.
	if d._house != null and d.run.level == 2 and d.run.tier != null and d.run.tier.type_of(d.run.room) == TierPlan.BOSS:
		d._house.reach(HouseMemory.BRIGADE)
	if d._player.has_method(&"teleport"):
		d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	var second: bool = slot["second_half"]
	var rules: Array = []
	var roof := type == TierPlan.BOSS and d.on_roof()
	var stub := type == TierPlan.BOSS and host_stub()
	var stand_in := type == TierPlan.BOSS and d.run.level >= 2 and not roof and not stub
	var brigade := stand_in and _brigade_on()
	if roof:
		# Rules §8ф.3 with §8ф.7: the horde's first wave as the roof begins; the
		# core calls the others one at a time (_roof_call_wave).
		d._roof_rows = d._bosses_part._roof_waves(rng)
		d._roof_wave = 1
		d._room_waves = [d._roof_rows[0]] if not d._roof_rows.is_empty() else []
		rules = TierPlan.wave_rules(TierPlan.HORDE, d._room_waves.size())
	elif brigade:
		d._room_waves = d._bosses_part._brigade_wave()
	elif stub:
		d._room_waves = d._bosses_part.host_stub_waves()
	elif stand_in:
		d._room_waves = d._bosses_part._brigade_waves(rng)
		rules = TierPlan.wave_rules(TierPlan.HORDE, d._room_waves.size())
	elif type == TierPlan.BOSS:
		d._room_waves = d._bosses_part._boss_waves()
	elif TierPlan.FIGHTING.has(type):
		d._room_waves = _tier_waves(type, second, rng, roles, d._decree.wave_density() if d._decree != null else 1.0)
		# §8ш.3: the snitch's report - a wave more here, the last one again.
		if d.run.extra_waves > 0 and not d._room_waves.is_empty():
			d._room_waves.append((d._room_waves[-1] as Array).duplicate(true))
			d.run.extra_waves -= 1
			# §8яв.1 (the critic): its copy keeps one inspector a room.
			if d.run.level >= 2:
				Workforce.one_inspector(d._room_waves)
		# Rules §8а.2: the next wave of the horde comes at half of the one before;
		# §8в.15: the others at `tier/wave_next_share` of it killed.
		rules = TierPlan.wave_rules(type, d._room_waves.size())
	else:
		d._room_waves = []
	var waves := _make_waves(d._room_waves, rules, false)
	for wave in waves:
		# Rules §8в.15: the next wave no later than `tier/wave_timeout` after this one came.
		if TierPlan.FIGHTING.has(type) or stand_in or roof:
			wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# The boss at her arena's spawn point; the rest by the room's ways in (tier 2's stand-in's horde too).
		_enter_by(wave, type, type != TierPlan.BOSS or (stand_in and not brigade) or roof)
	var is_fight := not d._room_waves.is_empty()
	var soft := TierPlan.SOFT_START.enter(d.run, _fighting_ordinal(), d._player_health().hp if d._player_health() != null else -1.0)
	d._room_info = {
		# Rules §8с.1: the tier (1; 2 the workshops) and how many the run may go through.
		"level": d.run.level,
		"room": d.run.room,
		"rooms": d.run.tier.size(),
		"levels": maxi(d.run.level, d.last_tier()),
		"fight": is_fight,
		"kind": LevelTable.FIGHT if is_fight else LevelTable.REST,
		"choice": false,
		"layout": layout.id,
		"waves": waves.size(),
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
		"ordinal": _fighting_ordinal(), "soft": 1 if soft else 0,
		# Rules §8ям (task 31): its decree's id, &"" none.
		"decree": decree_id if d._decree != null else &"",
		# Rules §8а.16: the next room's type is known (a fork chooses its place, not
		# its type); with §8б a fork's path may change it (§8б.18): not said there.
		"next_type": &"" if slot["fork_after"] and d.rewards_on() else d.run.tier.type_of(d.run.room + 1),
	}
	d._room_info.merge(_music_marks(type, slot, d._room_info["decree"], is_fight))
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	Events.tier_room_started.emit(d._room_info.duplicate())
	if is_fight:
		d._set_state(RunDirector.State.FIGHT)
		d.room_started.emit(d._room_info.duplicate())
		if roof and d._tuned(&"roof/intro") >= 0.5:
			# §8ф.5: the entrance first - the core held, the hero still, no wave;
			# the fight (its first wave, the room's count) as it ends.
			d._roof_waves_due = waves
			d._bosses_part._start_roof_fight(false)
			d._bosses_part._start_roof_intro()
		else:
			# §8ш.3: the snitch's word - the elites to come with no shield.
			d._waves.bare_elites = d.run.bare_elites
			# §8ц.3: the house's guard of the run.
			d._waves.house_guard = d.house_guard()
			d._waves.start(waves, d._arena, d._player, d.run.rng(RunDirector.STREAM_SPAWNS))
			# §8т.2: the fused there from the first wave, at their spots.
			_place_fused(layout)
			# §8ям: the decree, its room built and its first wave on the way.
			d._decrees_part._start_decree()
			# §8ф.3: the roof's core and its antennas, in the room's count.
			if roof:
				d._bosses_part._start_roof_fight(true)
		if type == TierPlan.BOSS and not stand_in and not roof:
			d._bosses_part._seed_boss()
			# Rules §8о.4 (task 20): her entrance before the fight - the full one at the
			# first meeting (or with boss/intro_full), the cook's one line after; none in the stub.
			if d._tuned(&"boss/intro") >= 0.5 and not stub:
				d._bosses_part._start_boss_intro(not met_before or d._tuned(&"boss/intro_full") >= 0.5)
	else:
		d._waves.stop()
		d._set_state(RunDirector.State.CLEARED)
		if type == TierPlan.EVENT and d._event_id != &"":  # §8ш.7: known as told (drawn with its room, §8яр.1).
			d._room_info["event"] = d._event_id
		d.room_started.emit(d._room_info.duplicate())
		if type == TierPlan.EVENT:
			d._events_part._start_event(layout)
		else:
			_tier_rest()
	d._update_drum()


## Rules §8яэ.3 (task 71, «Сверхурочные»): the cleared room fights again - its
## doors shut, every wave of its table (d._room_waves) once more by the room's
## rules; cleared again, it pays its reward again (_on_room_cleared).
func restart_waves() -> void:
	if d.state != RunDirector.State.CLEARED or d._room_waves.is_empty() or d.run == null or d.run.tier == null:
		return
	var type := d.room_type()
	var waves := _make_waves(d._room_waves, TierPlan.wave_rules(type, d._room_waves.size()), false)
	for wave in waves:
		wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# Q-42: as the room's own waves came - by its ways in (a fighting room's).
		_enter_by(wave, type, type != TierPlan.BOSS)
	for door in d._arena.get_doors():
		door.close()
	d._set_state(RunDirector.State.FIGHT)
	d._waves.start(waves, d._arena, d._player, d.run.rng(RunDirector.STREAM_SPAWNS))


## How a tier room's `wave` comes in (its first time and «Сверхурочные»'s again,
## Q-42): by the room's ways in with `from_world` (§8д A4), else its marks;
## rules §8а.6: in the vents out of ambush, nearer the hero; R-105 the tier's
## ambush rooms of the 1-2 nearest ways.
func _enter_by(wave: WaveDef, type: StringName, from_world: bool) -> void:
	wave.from_world = from_world
	wave.ambush = d.run.path == TierPlan.VENT or TIER_WAVE.is_ambush(type)
	wave.ambush_ways = TIER_WAVE.ambush_ways() if TIER_WAVE.is_ambush(type) else 0


## Rules §8у (§8яэ.2): the Brigade is tier 2's boss (t2boss/brigade) - never
## another tier's.
func _brigade_on() -> bool:
	return d.run != null and d.run.level == 2 and d._tuned(&"t2boss/brigade") >= 0.5


## Rules §8яэ.2, §8яэ.4 (tasks 71-72): tier 3's boss's room - the Kadrovik's hall
## (kadr/on), else the stub, the studio's fight (§8яе); never the roof.
func host_stub() -> bool:
	return d.run != null and d.run.tier != null and d.run.level == 3 and not d.on_roof()


## The boss's room of tier 2 and on: the roof (§8ф.2); tier 3's stub, the studio
## (§8яэ.2); tier 2's stand-in - a horde with the brigadier (§8с.1), or the
## Brigade's assembly hall (§8у.9).
func _upper_boss_template() -> StringName:
	if d.on_roof():
		return RoomTemplates.ROOF
	if host_stub():
		return OfficeRooms.BOSS_HALL_ID if Kadrovik.on() else StudioRoom.ID
	return AssemblyHall.ID if _brigade_on() else (RoomTemplates.T4_BOSS if d.run.level >= 4 else RoomTemplates.TIER2_BOSS)  # 105.4: tier 4's stand-in in the palace.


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
func _enter_tier(tier: int, at_boss: bool = false) -> void:
	if d.run == null:
		return
	d.run.level = tier
	if d._house != null:
		d._house.tier_now = tier
	d.run.tier = TierPlan.build(d.run.run_seed, tier)
	d.run.tier_used = {}
	d.run.augments_taken = 0
	# §8ш.3: the off-shift's fists last to the tier's end.
	if d.run.punch_tier > 0.0:
		d.run.punch_tier = 0.0
		d._rewards_part._apply_reward_modifiers()
	d._draw_tier_paths(tier)
	# Rules §8ям.1 (task 31): the tier's decrees with its plan and first path.
	d.run.tier.lay_decrees(d.run.run_seed, d.run.path)
	d._fork_edits = {}
	Tiers.apply_numbers(tier)
	# Rules §8яа.5 (task 22): the tier's floor - raised to as it begins.
	if d._drum != null:
		d._drum.raise_floor_to(PsychosisLoop.tuned(StringName("psychosis/floor_t%d" % clampi(tier, 1, 5))))
	if at_boss:
		d.run.room = _boss_room()
		_start_room(true)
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
	d._end_decree()
	d._events_part._drop_resident()
	if d._waves != null:
		d._waves.stop()
	d.get_tree().paused = false
	d._drop_rewards()
	d._rewards_part._drop_upgrades()
	d._rewards_part._drop_augments()
	d._drop_pickups()
	d.run.room = 0
	_refill_armor_told()
	PropPreload.collect()
	# §8яг.2: the first arrival on the tier opens it in the shelter («доступно: ярус N»).
	MetaPerks.open_tier(d.run.level)
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	layout.path = d.run.path
	layout.dress_seed = hash([d.run.run_seed, d.run.level, d.run.room, &"neon"])
	d._arena.build(layout)
	d._announce_intruder()
	if d._player.has_method(&"teleport"):
		d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	d._room_waves = []
	d._room_info = {
		"level": d.run.level, "room": 0, "rooms": d.run.tier.size(), "levels": maxi(d.run.level, d.last_tier()),
		"fight": false, "kind": LevelTable.REST, "choice": false, "layout": layout.id, "waves": 0,
		"type": Tiers.STAIRWAY, "path": d.run.path, "place_path": d.run.path,
		"template": RoomTemplates.STAIRWAY, "mirrored": false,
		"tier_room": 0, "tier_rooms": d.run.tier.size(), "second_half": false,
		"next_type": d.run.tier.type_of(1),
	}
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	Events.tier_room_started.emit(d._room_info.duplicate())
	d._set_state(RunDirector.State.CLEARED)
	d.room_started.emit(d._room_info.duplicate())
	d.run.rests_taken += 1
	# As the middle rest (§8с.2): the loop's psychosis -rest_share.
	var taken := d._drum.relieve_rest(false) if d._drum != null else 0.0
	_rest_caption(_heal_told(Tiers.knob("stair_heal", d.run.level) + TierPlan.tuned(&"tier/rest_heal")), taken)
	# Task 51.7: no stash (stash/on 0) - its card, the choice of three after a boss, lies here.
	if not d._doors_part.stash.on() and d.rewards_on():
		d._rewards_part._lay_upgrades(1, STAIRS_CARD)
	# Task 67: the leading style's rung after the run's first boss.
	if d.rewards_on():
		d._rewards_part.grant_stairs_rung()
	# The way up, shut: E at it (the shelter's way out, BasementTalk with nobody to talk to).
	d._talks_part._drop_allies()
	d._talk = BasementTalk.new()
	d._talk.name = "BasementTalk"
	d._arena.add_child(d._talk)
	var way_out: BasementExit = null
	for door in d._arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if way_out == null:
			way_out = BasementExit.make(door)
			door.add_child(way_out)
	d._talk.setup([] as Array[BasementAlly], way_out)
	d._talk.exit_asked.connect(d._on_exit_asked)
	d._update_drum()


## The number of the room in progress among the fighting rooms of its tier
## (from 1; 0 for a rest or a boss): §8с.12's every second.
func _fighting_ordinal() -> int:
	if d.run == null or d.run.tier == null or not TierPlan.FIGHTING.has(d.room_type()):
		return 0
	var count := 0
	for index in mini(d.run.room, d.run.tier.size()):
		if TierPlan.FIGHTING.has(d.run.tier.rooms[index]["type"]):
			count += 1
	return count


## Rules §8с.12: a point of the floor for a thing to lie at - off the belts and
## the presses' plates (no free point): `at` itself when it is off them, else
## the nearest point round it that is free floor and off them.
func off_machines(at: Vector3) -> Vector3:
	var layout := d._arena.layout if d._arena != null else null
	if layout == null or (layout.belts.is_empty() and layout.presses.is_empty()):
		return at
	var local := d._arena.to_local(at)
	var flat := Vector2(local.x, local.z)
	if not layout.on_machine(flat, RunDirector.MACHINE_CLEAR):
		return at
	for ring in range(1, 16):
		for step in 16:
			var angle := TAU * float(step) / 16.0
			var tried := flat + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(tried, RunDirector.MACHINE_CLEAR) and not layout.on_machine(tried, RunDirector.MACHINE_CLEAR):
				return d._arena.to_global(Vector3(tried.x, at.y, tried.y))
	return at


## Rules §8т.4 (task 21, idea 4) with §8яв.2-2в (task 24): tier 2's roles of a
## fighting room of `type` (not the vents'), as it begins - {type, ordinal,
## assigned, fixers, fused, fused_spots}. The guarantee's roles first
## (Workforce.assign: the run's unmet ones this room must bring, by the
## fighting rooms of tier 2 left before the Brigade on the worst path still
## possible); then the shares (§8як.17: the fixers by the jumper's -
## TierPlan.jumper_room, 1..roles/jumper_max; the fused by the kamikaze's -
## TierPlan.kamikaze_room, roles/kamikaze_count where the room has the
## workshops' machines, one a rail) - a role the run has not met and this room
## was not assigned none of them (one new a room). §8т.7: the presses and the
## shares' fixers and fused no more than t2/red_max red sources - an assigned one
## never cut, the fused cut first, then the fixers (the lead). An assigned fused
## with no machine's spot stands at a wall (§8т.2).
func _workshop_roles(type: StringName, layout: RoomLayout, rng: RandomNumberGenerator, second_half: bool = false) -> Dictionary:
	var ordinal := _fighting_ordinal()
	var left := Workforce.rooms_left(d.run.tier, d.run.room, d.run.path, d.run.vent_offer)
	var machine_spots := Workshops.fused_spots(layout, 1, d.run.rng(RunDirector.STREAM_TIER + 11))
	var assigned := Workforce.assign(d.run.met_roles, ordinal, left, not machine_spots.is_empty())
	if Workforce.mix_on():
		return _mix_roles(type, layout, ordinal, left, assigned, not machine_spots.is_empty(), second_half)
	var fixers := 0
	var fused := 0
	# §8як.17: the fixer by the jumper's share, the fused by the kamikaze's.
	if TierPlan.jumper_room(ordinal):
		fixers = rng.randi_range(1, maxi(roundi(TierPlan.tuned(&"roles/jumper_max")), 1))
	if TierPlan.kamikaze_room(ordinal, second_half) and not Workshops.fused_machines(layout).is_empty():
		fused = maxi(roundi(TierPlan.tuned(&"roles/kamikaze_count")), 0)
	if not d.run.met_roles.has(Tiers.FIXER) and not assigned.has(Tiers.FIXER):
		fixers = 0
	if not d.run.met_roles.has(Tiers.FUSED) and not assigned.has(Tiers.FUSED):
		fused = 0
	# §8т.7: the red sources - the assigned ones first and never cut, the presses,
	# then the random fixers, then the random fused.
	var sure_fixers := 1 if assigned.has(Tiers.FIXER) else 0
	var sure_fused := 1 if assigned.has(Tiers.FUSED) else 0
	var red := maxi(roundi(Tiers.knob("red_max", d.run.level)) - layout.presses.size() - sure_fixers - sure_fused, 0)
	var more_fixers := mini(maxi(fixers - sure_fixers, 0), red)
	red -= more_fixers
	var more_fused := mini(maxi(fused - sure_fused, 0), red)
	fixers = sure_fixers + more_fixers
	fused = sure_fused + more_fused
	var spots := Workshops.fused_spots(layout, fused, d.run.rng(RunDirector.STREAM_TIER + 10))
	if spots.size() < sure_fused:
		spots.append_array(Workforce.wall_spots(layout, sure_fused - spots.size(), d.run.rng(RunDirector.STREAM_TIER + 12)))
	# The lead: no machine's spot, no wall's - he stays unmet and the next fighting
	# room is assigned him again; the last one before the Brigade any free floor.
	if spots.size() < sure_fused and left <= 1:
		spots.append_array(Workforce.floor_spots(layout, sure_fused - spots.size(), d.run.rng(RunDirector.STREAM_TIER + 13)))
	return {"type": type, "ordinal": ordinal, "assigned": assigned, "fixers": fixers, "fused": spots.size(), "fused_spots": spots}


## Rules §8яв.2б.1 (task 30.12, `t2/mix` 1) with §8як.9 (the fused the
## workshops' healer): the fixers and the fused of a fighting room of tier 2 -
## the met fused in every room, one (in the second half t2/fused_late 2), at a
## machine's spot (Workshops.fused_spots) or else at a wall (Workforce.wall_spots,
## the nearest the room's middle), apart; the met fixers t2/fixers_met; the
## guarantee's one of each (`assigned`) sure. Under t2/red_max: the guarantee's,
## the presses, the fused, the fixers - cut from the end. The guarantee's fused
## with neither spot in the last room before the Brigade on any free floor (§8т.2).
func _mix_roles(type: StringName, layout: RoomLayout, ordinal: int, left: int, assigned: Array[StringName], _spot_here: bool, second_half: bool) -> Dictionary:
	var sure_fixers := 1 if assigned.has(Tiers.FIXER) else 0
	var sure_fused := 1 if assigned.has(Tiers.FUSED) else 0
	var fused := sure_fused
	if sure_fused == 0 and d.run.met_roles.has(Tiers.FUSED):
		fused = maxi(roundi(Tiers.tuned(&"t2/fused_late")), 1) if second_half else 1
	var fixers := sure_fixers
	if d.run.met_roles.has(Tiers.FIXER) or sure_fixers > 0:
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
## roles of `roles` (_workshop_roles) - the director's and the tests' (the
## guarantee's 500 seeds) one way. `density`: the room's decree's
## (Decree.wave_density), times tier 2's late one; its compose() last (§8ям.12а).
func _tier_waves(type: StringName, second: bool, rng: RandomNumberGenerator, roles: Dictionary, density: float = 1.0) -> Array:
	_crowd = false
	# §8ях (task 71, S8): the chief's room - his one wave, no decree's.
	if ChiefRoom.is_chief(d.run.tier.rooms[d.run.room - 1]):
		return ChiefRoom.waves()
	var workers := not roles.is_empty()
	var elite_role := Workforce.elite_role(second, d.run.met_roles, rng, type == TierPlan.ELITE) if workers else TierPlan.elite_role(second, rng, mini(d.run.level, 1))
	# Rules §8в.15 (R-52): 1-2 kamikazes or jumpers in the last wave, drawn only with the knob on.
	var specials := TierPlan.late_specials(type, second, rng)
	# Rules §8ж.3 (task 14): the brute from the first fight on.
	# Task 68.2: the ramp (tier 2's late step with it off), the full elite, the ambush.
	# Task 78.2: wave/count_scale above 1 (the house's growth, HOUSE_STAGE) - more in creeps' places; below 1 the cut at the end.
	var scale := HOUSE_STAGE.count_scale(d.run.level, _fighting_ordinal())
	var rows := TierPlan.waves_of(type, second or TIER_WAVE.full_elite(type), true, d.run.path, elite_role, specials, d.run.level, TIER_WAVE.density(d.run.tier, _fighting_ordinal(), _late_density()) * density * maxf(scale, 1.0))
	if TIER_WAVE.is_ambush(type):
		rows = TIER_WAVE.ambush(rows, d.run.level)
	# Rules §8як.17: the rare roles by their shares of the tier's fighting rooms (a
	# stream of their own: the room's other draws as they were); on tier 2's
	# workshops the healer's only (its inspector) - none with §8яв.2б.1's mix
	# (the inspector one a wave by its rule, Workforce.compose_mix).
	if not (workers and Workforce.mix_on()):
		rows = TierPlan.role_shares(rows, _fighting_ordinal(), second, d.run.rng(RunDirector.STREAM_TIER + 14), workers)
	# Rules §8ят: tier 1's soft room - the brute's, the jumper's and the kamikaze's places creeps (the count as it was).
	if TierPlan.SOFT_START.covers(d.run.level, _fighting_ordinal()):
		rows = TierPlan.SOFT_START.creeps_only(rows)
	if workers:
		rows = _with_workshop_roles(rows, roles)
	# §8ям.12а: the room's decree's own waves in their place (Тяжёлое решение's heavies).
	if d._decree != null:
		rows = d._decree.compose(rows, d.run.level)
	# §8ян.9 (33.13): wave/count_scale of each wave, off its mass, by the room's own draw.
	var thin := RandomNumberGenerator.new()
	thin.seed = hash([d.run.run_seed, d.run.level, d.run.room, &"count_scale"])
	return WAVE_THINNING.apply(rows, scale, thin)


## §8ял.6 (the author after task 30: «врагов бы ещё чуть больше в конце»): the
## waves of a fighting room of tier 2 after the tier's first rest (the middle
## one: room 0's stairs are no room of the plan) t2/late_density times larger
## (TierPlan.waves_of); 1 elsewhere - tier 1, before that rest.
func _late_density() -> float:
	if d.run == null or d.run.level < 2 or d.run.tier == null:
		return 1.0
	for index in mini(d.run.room - 1, d.run.tier.size()):
		if d.run.tier.rooms[index]["type"] == TierPlan.REST:
			return Tiers.knob("late_density", d.run.level)
	return 1.0


## §8т.4 with §8яв.2-2в: the waves of `rows` with the workshops' roles of
## `roles` (_workshop_roles): tier 2's workers (Workforce.compose - the swap,
## the inspector's slot, the new roles not assigned shock-workers, the assigned
## put in), the fixers in the second wave (the first of one); the run has met
## them all now (the fused too).
func _with_workshop_roles(rows: Array, roles: Dictionary) -> Array:
	var assigned: Array[StringName] = roles.get("assigned", [] as Array[StringName])
	var fixers := int(roles.get("fixers", 0))
	if Workforce.mix_on():
		# §8яв.2б.1: the fixers and the fused in shock-workers' places, the share after.
		rows = Workforce.compose_mix(rows, int(roles.get("ordinal", 1)), d.run.met_roles, assigned, fixers, int(roles.get("fused", 0)))
		fixers = 0
	else:
		rows = Workforce.compose(rows, roles.get("type", TierPlan.FIGHT), int(roles.get("ordinal", 1)), d.run.met_roles, assigned)
	if fixers > 0 and not rows.is_empty():
		var wave: Array = rows[mini(1, rows.size() - 1)]
		for index in fixers:
			wave.append({"role": Tiers.FIXER, "elite": false})
	# §8ях.3 (task 71, S10): tier 3's roles - but «Пневмопочта», its tier 2's workers; task 105.4 tier 4's (TierForce).
	rows = TierForce.compose(rows, d.run.level, d.run.path, int(roles.get("ordinal", 1)), bool(roles.get("second_half", false)), d._arena.layout if d._arena != null else null, d._decree != null)
	_crowd = TierForce.crowd_room
	for role: StringName in Workforce.roles_of(rows):
		if Tiers.NEW_ROLES.has(role):
			d.run.met_roles[role] = true
	if int(roles.get("fused", 0)) > 0:
		d.run.met_roles[Tiers.FUSED] = true
	return rows


## §13.11 (tasks 52, 76.2): the room's music in its info - `music` its tier's fight
## track (tier 3: the room's own, MusicVariants.enter), `music_at` the second its
## fight begins it at (MusicEntry; -1 a boss's, the chief's, a room with no fight),
## `crowd` a crowded room of tier 3 (its waves composed as the typists' or the dense
## room, «Аврал» - MusicVariants.crowded), `chief` «Начальник отдела»'s (ChiefRoom).
func _music_marks(type: StringName, slot: Dictionary, decree: StringName, is_fight: bool) -> Dictionary:
	var chief := ChiefRoom.is_chief(slot)
	var crowd := is_fight and MusicVariants.crowded(_crowd and TierPlan.FIGHTING.has(type), decree)
	var music := MusicVariants.enter(d.run, crowd)
	var at := MusicEntry.enter(music) if is_fight and type != TierPlan.BOSS and not chief else -1.0
	return {"music": music, "music_at": at, "crowd": crowd, "chief": chief}


## §8т.2: the room's fused at their spots (RoomLayout.fused_spots), facing its
## middle - in the room's count from its first wave (WaveDirector.adopt).
func _place_fused(layout: RoomLayout) -> void:
	# §8ях.3 (task 73.2): tier 3 («Учреждение») has no enemies of tiers 1-2 - no fused; nor tier 4 (105.4).
	if d.run.level >= 3 or layout.fused_spots.is_empty() or not d._enemy_scenes.has(Tiers.FUSED):
		return
	var parent: Node = d._waves.spawn_parent if d._waves.spawn_parent != null else d._waves
	for spot in layout.fused_spots:
		var fused := d._enemy_scenes[Tiers.FUSED].instantiate() as Node3D
		if fused == null:
			continue
		var at := d._arena.to_global(Vector3(spot.x, 0.0, spot.y))
		fused.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		if fused.has_method(&"setup"):
			fused.call(&"setup", d._player, d._arena.nav)
		parent.add_child(fused)
		if fused.has_method(&"face"):
			fused.call(&"face", (Vector3.ZERO - Vector3(spot.x, 0.0, spot.y)).normalized())
		d._waves.adopt(fused)


## A rest of the tier (rules §8а.2): psychosis taken off, `tier/rest_heal`, the door open.
func _tier_rest() -> void:
	d.run.rests_taken += 1
	# Rules §8в.12: in the loop the rest before the boss takes nothing.
	var taken := d._drum.relieve_rest(d.room_type() == TierPlan.REST_BOSS) if d._drum != null else 0.0
	_rest_caption(_heal_told(TierPlan.tuned(&"tier/rest_heal")), taken)
	d._open_doors()


## Rules §8ч.2: a fused switched off at the room's end (no death of his) - his card.
func _open_fused_cards() -> void:
	for node in d.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Fused and not (node as Fused).powered:
			Archive.open_card(Fused.ROLE)
			return


## Elites of the tier not killed yet: alive in the room, and one in every elite room ahead.
func _tier_elites_ahead() -> int:
	var count := 0
	for enemy in d._waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	for room in range(d.run.room + 1, d.run.tier.size() + 1):
		if d.run.tier.type_of(room) == TierPlan.ELITE:
			count += 1
	return count
