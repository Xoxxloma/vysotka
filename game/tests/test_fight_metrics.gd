extends TestCase
## The playtest numbers of task 2, stage A (D-039): how kills were made, the
## verbs and when they came first, the punch-only stretches, how the hero's damage
## bunches up, the roles, the flow, the death.

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const SUPPORT_SCENE := preload("res://enemies/support.tscn")

var _metrics: FightMetrics
var _player: Player


func _begin() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_metrics = FightMetrics.new()
	_metrics.attach(_player)
	_metrics.begin_run()


func cleanup() -> void:
	if _metrics != null:
		_metrics.detach()
		_metrics = null
	super.cleanup()


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _wait(seconds_passed: float) -> void:
	_metrics.tick(seconds_passed, false)


func _by_hero(amount: float, kind: StringName = HitInfo.KIND_MELEE, tag: StringName = &"") -> HitInfo:
	return HitInfo.make(amount, kind, _player, Vector3.ZERO, 0.0, tag)


func test_how_the_killing_blow_is_filed() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(10.0, 0.0, 0.0))
	var shooter := _enemy(SHOOTER_SCENE, Vector3(-10.0, 0.0, 0.0))
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 10.0))
	var cases := {
		"a punch": [_by_hero(10.0), "punch"],
		"the finisher": [_by_hero(15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG), "punch"],
		"the strike out of a dash": [_by_hero(15.0, HitInfo.KIND_MELEE, Fists.DASH_STRIKE_TAG), "dash_strike"],
		"a throw": [_by_hero(25.0, HitInfo.KIND_THROW), "throw"],
		"a fall down the shaft, pushed by the brute": [HitInfo.make(99.0, HitInfo.KIND_AREA, brute, Vector3.ZERO, 0.0, Enemy.SHAFT_TAG), "shaft"],
		"a slam into a wall": [_by_hero(15.0, HitInfo.KIND_MELEE, Enemy.WALL_TAG), "wall"],
		"the brute's circle": [HitInfo.make(25.0, HitInfo.KIND_AREA, brute), "friendly_brute"],
		"a rivet": [HitInfo.make(5.0, HitInfo.KIND_AREA, shooter, Vector3.ZERO, 0.0, Rivet.TAG), "friendly_shooter"],
		"a rivet into the shield": [HitInfo.make(5.0, HitInfo.KIND_AREA, shooter, Vector3.ZERO, 0.0, Rivet.SHIELD_TAG), "shield"],
		"a creep's lunge": [HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep), "friendly_other"],
		"a module": [HitInfo.make(20.0, HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, &"wave"), "drum"],
		"a switchboard, thrown in by the hero": [_by_hero(99.0, HitInfo.KIND_THROW, EnvTarget.TAGS[EnvTarget.KIND_PANEL]), "throw_env"],
		"a steam pipe, pushed in by the brute": [HitInfo.make(99.0, HitInfo.KIND_AREA, brute, Vector3.ZERO, 0.0, EnvTarget.TAGS[EnvTarget.KIND_PIPE]), "throw_env"],
		"nobody's": [null, "other"],
	}
	for label: String in cases:
		check_eq(FightMetrics.kill_method(cases[label][0]), cases[label][1], label)
	var dead := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, 5.0))
	Events.enemy_died.emit(dead, _by_hero(10.0))
	Events.enemy_died.emit(dead, HitInfo.make(25.0, HitInfo.KIND_AREA, brute))
	Events.enemy_died.emit(dead, _by_hero(25.0, HitInfo.KIND_THROW))
	var kills: Dictionary = _metrics.room_record()["kills_by_method"]
	check_eq([kills["punch"], kills["friendly_brute"], kills["throw"], kills["wall"]], [1, 1, 1, 0], "the room counts them by method")
	return true


func test_verbs_switches_and_the_longest_punch_only_stretch() -> bool:
	_begin()
	Events.player_swung.emit()
	_wait(0.5)
	Events.player_swung.emit()
	_wait(0.5)
	Events.player_swung.emit()
	_wait(1.0)
	Events.player_dashed.emit()
	_wait(0.3)
	Events.drum_fired.emit({})
	_wait(0.5)
	Events.player_swung.emit()
	_wait(2.5)
	Events.player_swung.emit()
	_wait(1.0)
	Events.player_dashed.emit()
	Events.player_dash_struck.emit(1)
	Events.drum_fired.emit({})
	# Later dashes and shots do not move their first time.
	_wait(5.0)
	Events.player_dashed.emit()
	Events.drum_fired.emit({})
	Events.player_dash_struck.emit(0)
	var room := _metrics.room_record()
	var actions: Dictionary = room["actions"]
	check_eq([actions["punch"], actions["dash"], actions["dash_strike"], actions["drum"]], [5, 3, 2, 3], "every verb is counted")
	# punch -> dash -> drum -> punch -> dash -> dash_strike -> drum -> dash -> drum -> dash_strike: nine changes.
	check_eq(room["switches"], 9, "a switch each time the kind of action changes")
	check_near(room["punch_only_longest_sec"], 2.5, "the longest stretch of punches alone: 2.5 s (the first one was 1 s)", 0.01)
	var first: Dictionary = _metrics.run_record()["first_use_sec"]
	check_near(first["dash_strike"], 6.3, "the first strike out of a dash at 6.3 s", 0.01)
	return true


func test_a_punch_stretch_still_open_counts() -> bool:
	_begin()
	Events.player_swung.emit()
	_wait(4.0)
	Events.player_swung.emit()
	check_near(_metrics.room_record()["punch_only_longest_sec"], 4.0, "4 s of punches and nothing else, the room not over yet", 0.01)
	_metrics.begin_room()
	check_near(_metrics.room_record()["punch_only_longest_sec"], 0.0, "a new room starts from nothing")
	return true


func test_how_the_heros_damage_bunches_up() -> bool:
	_begin()
	for at: float in [0.0, 0.1, 0.1, 0.1, 1.0]:
		_wait(at)
		Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	var room := _metrics.room_record()
	check_eq(room["hits_together"], {"1": 2, "2": 1, "3+": 2}, "alone, with one more within 0.3 s, with two or more")
	# At 0.3 s the first hit is 0.3 s old: out of the window.
	check_eq(room["hits_together_max"], 3, "at most three within 0.3 s")
	var death := _metrics.death_record()
	check_near(death["hp_lost_3s"], 40.0, "the last 3 s took 5 x 8 from the health")
	_wait(3.0)
	check_near(_metrics.death_record()["hp_lost_3s"], 0.0, "3 s later none of it counts")
	return true


func test_the_death_counts_the_crowd() -> bool:
	_begin()
	var near := _enemy(CREEP_SCENE, Vector3(1.0, 0.0, 0.0))
	var close := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 2.5))
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	check_eq(_metrics.death_record()["enemies_within_3m"], 2, "two within 3 m, the third further")
	# The run director stops the waves before the log hears of the death (Q-9).
	for enemy in [near, close, far]:
		enemy.queue_free()
	check_eq(_metrics.death_record()["enemies_within_3m"], 2, "the enemies queued away at the death still count")
	return true


func test_the_roles() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0)) as Brute
	var shooter := _enemy(SHOOTER_SCENE, Vector3(-8.0, 0.0, 0.0)) as Shooter
	var healer := _enemy(SUPPORT_SCENE, Vector3(0.0, 0.0, -8.0)) as Support
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 8.0)) as Creep
	await physics_frames(2)
	_wait(0.1)
	brute.state = Brute.State.TELEGRAPH
	Events.enemy_hit.emit(brute, _by_hero(10.0))
	brute.state = Brute.State.PISTON
	Events.enemy_hit.emit(brute, _by_hero(10.0))
	brute.state = Brute.State.JAMMED
	Events.enemy_hit.emit(brute, _by_hero(10.0))
	Events.enemy_hit.emit(brute, _by_hero(10.0))
	brute.state = Brute.State.CHASE
	Events.enemy_hit.emit(brute, _by_hero(10.0))
	for state: Shooter.State in [Shooter.State.AIM, Shooter.State.BURST, Shooter.State.BURST, Shooter.State.RELOAD, Shooter.State.BURST]:
		shooter.state = state
		_wait(0.1)
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_AREA, shooter, Vector3.ZERO, 0.0, Rivet.TAG))
	Events.enemy_hit.emit(creep, HitInfo.make(5.0, HitInfo.KIND_AREA, shooter, Vector3.ZERO, 0.0, Rivet.TAG))
	# §8як.18: a hit while its aura holds somebody counts, one while it holds nobody not.
	healer.aura_members.assign([creep])
	Events.enemy_hit.emit(healer, _by_hero(10.0))
	healer.aura_members.clear()
	Events.enemy_hit.emit(healer, _by_hero(10.0))
	healer.healed_total = 12.5
	# A creep turned hard twice (rules 2.4); the hero hit it once hard, once soft.
	creep.poise_count = 2
	creep.last_hit_found_poised = true
	Events.enemy_hit.emit(creep, _by_hero(10.0))
	creep.last_hit_found_poised = false
	Events.enemy_hit.emit(creep, _by_hero(10.0))
	_wait(2.0)
	var room := _metrics.room_record()
	check_eq(room["creeps"], {"poised": 2, "hits_while_poised": 1}, "how often a creep turned hard and the hero's blows that found it hard")
	var brutes: Dictionary = room["brutes"]
	check_eq([brutes["seen"], brutes["hits_in_windup"], brutes["hits_in_jam"]], [1, 2, 2], "the hero's blows in the brute's windups and while it is jammed")
	var shooters: Dictionary = room["shooters"]
	check_eq([shooters["seen"], shooters["bursts"], shooters["rivets_hero"], shooters["rivets_own"], shooters["rivets_shield"]], [1, 2, 1, 1, 0], "the shooter's bursts and where its rivets went")
	var healers: Dictionary = room["healers"]
	check_eq(healers["seen"], 1, "one healer")
	check_eq(healers["hits_in_aura"], 1, "§8як.18 the hero hit it once while its aura held somebody (the second hit found it alone)")
	check_near(healers["healed"], 12.5, "it healed 12.5, alive still")
	check_near(healers["lived_sec"], 2.5, "and has lived 2.5 s so far", 0.05)
	Events.enemy_died.emit(healer, _by_hero(10.0))
	_wait(1.0)
	healers = _metrics.room_record()["healers"]
	check_near(healers["lived_sec"], 2.5, "dead, it lived 2.5 s", 0.05)
	check_near(healers["healed"], 12.5, "and healed 12.5")
	return true


func test_the_flow_of_enemies_and_idle_time() -> bool:
	_begin()
	_enemy(CREEP_SCENE, Vector3(10.0, 0.0, 0.0))
	_enemy(CREEP_SCENE, Vector3(12.0, 0.0, 0.0))
	await physics_frames(2)
	for i in 4:
		_metrics.tick(0.5, true)
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	for i in 4:
		_metrics.tick(0.5, true)
	_metrics.tick(3.0, false)
	var flow: Dictionary = _metrics.room_record()["flow"]
	check_near(flow["alive_median"], 2.5, "samples of 2 and 3 on their feet: the median")
	check_eq(flow["alive_max"], 3, "at most 3")
	check_near(flow["idle_sec"], 2.0, "2 s with nobody within 6 m and no action; none once one came near, none out of the fight", 0.01)
	near.queue_free()
	_metrics.begin_room()
	_metrics.tick(0.5, true)
	Events.player_swung.emit()
	_metrics.tick(0.5, true)
	check_near(_metrics.room_record()["flow"]["idle_sec"], 0.5, "idle before the punch, not in the second after it", 0.01)
	return true


func test_how_many_wait_for_a_token() -> bool:
	_begin()
	Tuning.add_modifier(&"test_fight_metrics_tokens", &"ai/melee_tokens", Tuning.Op.SET, 1.0)
	_player.control_enabled = false
	var creeps: Array[Creep] = []
	for i in 3:
		var creep := CREEP_SCENE.instantiate() as Creep
		creep.setup(_player, null)
		creep.position = Vector3(cos(TAU * i / 3.0), 0.0, sin(TAU * i / 3.0)) * 2.5
		add_node(creep)
		creeps.append(creep)
	for i in 90:
		await physics_frames(1)
		_metrics.tick(1.0 / 60.0, true)
	var flow: Dictionary = _metrics.room_record()["flow"]
	Tuning.remove_modifiers(&"test_fight_metrics_tokens")
	check(flow["waiting_max"] >= 2, "one token for three creeps: two wait, %d at most" % flow["waiting_max"])
	check(flow["waiting_median"] >= 1.0, "and most of the time: median %.1f" % flow["waiting_median"])
	return true


func test_the_objects_of_the_room_take_the_flung() -> bool:
	_begin()
	var thrown := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	var knocked := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, 0.0))
	await physics_frames(1)
	_wait(4.0)
	Events.env_took.emit(thrown, EnvTarget.KIND_PANEL)
	Events.env_took.emit(knocked, EnvTarget.KIND_HATCH)
	Events.env_took.emit(knocked, EnvTarget.KIND_BARREL)
	var room := _metrics.room_record()
	check_eq(room["env_took"], {"panel": 1, "pipe": 0, "hatch": 1, "barrel": 1, "edge": 0}, "what each object took")
	return true


# --- the playtest of task 3 -------------------------------------------------------


## The share of an aim the hero spent behind cover, and the bursts begun into it.
func test_cover_from_an_aiming_shooter() -> bool:
	_begin()
	var shooter := _enemy(SHOOTER_SCENE, Vector3(-8.0, 0.0, 0.0)) as Shooter
	await physics_frames(2)
	shooter.state = Shooter.State.AIM
	_metrics.tick(1.0, true)
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 3.0, 2.0)
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = Vector3(-4.0, 1.5, 0.0)
	await physics_frames(2)
	# With no target of its own the shooter drops its aim between frames: set it again.
	shooter.state = Shooter.State.AIM
	_metrics.tick(1.5, true)
	shooter.state = Shooter.State.BURST
	_metrics.tick(0.5, true)
	shooter.state = Shooter.State.RELOAD
	_metrics.tick(1.0, true)
	wall.queue_free()
	await physics_frames(2)
	shooter.state = Shooter.State.BURST
	_metrics.tick(0.5, true)
	var shooters: Dictionary = _metrics.room_record()["shooters"]
	check_near(shooters["aimed_sec"], 3.5, "the aims and bursts at the hero: 1 + 1.5 + 0.5 + 0.5 s")
	check_near(shooters["covered_sec"], 2.0, "of them behind the wall: 1.5 + 0.5 s")
	check_eq([shooters["bursts"], shooters["bursts_into_cover"]], [2, 1], "two bursts, one of them into the wall")
	return true


## The brute's blows on its own by kind; its charges, the crashes, at a column,
## and the ones the hero lured it into (standing at that column as it wound up).
func test_the_brute_s_charges_and_their_crashes() -> bool:
	_begin()
	var arena := Arena.new()
	add_node(arena)
	var brute := _enemy(BRUTE_SCENE, Vector3(-2.0, 0.0, 4.0)) as Brute
	await physics_frames(2)
	# The grey room's east column: Rect2(5, -2.5, 2, 2). The hero stands at it as the windup begins.
	_player.global_position = Vector3(4.2, 0.0, -1.5)
	_charge(brute, Vector3(4.3, 0.0, -1.5), true)
	# The hero out in the open: the brute meets the room's north wall.
	_player.global_position = Vector3(0.0, 0.0, 3.0)
	_charge(brute, Vector3(0.0, 0.0, -6.6), true)
	# The hero out in the open, the brute meets the column: no lure.
	_charge(brute, Vector3(4.3, 0.0, -1.5), true)
	# A module stuns it mid-floor: no crash; a run that ends on its feet: none.
	_charge(brute, Vector3(0.0, 0.0, 0.0), true)
	_charge(brute, Vector3(0.0, 0.0, 0.0), false)
	# The corridor's walls are obstacles of the kind WALL: a wall, not a column.
	arena.build(RoomTemplates.make(CorridorTemplate.ID, false))
	_player.global_position = Vector3(-4.0, 0.0, 15.0)
	_charge(brute, Vector3(-4.3, 0.0, 12.0), true)
	var brutes: Dictionary = _metrics.room_record()["brutes"]
	check_eq(brutes["charges"], 6, "six charges wound up")
	check_eq(brutes["charge_crashes"], 4, "four met a wall or a column (one the corridor's wall)")
	check_eq(brutes["crashes_into_obstacle"], 2, "two of them a column")
	check_eq(brutes["crashes_lured"], 1, "one the hero lured it into, though he stood at the corridor's wall too")
	return true


## One charge as the metrics see it, tick by tick: the windup, the run, its end at
## `ends_at`, stunned or on its feet.
func _charge(brute: Brute, ends_at: Vector3, stunned: bool) -> void:
	brute.state = Brute.State.CHASE
	_metrics.tick(0.1, true)
	brute.state = Brute.State.CHARGE_WINDUP
	_metrics.tick(0.1, true)
	brute.state = Brute.State.CHARGE
	_metrics.tick(0.1, true)
	brute.global_position = ends_at
	if stunned:
		brute.stun(1.75)
	else:
		brute.state = Brute.State.RECOVERY
	_metrics.tick(0.1, true)
	brute.set(&"_stun_left", 0.0)
