## The tiers' bosses and the roof: the Trio's fight and fall, tier 2's Brigade and its stand-in, the roof's core and the horde it calls, the trophy.
## RunDirector's part (RunContext.bosses): its state its own, the roof's waves too.
extends Node

## The boss's own choices of her personalities (Boss.seed_with, game-developer2).
const STREAM_BOSS := 5
## Rules §8с.1: «ЯРУС ПРОЙДЕН» as the run goes on past a tier's boss.
const CAPTION_TIER_DONE := &"END_VICTORY"
## §8яф.22: the Kadrovik's case this far before his desk's spot (his body and the step to it: Kadrovik.desk_front).
const KADR_FRONT := 2.2
const KADR_LINES := preload("res://enemies/kadr_lines.gd")
const CARD_LEVELS := preload("res://run/card_levels.gd")

var d: RunDirector
var ctx: RunContext
## Rules §8б.17 (task 44.4): the boss's phase its scrap is paid up to.
var _paid_phase: int = 1
## Rules §8у.7: the Brigade's entrance.
var _brigade_intro: BrigadeIntro
## Rules §8о.4: the Trio's entrance.
var _boss_intro: BossIntro
## Rules §8ф (task 21): the roof's core.
var _core: HouseCore
## §8ф.5: the roof's entrance; the fight begun (the core and the antennas counted).
var _roof_intro: RoofIntro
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
## Rules §8щ.1: where the boss fell (its trophy there).
var _boss_fell_at: Vector3 = Vector3.INF


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "BossesPart"


## §8ц.1: the formation that hurt the hero most in the Brigade's fight, the
## house's flag (as it falls, or as the run ends in its fight).
func keep_brigade(brigade: Node) -> void:
	if not HouseMemory.enabled() or not is_instance_valid(brigade) or brigade is not Brigade:
		return
	var worst := (brigade as Brigade).worst_form()
	if worst != "":
		HouseMemory.keep_brigade(worst)


## The boss (rules §7а) in one wave - the scene setup() gave the role &"boss",
## else BOSS_SCENE_PATH; while there is none, an elite brute with four creeps
## stands in for it.
func boss_waves() -> Array:
	if ctx.warm_scene(RunDirector.BOSS, RunDirector.BOSS_SCENE_PATH) != null:
		return [[{"role": RunDirector.BOSS, "elite": false}]]
	var wave: Array = [{"role": Roles.BRUTE, "elite": true}]
	for i in 4:
		wave.append({"role": Roles.CREEP, "elite": false})
	return [wave]


## Rules §8у (task 21): the Brigade (Brigade) in one wave of one, at the arena's
## spawn point.
func brigade_wave() -> Array:
	ctx.warm_scene(Brigade.ROLE, Brigade.SCENE)
	var spawned := ctx.waves.enemy_spawned
	if not spawned.is_connected(on_brigade_spawned):
		spawned.connect(on_brigade_spawned)
	return [[{"role": Brigade.ROLE, "elite": false}]]


## §8у.13: the Brigade's breaks in phases 2-3 let in its Stakhanovites (the
## role «shock», game-developer's; creeps while there is none) by the wave
## director's send_in (none without it).
func on_brigade_spawned(enemy: Node3D) -> void:
	if enemy is Brigade:
		(enemy as Brigade).call_in = brigade_call_in
		# Its draws the run's: the same seed, the same fight (QA, seed 21804).
		(enemy as Brigade).seed_rng(hash([d.run.run_seed, &"brigade"]))
		# Rules §8ц.2: the house remembers the formation that hurt most; §8ц.1
		# the one that hurts most this time kept as it falls.
		(enemy as Brigade).remembered = ctx.talks.house_brigade()
		(enemy as Brigade).fell.connect(keep_brigade.bind(enemy))
		# Rules §8ч.2 (task 21): its card at its fall.
		(enemy as Brigade).fell.connect(func() -> void: Archive.open_card(Brigade.ROLE))
		# Rules §8б.17 (task 44.4): its phases and its fall paid in scrap.
		_watch_scrap(enemy)
		(enemy as Brigade).fell.connect(_pay_scrap.bind(&"fall"))
		SfxPlayer.ENEMY.listen_brigade(enemy)  # Task 47.7: its sounds by its signals.
		# Rules §8у.7: its entrance as it comes in.
		if d.tuned(&"boss2/intro") >= 0.5:
			if _brigade_intro != null and is_instance_valid(_brigade_intro):
				_brigade_intro.queue_free()
			_brigade_intro = BrigadeIntro.new()
			d.add_child(_brigade_intro)
			_brigade_intro.start(enemy as Brigade, ctx.hero)


func brigade_call_in(count: int) -> void:
	var scene: PackedScene = ctx.enemy_scenes.get(&"shock", ctx.enemy_scenes.get(Roles.CREEP))
	if scene == null or not ctx.waves.has_method(&"send_in"):
		return
	# §8у.14: no more than t2boss/extras_max of them alive or on their way in.
	var room := roundi(Brigade.tuned(&"t2boss/extras_max")) - brigade_extras()
	var scenes: Array[PackedScene] = []
	for i in mini(count, maxi(room, 0)):
		scenes.append(scene)
	ctx.waves.call(&"send_in", scenes)


## §8у.14: the Brigade's Stakhanovites in the room - alive (under their mark too)
## or still to come in (everyone of the waves but the Brigade itself).
func brigade_extras() -> int:
	var count := ctx.waves.pending_count()
	for enemy in ctx.waves.get_enemies():
		if is_instance_valid(enemy) and not enemy is Brigade:
			count += 1
	return count


## Rules §8ф (task 21, idea 6, slice A): the roof's fight till the core's (slice
## B) - the horde's waves of tier 2 (its second half, the path's creeps, the
## workshops' shock-workers and a fixer, as §8ф.3 has the core call them).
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


## Rules §8ф.3 (task 21, idea 6): the core at its kit's front, facing the roof,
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


## Rules §8ф.5 (task 21): the roof's entrance (RoofIntro) over the core held -
## the spire's board, the Housekeeper's line; the fight from its end.
func start_roof_intro() -> void:
	if _roof_intro != null and is_instance_valid(_roof_intro):
		_roof_intro.queue_free()
	_roof_intro = RoofIntro.new()
	d.add_child(_roof_intro)
	var ticket := _roof_ticket
	_roof_intro.finished.connect(func(_skipped: bool) -> void: _begin_roof_fight(ticket))
	_roof_intro.start(_core, roof_board(), ctx.hero)


## §8ф.5: the entrance over - the roof's first wave, the core and its antennas
## into the room's count, the core let go, the board back to its notices.
func _begin_roof_fight(ticket: int) -> void:
	if ticket != _roof_ticket or d.state != RunDirector.State.FIGHT or not d.on_roof() or _roof_live:
		return
	_roof_live = true
	ctx.waves.start(_roof_waves_due, ctx.arena, ctx.hero, d.run.rng(RunDirector.STREAM_SPAWNS))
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


## §8ф.5: the roof's entrance playing now; null outside it.
func roof_intro() -> RoofIntro:
	return _roof_intro if _roof_intro != null and is_instance_valid(_roof_intro) and _roof_intro.is_running() else null


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return _core if _core != null and is_instance_valid(_core) else null


## §8ф.3 (game-developer2's): the spire's board on the roof; null elsewhere.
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
	d.core_fell.emit(info.duplicate())
	Events.roof_core_fell.emit(info.duplicate())
	if roof_held:
		return
	d.get_tree().create_timer(maxf(d.tuned(&"roof/fall_sec"), 0.0), false).timeout.connect(func() -> void:
		if ticket == _roof_ticket and not roof_held and d.state == RunDirector.State.CLEARED and d.on_roof():
			win_tier())


## §8х: the roof's end - `end` (&"scene", &"wake", &"stay": game-developer2's);
## the run won now.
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


## Rules §8с.1, §8с.12: tier 2's boss's stand-in till the Brigade (§8у) - the
## horde's waves of the tier (its second half, the path's creeps, t2/density),
## the brigadier (an elite brute) in the third; won when all are down.
func brigade_waves(rng: RandomNumberGenerator) -> Array:
	var rows := TierPlan.waves_of(Tiers.HORDE, true, true, d.run.path, TierPlan.elite_role(true, rng), [], d.run.level)
	var def := Tiers.def(d.run.level)
	# §8яэ.2: the brigadier the Brigade's tier's only (tier 3's stub horde has none).
	if rows.size() > RunDirector.BRIGADIER_WAVE and def.boss == TierDef.BRIGADE:
		(rows[RunDirector.BRIGADIER_WAVE] as Array).push_front({"role": Roles.BRUTE, "elite": true})
	# §8яв.2: no tier 1's enemy on tier 2 - its workers (the brigadier a loader); task 105.4
	# tier 4's stand-in (till «Генеральная репетиция», 105.13) the tier's own (TierForce).
	if TierForce.own(d.run.level, d.run.path):
		return TierForce.stand_in(rows, d.run.level, d.run.path, ctx.arena.layout if ctx.arena != null else null)
	return rows if def.base else Workforce.swap(rows)


## Rules §8яэ.4 (task 72): tier 3's boss - the Kadrovik alone (he sits at his desk
## in t3_boss_hall), his scene loaded; one wave, him alone.
func kadrovik_waves() -> Array:
	ctx.warm_scene(Kadrovik.ROLE, Kadrovik.SCENE)
	return [[{"role": Kadrovik.ROLE, "elite": false}]]


## The boss chooses her personalities by the run's seed (game-developer2's
## Boss.seed_with): the same seed, the same fight.
func seed_boss() -> void:
	for enemy in ctx.waves.get_enemies():
		if is_instance_valid(enemy) and enemy.has_method(&"seed_with"):
			enemy.call(&"seed_with", d.run.rng(STREAM_BOSS).randi())
		if enemy is Kadrovik:
			(enemy as Kadrovik).house = _kadrovik_house
		if enemy is Boss:
			_watch_scrap(enemy)


## §8яэ.4: the hero's file as the Kadrovik reads it - the runs played, the house's window and this run so far
## (HouseMemory's count, §8ц).
func _kadrovik_house() -> KADR_LINES.House:
	var file := KADR_LINES.House.new()
	file.played = MetaStore.count(CARD_LEVELS.RUNS)
	file.runs = HouseMemory.runs()
	var house := ctx.house
	file.now = house.counting if house != null else {}
	file.path_min = roundi(HouseMemory.tuned(&"house/path_min"))
	return file


## Rules §8о.4: the Trio's entrance (BossIntro) over the fight just begun - her
## held and standing, the hero still, no wave of others; the fight from its end.
func start_boss_intro(full: bool) -> void:
	if _boss_intro != null and is_instance_valid(_boss_intro):
		_boss_intro.queue_free()
	_boss_intro = BossIntro.new()
	d.add_child(_boss_intro)
	_boss_intro.start(d, ctx.hero, ctx.waves, full)


## Rules §8о.4: the Trio's entrance playing now; null outside it.
func boss_intro() -> BossIntro:
	return _boss_intro if _boss_intro != null and is_instance_valid(_boss_intro) and _boss_intro.is_running() else null


func on_boss_fell(_boss: Node3D) -> void:
	# Rules §8б.17 (task 44.4): her fall paid in scrap, as she sinks.
	if _boss is Boss:
		_pay_scrap(&"fall")
	# Rules §8щ.1: her trophy where she fell - task 54: by her body, not in it.
	_boss_fell_at = _boss.global_position if is_instance_valid(_boss) else Vector3.INF
	if _boss is Boss and ctx.arena != null:
		_boss_fell_at = (_boss as Boss).trophy_spot(_floor_spot)
	# Rules §8ч.2 (task 21): the Trio's card.
	Archive.open_card(&"boss")
	# Rules §8ц.1: the head the Trio fell under, the house's flag.
	if HouseMemory.enabled() and is_instance_valid(_boss) and &"persona" in _boss:
		HouseMemory.keep_trio(String(_boss.get(&"persona")))
	if d.run != null and d.run.tier != null and d.room_type() == Tiers.BOSS and d.state == RunDirector.State.FIGHT:
		win_tier()


## The free floor nearest `at` a find may lie on (the world; upgrade_spot's).
func _floor_spot(at: Vector3) -> Vector3:
	var local := ctx.arena.to_local(at)
	var spot := d.upgrade_spot(Vector2(local.x, local.z))
	return ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))


## Rules §8б.17 (task 44.4): the Trio's or the Brigade's phases paid in scrap as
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
	if d.run == null or d.run.tier == null or d.room_type() != Tiers.BOSS:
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
	# Rules §8в.12 (R-51; §8с.7: at the run's last boss only): the boss dead, the
	# loop's accumulated psychosis is 0 - when the run goes on, it goes on with it.
	# §8яа.5 (the lead): with the floor every boss down - psychosis to the floor.
	if ctx.drum != null and d.room_type() == Tiers.BOSS and (last or ctx.drum.floor_on()):
		ctx.drum.clear_psychosis()
	# Rules §8л.3: the first win over the boss of tier 1 opens «ярус 2»; §8ф.8: the
	# last tier's opens the roof (none past the roof).
	if d.room_type() == Tiers.BOSS and not d.on_roof():
		MetaPerks.open_tier(d.run.level + 1)
		# Task 67: the win kept (the opening of the cards' levels), the run's bosses counted.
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
## the boss. Since §8с the run goes on after her fall; left there, they pinned
## the hero by the door to the stairs (QA's soak of 55bd096, step 3).
func _drop_strays() -> void:
	for node in d.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node is Boss or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		node.queue_free()


## Rules §8щ.1 (task 21, idea 11): the boss down and the run going on - its
## trophy (AugmentPickup.trophy, cold white, «ТРОФЕЙ») where it fell: the Trio's
## by her body (task 54: Boss.trophy_spot), the Brigade's by its foreman; on a spot
## of free floor the camera sees, off the machines (upgrade_spot). E - one of
## its three (ModuleDb.trophies_of_tier) into its boss's slot of the drum, no
## chamber chosen (§8яф.2, task 55).
## §8яф.22 (task 101): the Kadrovik's before his desk's spot (where the hero stood to
## strike him; on the spot itself it hid the door's «ДАЛЬШЕ» behind it), once he is gone -
## his fall (kadr_fall.gd) takes everything of his with him; the case is not his.
func _drop_trophy() -> void:
	ctx.doors.trophy_dropped()
	var fell := _boss_fell_at
	_boss_fell_at = Vector3.INF
	if d.tuned(&"trophy/drop") < 0.5 or not d.has_drum() or not d.rewards_on():
		return
	if ModuleDb.trophies_of_tier(d.run.level).is_empty():
		return
	var kadrovik := _fallen_kadrovik()
	if kadrovik != null:
		kadrovik.tree_exited.connect(_lay_trophy_after_him.bind(ctx.arena, kadrovik.desk_front()), CONNECT_ONE_SHOT)
		return
	if fell == Vector3.INF:
		fell = _kadrovik_desk() if Tiers.def(d.run.level).boss == TierDef.KADROVIK else _brigade_fell_at()
	_lay_trophy(fell)


## The Kadrovik still falling (shrinking away in his seat) in this room; null none.
func _fallen_kadrovik() -> Kadrovik:
	if ctx.waves == null:
		return null
	for node in ctx.waves.get_children():
		var kadrovik := node as Kadrovik
		if kadrovik != null and kadrovik.is_inside_tree() and not kadrovik.is_queued_for_deletion():
			return kadrovik
	return null


## Before where the Kadrovik sat: his hall's desk (OfficeRooms.BOSS_DESK), he faced the hall (+z).
func _kadrovik_desk() -> Vector3:
	return ctx.arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y + KADR_FRONT))


## The Kadrovik gone: his trophy before his desk - while the hero is still in his hall.
func _lay_trophy_after_him(arena: Node3D, front: Vector3) -> void:
	if not is_instance_valid(arena) or arena != ctx.arena or d.room_type() != Tiers.BOSS or d.state != RunDirector.State.CLEARED:
		return
	_lay_trophy(front)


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


## Where the Brigade fell: its foreman (the room's middle without it).
func _brigade_fell_at() -> Vector3:
	for node in d.get_tree().get_nodes_in_group(Brigade.GROUP):
		var brigade := node as Brigade
		if brigade == null or not ctx.arena.is_ancestor_of(brigade):
			continue
		for worker in brigade.workers:
			if is_instance_valid(worker) and worker.foreman:
				return worker.global_position
		return brigade.global_position
	return ctx.arena.global_position


## The boss's trophy lying in the room, not opened yet; null none.
func trophy_pickup() -> AugmentPickup:
	for pickup in d.get_augment_pickups():
		if pickup.trophy:
			return pickup
	return null
