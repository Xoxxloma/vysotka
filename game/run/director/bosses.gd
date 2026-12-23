## The tiers' bosses and the roof: the boss's room (BossRoom, by the level's BossDef) made and its hooks called, the
## boss's scrap, the tier won, the trophy; the roof's core and the horde it calls; the entrances called for on the
## stage (StageCue). RunDirector's part (RunContext.bosses): its state its own, the roof's waves too.
extends Node

## Rules §8с.1: «ЯРУС ПРОЙДЕН» as the run goes on past a tier's boss.
const CAPTION_TIER_DONE := &"END_VICTORY"
const STAGE_CUE := preload("res://core/stage_cue.gd")

var d: RunDirector
var ctx: RunContext
## Rules §8б.17: the boss's phase its scrap is paid up to.
var _paid_phase: int = 1
## Rules §8о.4, §8у.7, §8ф.5: the last entrance called for (its show the stage's).
var _entrance: STAGE_CUE
## Rules §8ф: the roof's core.
var _core: HouseCore
## §8ф.5: the roof's fight begun (the core and the antennas counted).
var _roof_live: bool = false
## §8х: the run's end held after the core's fall (RunDirector.hold_roof) and how the roof ended (finish_roof).
var roof_held: bool = false
var _roof_end: StringName = &""
## Rules §8ф: the horde's waves the roof's core calls in turn (roof_waves) and the next of them;
## §8ф.5: the room's waves waiting for its entrance's end.
var _roof_rows: Array = []
var _roof_wave: int = 0
var _roof_waves_due: Array[WaveDef] = []
## The roof's fight under way: a timer or an entrance of an older one finds a newer ticket and does nothing.
var _roof_ticket: int = 0
## The boss's room in progress (its BossDef's rules); null outside a boss's room.
var _room: BossRoom


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "BossesPart"


## The boss's room of the level in progress begins (its BossDef's room script on a port to the run), or none for
## another room (`boss` false).
func open_room(boss: bool) -> BossRoom:
	_room = BossRoom.make(Tiers.def(d.run.level).boss, _port()) if boss else null
	if _room != null and not ctx.waves.enemy_spawned.is_connected(_on_spawned):
		ctx.waves.enemy_spawned.connect(_on_spawned)
	return _room


## A body of the room's waves has come in: the boss's room's word on it.
func _on_spawned(body: Node3D) -> void:
	if _room != null:
		_room.on_spawned(body as Actor)


## The boss's room in progress; null outside one.
func room() -> BossRoom:
	return _room


## What the boss's room reaches of the run (BossRoom.port).
func _port() -> BossRoom.BossPort:
	var port := BossRoom.BossPort.new()
	port.run = d.run
	port.arena = ctx.arena
	port.waves = ctx.waves
	port.hero = ctx.hero
	port.house = ctx.house
	port.enemy_scenes = ctx.enemy_scenes
	port.on_warm = ctx.warm_scene
	port.on_tuned = d.tuned
	port.on_entrance = _call_entrance
	port.on_seed_bodies = seed_bodies
	port.on_watch_scrap = _watch_scrap
	port.on_pay_scrap = _pay_scrap
	port.on_floor_spot = _floor_spot
	port.on_house_answer = _house_answer
	port.on_extras = brigade_extras
	port.on_roof_waves = roof_waves
	port.on_roof_fight = start_roof_fight
	port.on_roof_intro = start_roof_intro
	return port


## §8ц.2: the `key` of the run's answer of the house of `kind` (HouseMemory's kinds); "" none.
func _house_answer(kind: StringName, key: String) -> String:
	if d.run == null:
		return ""
	for answer: Dictionary in d.run.house_answers:
		if answer["kind"] == kind:
			return str(answer.get(key, ""))
	return ""


## §8ц.1: the run ends in the boss's room - what its room keeps of the fight.
func on_run_closed() -> void:
	if _room != null:
		_room.on_run_closed()


## §8у.14: the room's enemies besides its boss's body - alive (under their mark too) or still to come in (everyone
## of the waves but the boss itself).
func brigade_extras() -> int:
	var count := ctx.waves.pending_count()
	for enemy in ctx.waves.get_enemies():
		if is_instance_valid(enemy) and not (enemy is Actor and (enemy as Actor).has_trait(Traits.BOSS_BODY)):
			count += 1
	return count


## Rules §8ф: the roof's fight - the horde's waves of tier 2 (its second half,
## the path's creeps, the workshops' shock-workers and a fixer, as §8ф.3 has the
## core call them).
func roof_waves(rng: RandomNumberGenerator) -> Array:
	var rows := TierPlan.waves_of(Tiers.HORDE, true, true, d.run.path, Workforce.elite_role(true, {Roles.WELDER: true, Roles.LOADER: true, Roles.FIXER: true}, rng), [], 2)
	# §8яв.2: tier 2's workers, a fixer in the second wave.
	rows = Workforce.swap(rows)
	if rows.size() >= 2:
		(rows[1] as Array).append({"role": Roles.FIXER, "elite": false})
	# §8ф.7: a wave no bigger than the roof holds (roof/alive_max).
	var most := roundi(Tuning.f(&"roof/alive_max", HouseCore.TUNING[&"roof/alive_max"]))
	for wave: Array in rows:
		if wave.size() > most:
			wave.resize(most)
	_roof_rows = rows
	_roof_wave = 1
	return rows


## Rules §8ф.3: the core at its kit's front, facing the roof,
## and its three antennas - all in the room's count (the drum works between the
## waves); it calls the waves and raises the antennas again through the director.
## Not `live` (§8ф.5): the entrance first, `due` the room's waves its end starts.
func start_roof_fight(live: bool, due: Array[WaveDef] = []) -> void:
	_roof_waves_due = due
	# Rules §8яа.5: the roof's floor (the stage past the last tier).
	if ctx.drum != null:
		ctx.drum.raise_floor_to(PsychosisLoop.tuned(&"psychosis/floor_roof"))
	roof_held = false
	_roof_end = &""
	_roof_live = live
	_roof_ticket += 1
	var parent: Node = ctx.waves.spawn_parent if ctx.waves.spawn_parent != null else ctx.waves
	var scene := load(HouseCore.SCENE) as PackedScene
	_core = scene.instantiate() as HouseCore if scene != null else null
	if _core == null:
		return
	var at := ctx.arena.to_global(Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y))
	_core.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	_core.setup(ctx.hero, ctx.arena.nav)
	parent.add_child(_core)
	_core.face(Vector3.BACK)
	_core.call_wave = roof_call_wave
	_core.raise_antenna = raise_antenna
	_core.fell.connect(on_core_fell)
	_core.held = not live
	if live:
		ctx.waves.adopt(_core)
	for spot in RoofRoom.ANTENNAS:
		var spot_at := ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))
		_core.antenna_spots.append(spot_at)
		_core.add_antenna(raise_antenna(spot_at, 1.0))


## §8ф.3: an antenna at `at` (world, on the floor) with `share` of its health,
## in the room's count.
func raise_antenna(at: Vector3, share: float) -> RoofAntenna:
	var scene := load(RoofAntenna.SCENE) as PackedScene
	var antenna := scene.instantiate() as RoofAntenna if scene != null else null
	if antenna == null:
		return null
	var parent: Node = ctx.waves.spawn_parent if ctx.waves.spawn_parent != null else ctx.waves
	antenna.hp_share = share
	antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	antenna.setup(ctx.hero, ctx.arena.nav)
	parent.add_child(antenna)
	if _roof_live:
		ctx.waves.adopt(antenna)
	return antenna


## Rules §8ф.5: the roof's entrance over the core held - the spire's board, the Housekeeper's line; the fight
## from its end (at once with no stage to play it).
func start_roof_intro() -> void:
	var cue := STAGE_CUE.new(STAGE_CUE.ROOF)
	cue.actor = _core
	cue.board = roof_board()
	var ticket := _roof_ticket
	cue.finished.connect(func(_skipped: bool) -> void: _begin_roof_fight(ticket))
	_call_entrance(cue)


## An entrance called for (§8о.4, §8у.7, §8ф.5): the hero its, up to the stage; nobody took it - it passed.
func _call_entrance(cue: STAGE_CUE) -> void:
	cue.hero = ctx.hero
	_entrance = cue
	d.stage_due.emit(cue)
	if not cue.taken():
		cue.pass_by()


## An entrance playing now (its call taken and still playing).
func entrance_running() -> bool:
	return _entrance != null and _entrance.is_running()


## §8ф.5: the entrance over - the roof's first wave, the core and its antennas
## into the room's count, the core let go, the board back to its notices.
func _begin_roof_fight(ticket: int) -> void:
	if ticket != _roof_ticket or d.state != RunDirector.State.FIGHT or not d.on_roof() or _roof_live:
		return
	_roof_live = true
	ctx.waves.start(_roof_waves_due, ctx.arena, ctx.hero, d.run.rng(RunState.STREAM_SPAWNS))
	_roof_waves_due = []
	if house_core() != null:
		ctx.waves.adopt(_core)
		_core.held = false
		for antenna in _core.standing():
			ctx.waves.adopt(antenna)
	var board := roof_board()
	if board != null:
		board.still = false
	ctx.fight.update_drum()


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return _core if _core != null and is_instance_valid(_core) else null


## §8ф.3: the spire's board on the roof; null elsewhere.
func roof_board() -> LedBoard:
	if ctx.arena == null or ctx.arena.layout == null or ctx.arena.layout.id != RoofRoom.ID:
		return null
	return RoofLook.board_of(ctx.arena)


## §8ф.7: the core's call - the next wave of the roof's horde, whole, through
## the ways in; none (0) while it would bring the roof's enemies past
## roof/alive_max (the core asks again soon). The enemies sent.
func roof_call_wave() -> int:
	if _roof_rows.is_empty() or d.state != RunDirector.State.FIGHT:
		return 0
	var rows: Array = _roof_rows[_roof_wave % _roof_rows.size()]
	var scenes: Array[PackedScene] = []
	for enemy: Dictionary in rows:
		var scene: PackedScene = ctx.enemy_scenes.get(enemy["role"])
		if scene != null:
			scenes.append(scene)
	if scenes.is_empty() or roof_alive() + scenes.size() > roundi(Tuning.f(&"roof/alive_max", HouseCore.TUNING[&"roof/alive_max"])):
		return 0
	ctx.waves.send_in(scenes)
	_roof_wave += 1
	# §8ф.9: «Крыша · волна N» - the first wave 1, each call one more.
	Events.wave_started.emit(house_core().waves_called + 1 if house_core() != null else _roof_wave, -1)
	return scenes.size()


## §8ф.7: the roof's enemies alive (its waves', those on their way in too), the
## core and its antennas not counted.
func roof_alive() -> int:
	var count := ctx.waves.pending_count()
	for enemy in ctx.waves.get_enemies():
		if is_instance_valid(enemy) and not (enemy is HouseCore or enemy is RoofAntenna):
			count += 1
	return count


## Rules §8ф.4 with §8х.10: the core fell - every enemy of the roof drops (no
## kill of the hero's, no scrap), the beams and the zones gone, the waves
## stopped; the pass counted; core_fell (and Events.roof_core_fell); the run
## won roof/fall_sec later unless held (hold_roof).
func on_core_fell(core: HouseCore) -> void:
	if d.state != RunDirector.State.FIGHT or not d.on_roof():
		return
	d.set_state(RunDirector.State.CLEARED)
	for enemy in ctx.waves.get_enemies():
		if enemy == core or not is_instance_valid(enemy):
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and not health.is_dead():
			var drop := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, HouseCore.FALL_TAG)
			drop.true_damage = true
			health.apply_hit(drop)
	for beam in d.get_tree().get_nodes_in_group(RoofBeam.GROUP):
		(beam as RoofBeam).cancel()
	for zone in d.get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	ctx.waves.stop()
	ctx.fight.update_drum()
	# §8ф.4: the city goes dark from the spire, the board types «ПОРЯДОК…» and goes out.
	RoofLook.go_dark(ctx.arena, d.tuned(&"roof/fall_sec"))
	var passes := MetaStore.add_pass()
	Upgrades.LEVELS.note_win(d.run.level, true)
	var spots := roof_spots()
	var info := {
		"passes": passes, "breakthroughs": MetaStore.breakthroughs(),
		"light": spots.get("light", Vector3.ZERO), "hatch": spots.get("hatch", Vector3.ZERO),
	}
	roof_held = false
	_roof_ticket += 1
	var ticket := _roof_ticket
	d.core_fell.emit(passes, info["breakthroughs"], info["light"], info["hatch"])
	Events.roof_core_fell.emit(info.duplicate())
	if roof_held:
		return
	d.get_tree().create_timer(maxf(d.tuned(&"roof/fall_sec"), 0.0), false).timeout.connect(func() -> void:
		if ticket == _roof_ticket and not roof_held and d.state == RunDirector.State.CLEARED and d.on_roof():
			win_tier())


## §8х: the roof's end - `end` (&"scene", &"wake", &"stay"); the run won now.
func finish_roof(end: StringName) -> void:
	if not d.on_roof() or d.state != RunDirector.State.CLEARED:
		return
	_roof_end = end
	_roof_ticket += 1
	win_tier()


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return _roof_end


## §8х.10: the roof's two places (RoofRoom.spots): {light, hatch}; {} off the roof.
func roof_spots() -> Dictionary:
	if ctx.arena == null or ctx.arena.layout == null or ctx.arena.layout.id != RoofRoom.ID:
		return {}
	return RoofRoom.spots(ctx.arena)


## The boss's room's bodies that take a seed (Boss.seed_with and the like) seeded by the run's stream of the
## bosses' choices: the same seed, the same fight.
func seed_bodies() -> void:
	for enemy in ctx.waves.get_enemies():
		if is_instance_valid(enemy) and enemy.has_method(&"seed_with"):
			enemy.call(&"seed_with", d.run.rng(BossRoom.STREAM_BOSS).randi())


## Events.boss_fell: its room's word on the fall (BossRoom.after_fall); the tier won when its fight is on.
func on_boss_fell(boss: Actor) -> void:
	if _room != null:
		_room.after_fall(boss)
	if d.run != null and ctx.plan != null and d.room_type() == Tiers.BOSS and d.state == RunDirector.State.FIGHT:
		win_tier()


## The free floor nearest `at` a find may lie on (the world; upgrade_spot's).
func _floor_spot(at: Vector3) -> Vector3:
	var local := ctx.arena.to_local(at)
	var spot := d.upgrade_spot(Vector2(local.x, local.z))
	return ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))


## Rules §8б.17: the Trio's or the Brigade's phases paid in scrap as
## they come - each one crossed from phase 1 (the Brigade may leap two at once).
func _watch_scrap(boss: Node) -> void:
	_paid_phase = 1
	var paid := Callable(self, &"_on_boss_phase")
	if not boss.is_connected(&"phase_changed", paid):
		boss.connect(&"phase_changed", paid)


func _on_boss_phase(phase: int) -> void:
	while _paid_phase < phase:
		_paid_phase += 1
		_pay_scrap(StringName("phase_%d" % _paid_phase))


## §8б.17: reward/scrap_boss_phase (tier 2 ×t2/scrap, half up) at once and kept if
## he dies: «Старьёвщик» on it (_add_scrap), no psychosis multiplier and so no
## «Навар»; «ЛОМ +N» as a room's scrap; Events.boss_scrap for the record.
func _pay_scrap(at: StringName) -> void:
	if d.run == null or ctx.plan == null or d.room_type() != Tiers.BOSS:
		return
	var scrap := roundi(ctx.rewards.tier_scrap(TierRewards.tuned(&"reward/scrap_boss_phase")))
	if scrap <= 0:
		return
	ctx.rewards.give(TierRewards.SCRAP, scrap)
	Events.boss_scrap.emit(at, scrap)


## Rules §8а.15: the boss is down the chute - «ЯРУС ПРОЙДЕН». Rules §8с.1: the
## run's last boss (is_last_boss) ends it; a boss before it opens its room's
## doors - up the stairs to the next tier (_on_door_entered).
func win_tier() -> void:
	var last := d.is_last_boss()
	# Rules §8в.12 (§8с.7: at the run's last boss only): the boss dead, the loop's
	# accumulated psychosis is 0 - when the run goes on, it goes on with it.
	# §8яа.5: with the floor, every boss down - psychosis to the floor.
	if ctx.drum != null and d.room_type() == Tiers.BOSS and (last or ctx.drum.floor_on()):
		ctx.drum.clear_psychosis()
	# Rules §8л.3: the first win over the boss of tier 1 opens «ярус 2»; §8ф.8: the
	# last tier's opens the roof (none past the roof).
	if d.room_type() == Tiers.BOSS and not d.on_roof():
		MetaPerks.open_tier(d.run.level + 1)
		# The win kept (the opening of the cards' levels), the run's bosses counted.
		Upgrades.LEVELS.note_win(d.run.level)
		d.run.bosses_won += 1
	ctx.waves.stop()
	_drop_strays()
	if not last and d.room_type() == Tiers.BOSS:
		d.set_state(RunDirector.State.CLEARED)
		Events.caption_requested.emit(Strings.of(CAPTION_TIER_DONE), Events.CAPTION_INFO)
		# Rules §8щ.1: the run goes on - the boss's trophy.
		_drop_trophy()
		d.open_doors()
		return
	ctx.endings.close_run(true)
	d.set_state(RunDirector.State.VICTORY)
	d.run_ended.emit(d.summary())


## The enemies of the room no wave brought (the Trio's own: her whistle's and
## her check's creeps, the phantoms with them - Boss._call_creeps): they go with
## the boss. The run goes on after her fall (§8с); left there, they would pin the
## hero by the door to the stairs.
func _drop_strays() -> void:
	for node in d.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node is Boss or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		node.queue_free()


## Rules §8щ.1: the boss down and the run going on - its trophy (AugmentPickup.trophy, cold white, «ТРОФЕЙ») where
## its room says (BossRoom.trophy_spot: the Trio's by her body, the Brigade's by its foreman, the Kadrovik's before
## his desk once he is gone); on a spot of free floor the camera sees, off the machines (upgrade_spot). E - one of
## its trophies (BossDef.trophies) into its boss's slot of the drum, no chamber chosen (§8яф.2).
func _drop_trophy() -> void:
	ctx.doors.trophy_dropped()
	if d.tuned(&"trophy/drop") < 0.5 or not d.has_drum() or not d.rewards_on() or _room == null:
		return
	if _room.def.trophies.is_empty():
		return
	var waits := _room.trophy_waits_for()
	if waits != null:
		waits.tree_exited.connect(_lay_trophy_after.bind(ctx.arena, _room.trophy_spot()), CONNECT_ONE_SHOT)
		return
	_lay_trophy(_room.trophy_spot())


## The body the trophy waited for gone: the trophy at `spot` - while the hero is still in the boss's room.
func _lay_trophy_after(arena: Node3D, spot: Vector3) -> void:
	if not is_instance_valid(arena) or arena != ctx.arena or d.room_type() != Tiers.BOSS or d.state != RunDirector.State.CLEARED:
		return
	_lay_trophy(spot)


## The trophy's case on free floor by `fell`.
func _lay_trophy(fell: Vector3) -> void:
	var local := ctx.arena.to_local(fell)
	var spot := d.upgrade_spot(Vector2(local.x, local.z))
	var pickup := AugmentPickup.new()
	pickup.trophy = true
	pickup.name = "Trophy"
	pickup.position = Vector3(spot.x, 0.0, spot.y)
	ctx.arena.add_child(pickup)
	pickup.taken.connect(ctx.rewards.on_augment_pickup_taken)
	ctx.rewards.add_augment_pickup(pickup)
	d.trophy_dropped.emit(pickup)


## The boss's trophy lying in the room, not opened yet; null none.
func trophy_pickup() -> AugmentPickup:
	for pickup in d.get_augment_pickups():
		if pickup.trophy:
			return pickup
	return null
