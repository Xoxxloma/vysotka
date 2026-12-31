## F1's own starts of a run (for playtests and tests): the Host's arena alone, tier 2's stairs, the boss's room,
## the neighbours' tour. A service of the run (docs/engineering.md §14 П1, П6): it owns the Host's arena, sees its
## port (F1Port) and names no director and no neighbour; it tells the run its room and its arena's end by its signals.
## No class_name: preload("res://run/director/f1.gd").
extends Node

## §8яе.2: the Host fell - the arena won (the director ends the run).
signal arena_won
## The arena's room begins (the director's room_started).
signal room_started(info: RoomInfo)

const F1Port := preload("res://run/director/f1_port.gd")
const LIVE := F1Port.LIVE

var port: F1Port
## The run is the Host's arena alone (run/start_at_host); the Host on his stage.
var host_arena: bool = false
var _host: Host


func _init(p_port: F1Port) -> void:
	port = p_port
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
	# §8яю.2: his arena is no tier's room - a death in it counts nowhere.
	port.live.run.writes_progress = false
	port.refill_armor()
	for zone in get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	var run := port.live.run
	var arena := port.arena()
	var hero := port.hero()
	var layout := RoomTemplates.make(StudioRoom.ID, false, run.assembly_picks, hash([run.run_seed, &"studio"]))
	arena.build(layout)
	if hero.has_method(&"teleport"):
		hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()
	var host_scene := port.warm(Host.ROLE, Host.SCENE)
	port.warm(HostCopy.ROLE, HostCopy.SCENE)
	var wave := WaveDef.new().add(host_scene, 1, 0, false)
	wave.from_world = false
	var info := RoomInfo.new()
	info.level = run.level
	info.room = 1
	info.rooms = 1
	info.levels = run.level
	info.fight = true
	info.kind = Tiers.FIGHT
	info.layout = layout.id
	info.waves = 1
	info.type = Host.ROLE
	info.path = run.path
	info.place_path = run.path
	info.template = StudioRoom.ID
	info.tier_room = 1
	info.tier_rooms = 1
	port.set_info(info)
	port.to_state(LIVE.State.FIGHT)
	room_started.emit(port.room_info())
	port.waves().start([wave] as Array[WaveDef], arena, hero, run.rng(RunState.STREAM_SPAWNS))
	port.update_drum()


## The Host on his stage (the wave director stood him at the studio's spawn).
func on_host_spawned(host: Host) -> void:
	_host = host
	var arena := port.arena()
	var waves := port.waves()
	host.global_position = arena.to_global(Vector3(StudioRoom.HOST.x, 0.0, StudioRoom.HOST.y))
	host.face(Vector3.BACK)
	host.call_copies = host_call_copies
	host.copy_drum = _host_copy_drum
	if not host.fell.is_connected(on_host_fell):
		host.fell.connect(on_host_fell)
	# §8яе.5: his three broadcast antennas - his, not the room's count.
	var scene := load(HostAntenna.SCENE_HOST) as PackedScene
	var parent: Node = waves.spawn_parent if waves.spawn_parent != null else waves
	for spot in StudioRoom.ANTENNAS:
		var antenna := scene.instantiate() as HostAntenna if scene != null else null
		if antenna == null:
			continue
		var at := arena.to_global(Vector3(spot.x, 0.0, spot.y))
		antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		antenna.setup(port.hero(), arena.nav)
		parent.add_child(antenna)
		host.add_antenna(antenna)


## The Host on his stage; null outside his arena or before he stands.
func stage_host() -> Host:
	return _host if is_instance_valid(_host) else null


## §8яе.3 «со сборкой игрока»: the hero's drum now as a copy's, charged as his loop (drum/cooldown by
## his cards, drum/charge_per_hit); an empty one with no drum.
func _host_copy_drum() -> CopyDrum:
	var controller := get_tree().get_first_node_in_group(Groups.DRUM_CONTROLLER) as DrumController if is_inside_tree() else null
	return CopyDrum.of(controller.drum if controller != null else null,
		Tuning.f(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"]) * Tuning.f(DrumController.CARDS_SHARE, DrumController.TUNING[DrumController.CARDS_SHARE]),
		Tuning.f(&"drum/charge_per_hit", DrumController.TUNING[&"drum/charge_per_hit"]))


## Rules §8яе.2-3: copies of `strengths` sent in off the stage's ends, in the room's count.
func host_call_copies(strengths: Array[float]) -> Array:
	var out: Array = []
	var scene := port.enemy_scene(HostCopy.ROLE)
	if scene == null or port.live.state != LIVE.State.FIGHT:
		return out
	var arena := port.arena()
	var waves := port.waves()
	var parent: Node = waves.spawn_parent if waves.spawn_parent != null else waves
	for index in strengths.size():
		var copy := scene.instantiate() as HostCopy
		copy.strength = strengths[index]
		var spot := StudioRoom.COPY_SPOTS[index % StudioRoom.COPY_SPOTS.size()]
		var at := arena.to_global(Vector3(spot.x, 0.0, spot.y))
		copy.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		copy.setup(port.hero(), arena.nav)
		parent.add_child(copy)
		waves.adopt(copy)
		out.append(copy)
	return out


## §8яе.2: four copies down, the Host falls - the arena won, «ЭФИР ОКОНЧЕН»; no
## tier opened, no pass, no breakthrough counted.
func on_host_fell(_fallen: Host) -> void:
	if port.live.state != LIVE.State.FIGHT or not host_arena:
		return
	# His copies are down already; the wave director's stop would free him too (his figure stays).
	arena_won.emit()


## F1's starts of a run: the neighbours' tour (event/tour), the Host's arena alone (run/start_at_host), tier 2's
## stairs (run/start_tier 2), the boss's room (run/start_at_boss). True when one of them began the run.
func author_start() -> bool:
	host_arena = false
	_host = null
	var laid := port.plan() != null
	var tour := laid and NeighbourTour.on()
	_tour_guards(tour)
	if tour:
		port.lay_meta()
		start_tour(NeighbourTour.tiers()[0], 1)
		return true
	if laid and TierPlan.tuned(&"run/start_at_host") >= 0.5:
		# Rules §8яе.0: the Host's arena alone; every new run there again.
		port.lay_meta()
		_start_host()
		return true
	if laid and Tiers.start_tier() >= 2:
		# Rules §8с.1 (run/start_tier 2): the run begins on the stairs before tier 2's room 1 - with
		# run/start_at_boss in its boss's room.
		port.lay_meta()
		port.enter_tier(Tiers.start_tier(), TierPlan.tuned(&"run/start_at_boss") >= 0.5)
		return true
	if laid and TierPlan.tuned(&"run/start_at_boss") >= 0.5:
		# The boss's level alone: the run starts in her room, as the tier's last; no screen before the climb.
		# Every new run starts there again.
		port.live.run.room = port.boss_room()
		port.lay_meta()
		port.enter_room(true)
		return true
	return false


## The neighbours' tour (NeighbourTour): `tier`'s residents of lap `lap` - its
## plan of their rooms alone and its first room; no stairs (no rest), no tier's
## floor of psychosis. The off-shift's fists go with the tier as in the game, the deals' terms with it.
func start_tour(tier: int, lap: int) -> void:
	var run := port.live.run
	if run == null:
		return
	run.level = tier
	if port.house() != null:
		port.house().tier_now = tier
	port.set_plan(NeighbourTour.plan(tier, lap))
	run.tier_used = {}
	if run.punch_tier > 0.0:
		run.punch_tier = 0.0
		port.apply_reward_modifiers()
	port.draw_tier_paths(tier)
	Tiers.apply_numbers(tier)
	port.end_terms(true)
	run.room = 1
	port.enter_room(false)


## On the tour (`on`) the hero never dies and psychosis stops short of its
## breakdown, so that any deal may be taken; off, the game's own rules.
func _tour_guards(on: bool) -> void:
	Psychosis.ceiling = NeighbourTour.PSYCHOSIS_TOP if on else Psychosis.MAX
	var health := port.player_health()
	if health != null:
		health.never_dies = on
