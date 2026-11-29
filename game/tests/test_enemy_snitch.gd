extends TestCase

const SNITCH_SCENE := preload("res://enemies/snitch.tscn")
const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const SPEAKER_SCENE := preload("res://enemies/loudspeaker.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")

const SETTLE_FRAMES := 3
const TARGET_HP := 50.0
const WAKE_SEC := 0.2
## Enough for any run across the test room at snitch/speed 6.
const RUN_FRAMES := 400
## Longer than gun/cooldown (0.18).
const GUN_WAIT := 0.25
## Longer than melee/windup: the swing has landed.
const SWING_FRAMES := 6
## Speaker A hangs on a wall at z = 5 and faces -Z; B the same, 20 m to the right.
## Both are further from START than snitch/min_run (14 m): A is 16 m away, B 26 m.
const SPEAKER_A := Vector3(0.0, 0.0, 5.0)
const SPEAKER_B := Vector3(20.0, 0.0, 5.0)
const INTO_ROOM := Vector3(0.0, 0.0, -1.0)
const START := Vector3(0.0, 0.0, -12.0)
const TUNING_SOURCE := &"test_enemy_snitch"


## Stand-in for the player: a solid body with Health and a Hurtbox on `player_hurtbox`.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		add_child(_capsule())
		health = Health.new()
		health.name = "Health"
		health.max_hp = TARGET_HP
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		hurtbox.add_child(_capsule())
		add_child(hurtbox)

	func _capsule() -> CollisionShape3D:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		return collider


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


## Stands for HuntDirector: records what snitches say and, when `answers` is on,
## starts the call they ask for. Connected by method, so it lets go of Events
## when the test drops it.
class FakeHunt:
	extends RefCounted

	var answers: bool = true
	var runs: Array[Node3D] = []
	var run_speakers: Array[Node3D] = []
	var requests: Array[Node3D] = []
	var request_speakers: Array[Node3D] = []

	func _init() -> void:
		Events.hunt_runner_started.connect(_on_runner_started)
		Events.hunt_call_requested.connect(_on_call_requested)

	func _on_runner_started(runner: Node3D, speaker: Node3D) -> void:
		runs.append(runner)
		run_speakers.append(speaker)

	func _on_call_requested(caller: Node3D, speaker: Node3D) -> void:
		requests.append(caller)
		request_speakers.append(speaker)
		if answers:
			Events.hunt_call_started.emit(speaker, 3.0)


var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


## A loudspeaker on a wall through `at`, facing `inward`.
func _make_speaker(at: Vector3, inward: Vector3 = INTO_ROOM) -> Loudspeaker:
	var speaker := SPEAKER_SCENE.instantiate() as Loudspeaker
	speaker.position = at
	speaker.rotation.y = atan2(-inward.x, -inward.z)
	_world.add_child(speaker)
	return speaker


func _make_snitch(at: Vector3, target: Node3D = null, nav: RoomNav = null) -> Snitch:
	var snitch := SNITCH_SCENE.instantiate() as Snitch
	snitch.setup(target, nav)
	snitch.position = at
	_world.add_child(snitch)
	return snitch


func _make_target(at: Vector3) -> TargetStub:
	var stub := TargetStub.new()
	stub.position = at
	_world.add_child(stub)
	return stub


func _make_loadout(at: Vector3, aim: Vector3) -> Loadout:
	var stub := AimStub.new()
	stub.position = at
	stub.direction = aim
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	stub.add_child(loadout)
	_world.add_child(stub)
	return loadout


## Steps physics until `condition` is true. False when it never became true.
func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


## A snitch that woke up, ran to speaker A and holds the line there.
func _snitch_on_the_line(hunt: FakeHunt) -> Snitch:
	hunt.answers = true
	var snitch := _make_snitch(START)
	snitch.spawn_dormant()
	await physics_frames(SETTLE_FRAMES)
	snitch.wake(0.0)
	await _wait_until(func() -> bool: return snitch.state == Snitch.State.HOLD, RUN_FRAMES)
	return snitch


func _bullet(amount: float, direction: Vector3 = Vector3.ZERO, knockback: float = 0.0) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_BULLET, null, direction, knockback)


# --- contract ----------------------------------------------------------------

func test_snitch_follows_enemy_contract() -> bool:
	_begin()
	var speaker := _make_speaker(SPEAKER_A)
	var snitch := _make_snitch(Vector3(0.0, 0.0, -30.0))
	check(snitch is Enemy, "a snitch is an Enemy")
	check(snitch.is_in_group(&"enemies"), "in group `enemies`")
	check_eq(snitch.display_name, "Стукач", "name for the death screen")
	check_near(snitch.health.hp, 2.0, "snitch/hp")
	check(snitch.body_radius < 0.4, "smaller than a raider")
	check(snitch.slips_through, "it slips through other enemies")
	check_eq(snitch.collision_layer, 0, "its body is on no layer: nobody runs into it")
	check_eq(snitch.collision_mask, Layers.WORLD | Layers.PLAYER_BODY, "walls and the player stop it, enemies do not")
	check_eq(snitch.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "it is hit like any enemy")
	check(snitch.visual != null and snitch.flash_mesh != null, "visual nodes are wired")
	for key: StringName in Snitch.TUNING:
		check(Tuning.has_key(key), "snitch key `%s` registered in _ready" % key)
	check_eq(Loudspeaker.GROUP, &"loudspeakers", "the group loudspeakers are found by")
	check(speaker.is_in_group(Loudspeaker.GROUP), "a loudspeaker joins its group")
	var body := (snitch.flash_mesh as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
	check(body != null and body.albedo_color.is_equal_approx(Loudspeaker.ALARM), "the body is the alarm colour")
	return true


# --- the errand --------------------------------------------------------------

func test_woken_snitch_runs_to_the_nearest_far_speaker_and_asks_once() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var near := _make_speaker(SPEAKER_A)
	_make_speaker(SPEAKER_B)
	var snitch := _make_snitch(START)
	snitch.spawn_dormant()
	await physics_frames(30)
	check_eq(hunt.runs.size(), 0, "a dormant snitch has not set off")
	check(snitch.global_position.is_equal_approx(START), "a dormant snitch stays at its post")

	snitch.wake(WAKE_SEC)
	await physics_frames(5)
	check_eq(hunt.runs.size(), 0, "it does not set off during the alert mark")
	await physics_frames(15)
	check_eq(hunt.runs, [snitch] as Array[Node3D], "hunt_runner_started once, with the runner")
	check_eq(hunt.run_speakers, [near] as Array[Node3D], "it runs to the nearest of the loudspeakers that are far enough")
	check_eq(snitch.state, Snitch.State.RUN, "it is running")
	check_eq(hunt.requests.size(), 0, "no request on the way")

	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "it reaches the loudspeaker and asks")
	check_eq(hunt.requests, [snitch] as Array[Node3D], "hunt_call_requested with the caller")
	check_eq(hunt.request_speakers, [near] as Array[Node3D], "the request names its loudspeaker")
	check_eq(snitch.state, Snitch.State.HOLD, "answered: it holds the line")
	var from_wall := SPEAKER_A.z - snitch.global_position.z
	var aside := absf(snitch.global_position.x - SPEAKER_A.x)
	check_near(from_wall, 1.0, "it stands about 1 m from the wall", 0.25)
	check(aside >= 0.6, "it stands aside of the loudspeaker's axis, got %s" % aside)
	check(Enemy.flat_distance(snitch.global_position, SPEAKER_A) < 2.0, "within 2 m of the loudspeaker")
	var to_speaker := (SPEAKER_A - snitch.global_position).normalized()
	check(snitch.facing.dot(to_speaker) > 0.99, "it faces the loudspeaker")

	var held_at := snitch.global_position
	await physics_frames(180)
	check_eq(hunt.requests.size(), 1, "one request while the call runs")
	check_eq(hunt.runs.size(), 1, "one run")
	check(snitch.global_position.is_equal_approx(held_at), "it stays at the loudspeaker while the call runs")
	return true


func test_snitch_passes_over_a_speaker_that_is_too_close() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var from := Vector3(0.0, 0.0, 0.0)
	var close := _make_speaker(Vector3(0.0, 0.0, 5.0))
	var far := _make_speaker(Vector3(0.0, 0.0, -25.0), Vector3(0.0, 0.0, 1.0))
	check(from.distance_to(close.position) < 6.0 and from.distance_to(far.position) > 20.0, "control: one is 5 m away, the other 25 m")
	var snitch := _make_snitch(from)
	await physics_frames(SETTLE_FRAMES)
	check_eq(hunt.run_speakers, [far] as Array[Node3D], "it runs to the far loudspeaker, not to the one next to it")
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "it gets there")
	check(hunt.request_speakers[0] == far, "and asks at the far one")

	# The call is interrupted: the other loudspeaker is far enough from here, it runs back.
	Events.hunt_call_interrupted.emit(far)
	check(await _wait_until(func() -> bool: return hunt.runs.size() >= 2, 90), "after the stun it sets off again")
	check(hunt.run_speakers[1] == close, "to the other loudspeaker, now more than snitch/min_run away")
	check(snitch.state == Snitch.State.RUN, "control: it is running")
	return true


func test_with_every_speaker_close_it_runs_to_the_farthest() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var from := Vector3(0.0, 0.0, 0.0)
	_make_speaker(Vector3(0.0, 0.0, 4.0))
	var farthest := _make_speaker(Vector3(9.0, 0.0, 4.0))
	_make_speaker(Vector3(-5.0, 0.0, 4.0))
	_make_snitch(from)
	await physics_frames(SETTLE_FRAMES)
	check_eq(hunt.run_speakers, [farthest] as Array[Node3D], "all are closer than snitch/min_run: it takes the farthest")
	return true


func test_snitch_measures_the_run_by_route() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	# Both loudspeakers count as far enough here, so the route alone decides.
	Tuning.add_modifier(TUNING_SOURCE, &"snitch/min_run", Tuning.Op.SET, 5.0)
	var layout := RoomLayout.new()
	layout.size = Vector2(24.0, 14.0)
	# A long block between the snitch and the north wall, open only at its east end.
	layout.obstacles = [Rect2(-11.5, -1.0, 16.0, 1.5)]
	var nav := RoomNav.new(layout)
	var north := _make_speaker(Vector3(-4.0, 0.0, -7.0), Vector3(0.0, 0.0, 1.0))
	var east := _make_speaker(Vector3(12.0, 0.0, 3.0), Vector3(-1.0, 0.0, 0.0))
	var from := Vector3(-3.0, 0.0, 2.0)
	check(from.distance_to(north.position) < from.distance_to(east.position), "control: the north one is nearer in a straight line")
	var snitch := _make_snitch(from, null, nav)
	await physics_frames(SETTLE_FRAMES)
	check_eq(hunt.run_speakers, [east] as Array[Node3D], "it runs to the one with the shorter route")
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "it gets there")
	check(Enemy.flat_distance(snitch.global_position, east.position) < 2.0, "it stands at the east loudspeaker")
	check_near(12.0 - snitch.global_position.x, 1.0, "about 1 m from the east wall", 0.25)
	Tuning.remove_modifiers(TUNING_SOURCE)
	return true


func test_unanswered_request_is_repeated() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	hunt.answers = false
	_make_speaker(SPEAKER_A)
	var snitch := _make_snitch(START)
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "it asks")
	check_eq(snitch.state, Snitch.State.ASK, "it waits for an answer")
	# 0.5 s without an answer, then snitch/retry 1.0: the next request 1.5 s later.
	await physics_frames(80)
	check_eq(hunt.requests.size(), 1, "no second request before the retry time")
	await physics_frames(20)
	check_eq(hunt.requests.size(), 2, "the request is repeated after the retry time")
	await physics_frames(100)
	check_eq(hunt.requests.size(), 3, "and again")
	check_eq(hunt.runs.size(), 1, "all at the same loudspeaker, with one run")
	hunt.answers = true
	await physics_frames(100)
	check_eq(snitch.state, Snitch.State.HOLD, "an answer at last: it holds the line")
	var asked := hunt.requests.size()
	await physics_frames(120)
	check_eq(hunt.requests.size(), asked, "no more requests once the call runs")
	return true


func test_interrupted_call_stuns_it_then_it_runs_to_the_other_speaker() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var first := _make_speaker(SPEAKER_A)
	var second := _make_speaker(SPEAKER_B)
	var snitch: Snitch = await _snitch_on_the_line(hunt)
	check_eq(snitch.state, Snitch.State.HOLD, "control: it holds the line at the first loudspeaker")
	var held_at := snitch.global_position

	Events.hunt_call_interrupted.emit(first)
	check_eq(snitch.state, Snitch.State.WAIT, "a bullet in its loudspeaker stuns it")
	# snitch/stun 1.0 s.
	await physics_frames(55)
	check(snitch.global_position.is_equal_approx(held_at), "it does not move while stunned")
	check_eq(hunt.runs.size(), 1, "it has not set off again yet")
	await physics_frames(10)
	check_eq(hunt.runs.size(), 2, "after the stun it sets off again")
	check(hunt.run_speakers[1] == second, "to the other loudspeaker")
	check(await _wait_until(func() -> bool: return hunt.requests.size() >= 2, RUN_FRAMES), "it reaches the other loudspeaker and asks")
	check(hunt.request_speakers[1] == second, "the request names the other loudspeaker")
	check(Enemy.flat_distance(snitch.global_position, SPEAKER_B) < 2.0, "it stands at the other loudspeaker")

	# A call that ended at another loudspeaker is not its business.
	Events.hunt_call_interrupted.emit(first)
	check_eq(snitch.state, Snitch.State.HOLD, "somebody else's loudspeaker does not stun it")
	return true


func test_with_one_speaker_it_returns_to_the_same_one() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var only := _make_speaker(SPEAKER_A)
	var snitch: Snitch = await _snitch_on_the_line(hunt)
	Events.hunt_call_interrupted.emit(only)
	await physics_frames(70)
	check_eq(hunt.runs.size(), 2, "after the stun it sets off again")
	check(hunt.run_speakers[1] == only, "to the same loudspeaker: there is no other")
	check(await _wait_until(func() -> bool: return hunt.requests.size() >= 2, RUN_FRAMES), "and asks again")
	check_eq(snitch.state, Snitch.State.HOLD, "it holds the line again")
	return true


func test_finished_call_lets_it_rest_then_it_runs_to_the_other_speaker() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var first := _make_speaker(SPEAKER_A)
	var second := _make_speaker(SPEAKER_B)
	var snitch: Snitch = await _snitch_on_the_line(hunt)
	var held_at := snitch.global_position
	Events.hunt_reinforcements_called.emit(first, 3)
	check_eq(snitch.state, Snitch.State.WAIT, "the call went through: it rests")
	# snitch/rest 2.0 s.
	await physics_frames(115)
	check(snitch.global_position.is_equal_approx(held_at), "it does not move while resting")
	check_eq(hunt.runs.size(), 1, "it has not set off again yet")
	await physics_frames(10)
	check_eq(hunt.runs.size(), 2, "after the rest it sets off again")
	check(hunt.run_speakers[1] == second, "to the other loudspeaker")
	return true


func test_pushed_snitch_walks_back_and_asks_again() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var speaker := _make_speaker(SPEAKER_A)
	var snitch: Snitch = await _snitch_on_the_line(hunt)
	var post := snitch.global_position

	# A short push: the call goes on, the snitch walks back and holds on.
	snitch.apply_knockback(Vector3(0.0, 0.0, -8.0))
	check(await _wait_until(func() -> bool: return snitch.state == Snitch.State.RUN, 30), "the push moves it off its post and it starts back")
	check(await _wait_until(func() -> bool: return snitch.state == Snitch.State.HOLD, RUN_FRAMES), "it walks back to the loudspeaker")
	check(Enemy.flat_distance(snitch.global_position, post) <= 0.4, "back at its post")
	check_eq(hunt.requests.size(), 1, "the call still runs: no new request")

	# A long push: the hunt drops the call, the snitch walks back and asks again.
	snitch.apply_knockback(Vector3(0.0, 0.0, -20.0))
	await physics_frames(20)
	check(Enemy.flat_distance(snitch.global_position, SPEAKER_A) > 2.0, "control: pushed further than 2 m")
	Events.hunt_call_interrupted.emit(speaker)
	check_eq(snitch.state, Snitch.State.RUN, "it is on its way back, not stunned")
	check(await _wait_until(func() -> bool: return hunt.requests.size() >= 2, RUN_FRAMES), "back at the loudspeaker it asks again")
	check(hunt.request_speakers[1] == speaker, "at the same loudspeaker")
	check_eq(hunt.runs.size(), 1, "walking back is not a new run")
	check_eq(snitch.state, Snitch.State.HOLD, "it holds the line again")
	return true


func test_hunt_stopped_makes_it_stand_still() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	var sleeper := _make_snitch(START + Vector3(-6.0, 0.0, 0.0))
	sleeper.spawn_dormant()
	var runner := _make_snitch(START)
	await physics_frames(10)
	check_eq(runner.state, Snitch.State.RUN, "control: one is running")
	Events.hunt_stopped.emit()
	check_eq(runner.state, Snitch.State.STOPPED, "the runner stops")
	await physics_frames(5)
	var stopped_at := runner.global_position
	await physics_frames(120)
	check(runner.global_position.is_equal_approx(stopped_at), "it stands where it stopped")
	check_eq(hunt.requests.size(), 0, "and asks for nothing")

	# The one that had not set off has nothing to drop: woken later, it does its job.
	check_eq(sleeper.state, Snitch.State.IDLE, "a dormant snitch ignores the end of the hunt")
	sleeper.wake(0.0)
	check(await _wait_until(func() -> bool: return hunt.requests.has(sleeper), RUN_FRAMES), "woken later, it runs and asks")
	return true


func test_without_speakers_it_stays_at_its_post() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var snitch := _make_snitch(START)
	snitch.spawn_dormant()
	await physics_frames(SETTLE_FRAMES)
	snitch.wake(0.0)
	await physics_frames(120)
	check(snitch.is_active(), "it is awake")
	check_eq(snitch.state, Snitch.State.IDLE, "with no loudspeaker it has nothing to do")
	check(snitch.global_position.is_equal_approx(START), "it stays at its post")
	check_eq(hunt.runs.size() + hunt.requests.size(), 0, "and says nothing")
	return true


# --- harmless and fragile ----------------------------------------------------

func test_snitch_never_attacks() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	# The player stands right in its way.
	var target := _make_target(START + Vector3(0.0, 0.0, 1.2))
	var snitch := _make_snitch(START, target)
	check(snitch.get_node_or_null(^"Telegraph") == null, "it has no attack to telegraph")
	await physics_frames(240)
	check_near(target.health.hp, TARGET_HP, "running into the player deals no damage")
	check_eq(tree.get_nodes_in_group(EnemyProjectile.GROUP).size(), 0, "it fires nothing")
	# Let it through, then stand next to it at the loudspeaker.
	target.position = Vector3(30.0, 0.0, 0.0)
	check(await _wait_until(func() -> bool: return snitch.state == Snitch.State.HOLD, RUN_FRAMES), "it reaches the loudspeaker")
	target.position = snitch.global_position + Vector3(0.0, 0.0, -0.8)
	await physics_frames(180)
	check_near(target.health.hp, TARGET_HP, "standing next to it deals no damage either")
	check_eq(hunt.requests.size(), 1, "control: it did its own job meanwhile")
	return true


func test_one_bullet_or_one_swing_kills_it() -> bool:
	_begin()
	# Ids, not nodes: a dead snitch is freed before the later checks read the list.
	var deaths: Array[int] = []
	var on_death := func(enemy: Node3D, _hit: HitInfo) -> void: deaths.append(enemy.get_instance_id())
	Events.enemy_died.connect(on_death)
	var loadout := _make_loadout(Vector3.ZERO, Vector3.FORWARD)
	var shot := _make_snitch(Vector3(0.0, 0.0, -6.0))
	shot.spawn_dormant()
	var shot_id := shot.get_instance_id()
	await physics_frames(SETTLE_FRAMES)
	check(loadout.gun.try_fire(), "shot fired")
	check_eq(deaths, [shot_id] as Array[int], "one bullet kills a snitch")
	await seconds(GUN_WAIT)

	deaths.clear()
	var struck := _make_snitch(Vector3(0.0, 0.0, -1.5))
	struck.spawn_dormant()
	var struck_id := struck.get_instance_id()
	await physics_frames(SETTLE_FRAMES)
	check_eq(loadout.gun.ammo, 5, "control: one round is missing")
	check(loadout.melee.try_swing(), "swing started")
	await physics_frames(SWING_FRAMES)
	check_eq(deaths, [struck_id] as Array[int], "one swing kills a snitch")
	check_eq(loadout.gun.ammo, 6, "the kill by a swing returns ammo as usual")
	Events.enemy_died.disconnect(on_death)
	return true


func test_bullet_at_the_speaker_does_not_have_to_go_through_the_snitch() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var speaker := _make_speaker(SPEAKER_A)
	var snitch: Snitch = await _snitch_on_the_line(hunt)
	var silenced := [0]
	speaker.call_interrupted.connect(func() -> void: silenced[0] += 1)
	speaker.start_call(60.0)
	# From the middle of the room, and from both sides at 30 degrees to the axis.
	var shots := 0
	for aside: float in [0.0, -3.5, 3.5]:
		var from := Vector3(SPEAKER_A.x + aside, 0.0, SPEAKER_A.z - 6.0)
		var loadout := _make_loadout(from, speaker.hurtbox.global_position - from)
		await physics_frames(SETTLE_FRAMES)
		if not speaker.is_calling():
			speaker.start_call(60.0)
		check(loadout.gun.try_fire(), "shot at the loudspeaker from %s m aside" % aside)
		shots += 1
		check_eq(silenced[0], shots, "the bullet from %s m aside reaches the loudspeaker" % aside)
		check_near(snitch.health.hp, 2.0, "and leaves the snitch alone")
	return true


func test_dormant_snitch_sleeps_like_the_rest_but_keeps_its_antenna() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	var target := _make_target(START + Vector3(0.0, 0.0, 1.5))
	var snitch := _make_snitch(START, target)
	snitch.spawn_dormant()
	await physics_frames(120)
	check(snitch.is_dormant() and not snitch.is_active(), "dormant and inactive")
	check(snitch.global_position.is_equal_approx(START), "it stays at its post")
	check_eq(snitch.state, Snitch.State.IDLE, "its state machine has not started")
	check_eq(hunt.runs.size() + hunt.requests.size(), 0, "it says nothing")
	check(snitch.flash_mesh.material_override != null, "the body is dimmed")
	check(not (snitch.visual.get_node(^"Visor") as Node3D).visible, "the visor is dark")
	check((snitch.visual.get_node(^"Rod") as Node3D).visible, "the antenna stays")
	check((snitch.visual.get_node(^"Tip") as Node3D).visible, "and so does its tip")

	check(snitch.hurtbox.take_hit(_bullet(1.0, Vector3.LEFT, 6.0)), "a hit lands on a dormant snitch")
	check_near(snitch.health.hp, 1.0, "hp reduced")
	await physics_frames(20)
	check(snitch.is_dormant(), "the hit does not wake it")
	check_eq(hunt.runs.size(), 0, "and does not send it running")

	snitch.wake(WAKE_SEC)
	check(snitch.get_node_or_null(^"AlertMark") is Label3D, "the alert mark is shown")
	check(snitch.flash_mesh.material_override == null, "the awake look returns")
	check(await _wait_until(func() -> bool: return hunt.runs.has(snitch), 30), "after the mark it sets off")
	return true


func test_spawn_in_snitch_sets_off_after_its_spawn_mark() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	var snitch := _make_snitch(START)
	snitch.spawn_in(0.5)
	await physics_frames(20)
	check(not snitch.is_active(), "inactive in the spawn mark")
	check_eq(hunt.runs.size(), 0, "it does not set off in the spawn mark")
	await physics_frames(20)
	check_eq(hunt.runs, [snitch] as Array[Node3D], "after the mark it sets off")
	return true


# --- nimble (QA Q8-2) --------------------------------------------------------

## Two walls along X, `width` apart, from x = -6 to x = 6: nobody passes side by side.
func _make_corridor(width: float) -> void:
	for side: float in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		wall.collision_layer = Layers.WORLD
		wall.collision_mask = 0
		var shape := BoxShape3D.new()
		shape.size = Vector3(12.0, 2.0, 1.0)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		wall.add_child(collider)
		wall.position = Vector3(0.0, 1.0, side * (width * 0.5 + 0.5))
		_world.add_child(wall)


## A loudspeaker beyond the east end of the corridor, facing west.
func _make_speaker_past_the_corridor() -> Loudspeaker:
	return _make_speaker(Vector3(14.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0))


func test_snitch_and_an_oncoming_raider_pass_each_other_in_a_corridor() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_corridor(1.5)
	_make_speaker_past_the_corridor()
	var target := _make_target(Vector3(-14.0, 0.0, 0.0))
	var snitch := _make_snitch(Vector3(-9.0, 0.0, 0.0))
	var raider := RAIDER_SCENE.instantiate() as Raider
	raider.setup(target, null)
	raider.position = Vector3(9.0, 0.0, 0.0)
	_world.add_child(raider)
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "the snitch gets through the corridor to its loudspeaker")
	check(snitch.global_position.x > 12.0, "it stands past the corridor, at x = %.1f" % snitch.global_position.x)
	check(await _wait_until(func() -> bool: return raider.global_position.x < -6.0, RUN_FRAMES), "the raider gets through the other way, it is at x = %.1f" % raider.global_position.x)
	return true


func test_snitch_runs_through_dormant_enemies_on_its_route() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_corridor(1.5)
	_make_speaker_past_the_corridor()
	var posts: Array[Vector3] = [Vector3(-1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0)]
	var sleepers: Array[Enemy] = []
	for i in posts.size():
		var sleeper := (HEAVY_SCENE if i == 0 else RAIDER_SCENE).instantiate() as Enemy
		sleeper.setup(null, null)
		sleeper.position = posts[i]
		_world.add_child(sleeper)
		sleeper.spawn_dormant()
		sleepers.append(sleeper)
	var snitch := _make_snitch(Vector3(-9.0, 0.0, 0.0))
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "the snitch gets past the dormant pair to its loudspeaker")
	check(snitch.global_position.x > 12.0, "it stands past the corridor, at x = %.1f" % snitch.global_position.x)
	for i in posts.size():
		check(sleepers[i].global_position.is_equal_approx(posts[i]), "the dormant enemy %d was not pushed off its post" % i)
		check(sleepers[i].is_dormant(), "and still sleeps")
	return true


func test_the_player_in_a_doorway_stops_the_snitch() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_corridor(1.5)
	_make_speaker_past_the_corridor()
	var blocker := _make_target(Vector3(0.0, 0.0, 0.0))
	var snitch := _make_snitch(Vector3(-9.0, 0.0, 0.0))
	await physics_frames(300)
	# Bodies touch 0.72 m apart; pressed to the corridor's side the snitch gets a little closer along X.
	check(snitch.global_position.x < -0.5, "the player's body stops it, it is at x = %.2f" % snitch.global_position.x)
	check(snitch.global_position.x > -1.5, "control: it ran right up to the player")
	check_eq(snitch.state, Snitch.State.RUN, "it keeps trying")
	check_eq(hunt.requests.size(), 0, "and has not reached its loudspeaker")
	check_near(blocker.health.hp, TARGET_HP, "pressing into the player deals no damage")
	blocker.position = Vector3(0.0, 0.0, 30.0)
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "the way is free: it runs on and asks")
	return true


# --- the hunt is cut or switched off (QA Q8-1, N-1) -----------------------------

func test_cut_call_makes_it_ask_again_while_the_player_lives() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	var player := _make_target(Vector3(-30.0, 0.0, -30.0))
	var snitch := _make_snitch(START, player)
	check(await _wait_until(func() -> bool: return snitch.state == Snitch.State.HOLD, RUN_FRAMES), "control: it holds the line")
	var held_at := snitch.global_position

	Events.hunt_stopped.emit()
	check_eq(snitch.state, Snitch.State.WAIT, "the call was cut by somebody else: it waits")
	# snitch/retry 1.0 s.
	await physics_frames(55)
	check_eq(hunt.requests.size(), 1, "no new request before the retry time")
	await physics_frames(10)
	check_eq(hunt.requests.size(), 2, "then it asks again")
	check(hunt.request_speakers[1] == hunt.request_speakers[0], "at the same loudspeaker")
	check(snitch.global_position.is_equal_approx(held_at), "without leaving its post")
	check_eq(hunt.runs.size(), 1, "and without a new run")
	check_eq(snitch.state, Snitch.State.HOLD, "it holds the line again")

	# The player dies: the next stop is for good.
	player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_AREA))
	Events.hunt_stopped.emit()
	check_eq(snitch.state, Snitch.State.STOPPED, "with the player dead it stops for good")
	await physics_frames(150)
	check_eq(hunt.requests.size(), 2, "and asks for nothing more")
	return true


func test_cut_call_does_not_stop_a_snitch_on_its_way() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	var player := _make_target(Vector3(-30.0, 0.0, -30.0))
	var snitch := _make_snitch(START, player)
	await physics_frames(10)
	check_eq(snitch.state, Snitch.State.RUN, "control: it is running")
	Events.hunt_stopped.emit()
	check_eq(snitch.state, Snitch.State.RUN, "it runs on")
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "and asks when it gets there")
	return true


func test_with_the_hunt_switched_off_the_snitch_does_nothing() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	_make_speaker(SPEAKER_A)
	_make_speaker(SPEAKER_B)
	var player := _make_target(Vector3(-30.0, 0.0, -30.0))
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	var snitch := _make_snitch(START, player)
	snitch.spawn_dormant()
	await physics_frames(SETTLE_FRAMES)
	snitch.wake(0.0)
	await physics_frames(120)
	check(snitch.is_active(), "control: it is awake")
	check(snitch.global_position.is_equal_approx(START), "with the hunt off it stays at its post")
	check_eq(hunt.runs.size() + hunt.requests.size(), 0, "and says nothing")

	Tuning.remove_modifiers(TUNING_SOURCE)
	await physics_frames(3)
	check_eq(hunt.runs.size(), 1, "the hunt is back: it sets off")

	# Switched off in the middle of the run: it stands where that found it.
	await physics_frames(30)
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	await physics_frames(5)
	var stopped_at := snitch.global_position
	await physics_frames(120)
	check(snitch.global_position.is_equal_approx(stopped_at), "switched off on the way, it stands still")
	check_eq(hunt.requests.size(), 0, "and reaches no loudspeaker")
	check_eq(hunt.runs.size(), 1, "and announces no run")

	Tuning.remove_modifiers(TUNING_SOURCE)
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "switched on, it finishes the errand")
	check_eq(hunt.runs.size(), 2, "as a new run")
	check_eq(snitch.state, Snitch.State.HOLD, "control: it holds the line")

	# Switched off at the loudspeaker, as the debug panel does during a call.
	var held_at := snitch.global_position
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/enabled", Tuning.Op.SET, 0.0)
	Events.hunt_stopped.emit()
	await physics_frames(150)
	check(snitch.global_position.is_equal_approx(held_at), "switched off at the loudspeaker, it stays there")
	check_eq(hunt.requests.size(), 1, "and does not ask while the hunt is off")
	Tuning.remove_modifiers(TUNING_SOURCE)
	await physics_frames(3)
	check_eq(hunt.requests.size(), 2, "switched on, it asks again at once")
	check(hunt.request_speakers[1] == hunt.request_speakers[0], "at the loudspeaker it stands at")
	check_eq(hunt.runs.size(), 2, "without running anywhere")
	check(snitch.state != Snitch.State.STOPPED, "it never stops for good while the player lives")
	return true


# --- loudspeakers on inner walls (stage 9) ----------------------------------------

func test_snitch_uses_loudspeakers_on_an_inner_wall() -> bool:
	_begin()
	var hunt := FakeHunt.new()
	var layout := RoomLayout.new()
	layout.size = Vector2(30.0, 20.0)
	# A wall 2 m thick in the middle of the floor, open at both ends, with a
	# loudspeaker on each face. No loudspeaker hangs on the edge of the floor.
	layout.obstacles = [Rect2(-1.0, -6.0, 2.0, 12.0)]
	var nav := RoomNav.new(layout)
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 12.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0.0, 1.0, 0.0)
	_world.add_child(wall)
	var west := _make_speaker(Vector3(-1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0))
	var east := _make_speaker(Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	var snitch := _make_snitch(Vector3(-8.0, 0.0, 0.0), null, nav)
	await physics_frames(SETTLE_FRAMES)
	# 7 m to the west face, about 18 m round the wall to the east one; snitch/min_run is 14.
	check_eq(hunt.run_speakers, [east] as Array[Node3D], "it runs round the wall to the loudspeaker on its far face")
	check(await _wait_until(func() -> bool: return not hunt.requests.is_empty(), RUN_FRAMES), "and gets there")
	check_near(snitch.global_position.x, 1.0 + Snitch.POST_FORWARD, "it stands in front of the east face", 0.25)
	check_near(absf(snitch.global_position.z), Snitch.POST_SIDE, "to one side of the loudspeaker", 0.25)
	check(snitch.facing.dot(Vector3.LEFT) > 0.5, "and looks at it")
	check_eq(snitch.state, Snitch.State.HOLD, "it holds the line")

	# Shot down: the other one is on the other face of the same wall.
	Events.hunt_call_interrupted.emit(east)
	check(await _wait_until(func() -> bool: return hunt.requests.size() >= 2, RUN_FRAMES), "after a silenced call it reaches the other loudspeaker")
	check(hunt.request_speakers[1] == west, "the one on the west face")
	check_near(snitch.global_position.x, -1.0 - Snitch.POST_FORWARD, "it stands in front of the west face", 0.25)
	return true


# --- the post is a place, not a neighbourhood (stage 9) ----------------------------

func test_snitch_stands_on_its_post_whichever_way_it_came() -> bool:
	# Where it stops used to depend on the tick it came within ARRIVE_RADIUS on:
	# anywhere up to 0.2 m from the post.
	var stood: Array[Vector3] = []
	var starts: Array[Vector3] = [START, START + Vector3(0.37, 0.0, 0.23), START + Vector3(0.05, 0.0, 2.11)]
	for start in starts:
		_begin()
		var hunt := FakeHunt.new()
		_make_speaker(SPEAKER_A)
		var snitch := _make_snitch(start)
		var fastest := 0.0
		for i in RUN_FRAMES:
			await physics_frames(1)
			fastest = maxf(fastest, snitch.velocity.length())
			if not hunt.requests.is_empty():
				break
		check(not hunt.requests.is_empty(), "control: it got to the loudspeaker from %s" % start)
		await physics_frames(SETTLE_FRAMES)
		stood.append(snitch.global_position)
		check(fastest <= 6.0 + 0.01, "it never ran faster than snitch/speed on the way, the last step included (%.2f m/s)" % fastest)
		# From these starts the nearer side of the loudspeaker is the same one.
		var post := SPEAKER_A + INTO_ROOM * Snitch.POST_FORWARD + Vector3(signf(snitch.global_position.x - SPEAKER_A.x), 0.0, 0.0) * Snitch.POST_SIDE
		check(Enemy.flat_distance(snitch.global_position, post) <= Snitch.LANDING_EPS, "it stands on the post itself, %.3f m off" % Enemy.flat_distance(snitch.global_position, post))
	check(Enemy.flat_distance(stood[0], stood[1]) <= 2.0 * Snitch.LANDING_EPS, "two runs end on the same spot")
	return true
