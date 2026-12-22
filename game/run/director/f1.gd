## F1's own starts of a run (the author's, the tests'): the Host's arena alone, tier 2's stairs, the boss's room, the neighbours' tour.
## RunDirector's part (RunContext.f1): the Host's arena its own; the run's enemies' scenes, the room's info and the house the director's.
extends Node

var d: RunDirector
var ctx: RunContext
## The run is the Host's arena alone (run/start_at_host); the Host on his stage.
var host_arena: bool = false
var _host: Host


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "F1Part"


## The tour's psychosis ceiling goes with the director (the next one's run sets its own).
func _exit_tree() -> void:
	Psychosis.ceiling = Psychosis.MAX


## Rules §8яе.0: «Студия» alone (run/start_at_host 1, F1 «Арена Ведущего») - no
## tier and no shelter; the hero as he came (his drum, chambers, upgrades, F1's
## preset). The Host is its one wave (he stands at the studio's spawn, his stage);
## he calls his copies (host_call_copies); his fall ends the arena (on_host_fell).
## A new run - the studio again, as run/start_at_boss is the Trio's room again.
func _start_host() -> void:
	host_arena = true
	ctx.fight.refill_armor()
	for zone in d.get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	var layout := RoomTemplates.make(StudioRoom.ID, false, d.run.assembly_picks, hash([d.run.run_seed, &"studio"]))
	ctx.arena.build(layout)
	if ctx.hero.has_method(&"teleport"):
		ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()
	for role: StringName in [Host.ROLE, HostCopy.ROLE]:
		if not d._enemy_scenes.has(role):
			d._enemy_scenes[role] = load(Host.SCENE if role == Host.ROLE else HostCopy.SCENE) as PackedScene
	var wave := WaveDef.new().add(d._enemy_scenes[Host.ROLE], 1, 0, false)
	wave.from_world = false
	d._room_info = {
		"level": d.run.level, "room": 1, "rooms": 1, "levels": d.run.level, "fight": true, "kind": Tiers.FIGHT,
		"choice": false, "layout": layout.id, "waves": 1, "type": Host.ROLE, "path": d.run.path, "place_path": d.run.path,
		"template": StudioRoom.ID, "mirrored": false, "tier_room": 1, "tier_rooms": 1, "second_half": false, "next_type": &"",
	}
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	d.set_state(RunDirector.State.FIGHT)
	d.room_started.emit(d._room_info.duplicate())
	ctx.waves.start([wave] as Array[WaveDef], ctx.arena, ctx.hero, d.run.rng(RunDirector.STREAM_SPAWNS))
	ctx.fight.update_drum()


## The Host on his stage (the wave director stood him at the studio's spawn).
func on_host_spawned(host: Host) -> void:
	_host = host
	host.global_position = ctx.arena.to_global(Vector3(StudioRoom.HOST.x, 0.0, StudioRoom.HOST.y))
	host.face(Vector3.BACK)
	host.call_copies = host_call_copies
	host.copy_drum = _host_copy_drum
	if not host.fell.is_connected(on_host_fell):
		host.fell.connect(on_host_fell)
	# §8яе.5: his three broadcast antennas - his, not the room's count.
	var scene := load(HostAntenna.SCENE_HOST) as PackedScene
	var parent: Node = ctx.waves.spawn_parent if ctx.waves.spawn_parent != null else ctx.waves
	for spot in StudioRoom.ANTENNAS:
		var antenna := scene.instantiate() as HostAntenna if scene != null else null
		if antenna == null:
			continue
		var at := ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))
		antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		antenna.setup(ctx.hero, ctx.arena.nav)
		parent.add_child(antenna)
		host.add_antenna(antenna)


## The Host on his stage; null outside his arena or before he stands.
func stage_host() -> Host:
	return _host if is_instance_valid(_host) else null


## §8яе.3 «со сборкой игрока»: the hero's drum now as a copy's, charged as his loop (drum/cooldown,
## drum/charge_per_hit); an empty one with no drum.
func _host_copy_drum() -> CopyDrum:
	var controller := d.get_tree().get_first_node_in_group(Groups.DRUM_CONTROLLER) as DrumController if d.is_inside_tree() else null
	return CopyDrum.of(controller.drum if controller != null else null,
		Tuning.f(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"]),
		Tuning.f(&"drum/charge_per_hit", DrumController.TUNING[&"drum/charge_per_hit"]))


## Rules §8яе.2-3: copies of `strengths` sent in off the stage's ends, in the room's count.
func host_call_copies(strengths: Array[float]) -> Array:
	var out: Array = []
	var scene: PackedScene = d._enemy_scenes.get(HostCopy.ROLE)
	if scene == null or d.state != RunDirector.State.FIGHT:
		return out
	var parent: Node = ctx.waves.spawn_parent if ctx.waves.spawn_parent != null else ctx.waves
	for index in strengths.size():
		var copy := scene.instantiate() as HostCopy
		copy.strength = strengths[index]
		var spot := StudioRoom.COPY_SPOTS[index % StudioRoom.COPY_SPOTS.size()]
		var at := ctx.arena.to_global(Vector3(spot.x, 0.0, spot.y))
		copy.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		copy.setup(ctx.hero, ctx.arena.nav)
		parent.add_child(copy)
		ctx.waves.adopt(copy)
		out.append(copy)
	return out


## §8яе.2: four copies down, the Host falls - the arena won, «ЭФИР ОКОНЧЕН»; no
## tier opened, no pass, no breakthrough counted.
func on_host_fell(_fallen: Host) -> void:
	if d.state != RunDirector.State.FIGHT or not host_arena:
		return
	# His copies are down already; the wave director's stop would free him too (his figure stays).
	ctx.endings.close_run(true)
	d.set_state(RunDirector.State.VICTORY)
	d.run_ended.emit(d.summary())


## F1's starts of a run (the author's, the tests'): the neighbours' tour
## (event/tour), the Host's arena alone (run/start_at_host), tier 2's stairs
## (run/start_tier 2), the boss's room (run/start_at_boss). True when one of them
## began the run.
func author_start() -> bool:
	host_arena = false
	_host = null
	var tour := d.run.tier != null and NeighbourTour.on()
	_tour_guards(tour)
	if tour:
		d.lay_meta()
		start_tour(1, 1)
		return true
	if d.run.tier != null and TierPlan.tuned(&"run/start_at_host") >= 0.5:
		# Rules §8яе.0 (plan 26, step 11): the Host's arena alone; every new run there again.
		d.lay_meta()
		_start_host()
		return true
	if d.run.tier != null and Tiers.start_tier() >= 2:
		# Rules §8с.1 (run/start_tier 2, the author's and the tests'): the run begins
		# on the stairs before tier 2's room 1 - with run/start_at_boss in its boss's room.
		d.lay_meta()
		ctx.rooms.enter_tier(Tiers.start_tier(), TierPlan.tuned(&"run/start_at_boss") >= 0.5)
		return true
	if d.run.tier != null and TierPlan.tuned(&"run/start_at_boss") >= 0.5:
		# The author's level of the boss alone: the run starts in her room, as the
		# tier's last; no screen before the climb. Every new run starts there again.
		d.run.room = ctx.rooms.boss_room()
		d.lay_meta()
		d.enter_room(true)
		return true
	return false


## The neighbours' tour (NeighbourTour): `tier`'s residents of lap `lap` - its
## plan of their rooms alone and its first room; no stairs (no rest), no tier's
## floor of psychosis. The off-shift's fists go with the tier as in the game.
func start_tour(tier: int, lap: int) -> void:
	if d.run == null:
		return
	d.run.level = tier
	if d._house != null:
		d._house.tier_now = tier
	d.run.tier = NeighbourTour.plan(tier, lap)
	d.run.tier_used = {}
	if d.run.punch_tier > 0.0:
		d.run.punch_tier = 0.0
		ctx.rewards._apply_reward_modifiers()
	ctx.doors.draw_tier_paths(tier)
	Tiers.apply_numbers(tier)
	d.run.room = 1
	d.enter_room(false)


## On the tour (`on`) the hero never dies and psychosis stops short of its
## breakdown, so that any deal may be taken; off, the game's own rules.
func _tour_guards(on: bool) -> void:
	Psychosis.ceiling = NeighbourTour.PSYCHOSIS_TOP if on else Psychosis.MAX
	var health := ctx.fight.player_health()
	if health != null:
		health.never_dies = on
