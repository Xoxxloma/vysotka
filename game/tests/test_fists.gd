extends TestCase

const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")

## Longer than fists/windup: the punch has landed.
const PUNCH_FRAMES := 6
const SETTLE_FRAMES := 3
const SOURCE := &"test_fists"
## What a dummy starts with (dummy/hp).
const DUMMY_HP := 60.0


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


## Owner that can dash, die and lose control, like the player.
class OwnerStub:
	extends AimStub

	var dashing: bool = false
	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		add_child(health)

	func is_dashing() -> bool:
		return dashing


var _aim: AimStub


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS

## Fists under a stub owner standing at the origin and aiming at -Z.
func _make_fists(owner_stub: AimStub = null) -> Fists:
	Tuning.remove_modifiers(SOURCE)
	_aim = owner_stub if owner_stub != null else AimStub.new()
	var fists := Fists.new()
	fists.name = "Fists"
	_aim.add_child(fists)
	add_node(_aim)
	return fists


func _make_dummy(at: Vector3, respawn: bool = false) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = respawn
	dummy.position = at
	add_node(dummy)
	return dummy


func _make_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	add_node(wall)
	return wall


func test_fists_take_aim_from_parent() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	check(fists.aimer == _aim, "nearest parent with get_aim_direction() becomes the aimer")
	_aim.direction = Vector3(3.0, 5.0, 0.0)
	check(fists.aim_direction().is_equal_approx(Vector3.RIGHT), "aim is flattened and normalized")
	check_near(fists.attack_origin().y, 1.0, "attacks start 1 m above the floor")
	return true


func test_fists_without_aimer_use_own_forward() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var fists := Fists.new()
	fists.rotation.y = PI * 0.5
	add_node(fists)
	# -Z turned by 90 degrees is -X.
	var ahead := _make_dummy(Vector3(-1.5, 0.0, 0.0))
	var aside := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	check(fists.aimer == null, "no aimer found")
	check(fists.try_swing(), "punches without an aimer")
	await physics_frames(PUNCH_FRAMES)
	check_near(ahead.health.hp, DUMMY_HP - 10.0, "the punch goes along the node's own -Z")
	check_near(aside.health.hp, DUMMY_HP, "and not where an aimer would have pointed")
	return true


func test_numbers_come_from_the_rules() -> bool:
	_make_fists()
	await physics_frames(1)
	for key: StringName in Fists.TUNING:
		check(Tuning.has_key(key), "fists key `%s` is registered before the first punch" % key)
	# Rules, section 2 and the Numbers table.
	var expected: Dictionary[StringName, float] = {
		&"fists/damage": 10.0, &"fists/range": 2.2, &"fists/arc_deg": 110.0,
		&"fists/interval": 0.28, &"fists/knockback": 3.0, &"fists/damage_scale": 1.0,
		&"fists/finisher_damage": 15.0, &"fists/finisher_knockback": 12.0,
		&"fists/combo_window": 0.6, &"fists/finisher_recovery": 0.45,
	}
	for key: StringName in expected:
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	return true


func test_punch_hits_only_inside_arc_and_range() -> bool:
	var fists := _make_fists()
	var front := _make_dummy(Vector3(0.0, 0.0, -1.5))
	var behind := _make_dummy(Vector3(0.0, 0.0, 1.5))
	var side := _make_dummy(Vector3(1.5, 0.0, 0.0))
	var far := _make_dummy(Vector3(0.0, 0.0, -6.0))
	# 50 degrees off the aim: inside the half arc of 55.
	var edge_in := _make_dummy(Vector3(sin(deg_to_rad(50.0)) * 1.6, 0.0, -cos(deg_to_rad(50.0)) * 1.6))
	# 60 degrees off the aim on the other side: outside it.
	var edge_out := _make_dummy(Vector3(-sin(deg_to_rad(60.0)) * 1.6, 0.0, -cos(deg_to_rad(60.0)) * 1.6))
	await physics_frames(SETTLE_FRAMES)
	var landed: Array[Hurtbox] = []
	var kinds: Array[StringName] = []
	fists.hit_landed.connect(func(hurtbox: Hurtbox, hit: HitInfo) -> void:
		landed.append(hurtbox)
		kinds.append(hit.kind)
	)

	check(fists.try_swing(), "punch started")
	check_near(front.health.hp, DUMMY_HP, "nothing lands before the windup ends")
	await physics_frames(PUNCH_FRAMES)
	check_near(front.health.hp, DUMMY_HP - 10.0, "target in the arc took fists/damage")
	check_near(edge_in.health.hp, DUMMY_HP - 10.0, "target 50 degrees off the aim is inside the 110 degree arc")
	check_near(edge_out.health.hp, DUMMY_HP, "target 60 degrees off the aim is outside it")
	check_near(behind.health.hp, DUMMY_HP, "target behind is not hit")
	check_near(side.health.hp, DUMMY_HP, "target at 90 degrees is outside the arc")
	check_near(far.health.hp, DUMMY_HP, "target beyond fists/range is not hit")
	check_eq(landed.size(), 2, "hit_landed once for each target in the arc")
	check(landed.has(front.hurtbox) and landed.has(edge_in.hurtbox), "and for nobody else")
	check_eq(kinds, [HitInfo.KIND_MELEE, HitInfo.KIND_MELEE] as Array[StringName], "a punch is a melee hit")
	return true


func test_punch_hits_each_target_once_and_reports_the_count() -> bool:
	var fists := _make_fists()
	var left := _make_dummy(Vector3(-0.6, 0.0, -1.4))
	var right := _make_dummy(Vector3(0.6, 0.0, -1.4))
	await physics_frames(SETTLE_FRAMES)
	var resolved: Array[Vector2i] = []
	fists.swing_resolved.connect(func(hits: int, kills: int) -> void: resolved.append(Vector2i(hits, kills)))
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_near(left.health.hp, DUMMY_HP - 10.0, "left target hit once")
	check_near(right.health.hp, DUMMY_HP - 10.0, "right target hit once")
	check_eq(str(resolved), str([Vector2i(2, 0)]), "the punch reports two hits and no kill")
	return true


func test_punch_pushes_lightly_away_from_the_player() -> bool:
	var fists := _make_fists()
	var dummy := _make_dummy(Vector3(0.9, 0.0, -1.2))
	await physics_frames(SETTLE_FRAMES)
	var hits: Array[HitInfo] = []
	fists.hit_landed.connect(func(_hurtbox: Hurtbox, hit: HitInfo) -> void: hits.append(hit))
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_eq(hits.size(), 1, "the punch landed")
	if hits.size() == 1:
		var away := Vector3(0.9, 0.0, -1.2).normalized()
		check_near(hits[0].knockback, 3.0, "fists/knockback: 3 m/s")
		check(hits[0].direction.is_equal_approx(away), "the push goes from the player to the target, got %s" % hits[0].direction)
		check(hits[0].source == _aim, "the owner is the source of the hit")
	return true


func test_damage_is_made_by_player_damage() -> bool:
	var fists := _make_fists()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	# Psychosis: every source of the player's damage.
	Tuning.add_modifier(SOURCE, &"player/damage_scale", Tuning.Op.MUL, 1.5)
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_near(dummy.health.hp, DUMMY_HP - 15.0, "player/damage_scale 1.5 makes a punch 15")
	# Longer than the combo window: every punch here is the first of its series.
	await seconds(0.7)
	# Rage: the fists only.
	Tuning.add_modifier(SOURCE, &"fists/damage_scale", Tuning.Op.MUL, 2.0)
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_near(dummy.health.hp, DUMMY_HP - 15.0 - 30.0, "and with fists/damage_scale 2 the next one is 30")
	Tuning.remove_modifiers(SOURCE)
	await seconds(0.7)
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_near(dummy.health.hp, DUMMY_HP - 15.0 - 30.0 - 10.0, "without modifiers a punch is 10 again")
	return true


func test_interval_between_punches() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)
	check(fists.try_swing(), "first punch")
	check(not fists.try_swing(), "a second punch at once is refused")
	await seconds(0.2)
	check(not fists.try_swing(), "still too early 0.2 s after the first")
	await seconds(0.1)
	check(fists.try_swing(), "punches again once fists/interval (0.28 s) has passed")
	check_eq(swings[0], 2, "swing_started once per punch")
	return true


func test_press_is_buffered_briefly() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)

	fists.try_swing()
	await seconds(0.05)
	fists.press()
	await seconds(0.35)
	check_eq(swings[0], 1, "a press 0.23 s before the fists are ready is dropped")

	check(fists.try_swing(), "second punch")
	await seconds(0.22)
	fists.press()
	await seconds(0.15)
	check_eq(swings[0], 3, "a press 0.06 s before the fists are ready is kept and punches")
	return true


func test_punch_action_punches_and_disabled_fists_ignore_it() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)

	fists.enabled = false
	Input.action_press(&"punch")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"punch")
	await physics_frames(SETTLE_FRAMES)
	check_eq(swings[0], 0, "disabled fists ignore the punch action")

	fists.enabled = true
	Input.action_press(&"punch")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"punch")
	check_eq(swings[0], 1, "enabled fists punch on the punch action")
	return true


func test_punch_does_not_reach_through_walls() -> bool:
	var fists := _make_fists()
	var covered := _make_dummy(Vector3(0.0, 0.0, -1.8))
	var open := _make_dummy(Vector3(1.2, 0.0, -1.2))
	# Thin wall between the player and `covered` only.
	_make_wall(Vector3(-0.5, 1.0, -0.9), Vector3(1.6, 3.0, 0.2))
	await physics_frames(SETTLE_FRAMES)
	fists.try_swing()
	await physics_frames(PUNCH_FRAMES)
	check_near(covered.health.hp, DUMMY_HP, "target behind a wall is not hit")
	check_near(open.health.hp, DUMMY_HP - 10.0, "target in the open is hit by the same punch")
	return true


func test_punch_is_reported_for_sound() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	var heard := [0]
	var on_swing := func() -> void: heard[0] += 1
	Events.player_swung.connect(on_swing)
	fists.try_swing()
	fists.try_swing()
	check_eq(heard[0], 1, "Events.player_swung once per started punch")
	Events.player_swung.disconnect(on_swing)
	return true


func test_punch_pressed_during_dash_comes_out_after_it() -> bool:
	var stub := OwnerStub.new()
	var fists := _make_fists(stub)
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)

	stub.dashing = true
	fists.press()
	check(not fists.try_swing(), "a direct punch is refused during the dash")
	# Longer than the buffer (0.1 s): the press must outlive the whole dash.
	await seconds(0.3)
	check_eq(swings[0], 0, "no punch while the dash is running")
	check_near(dummy.health.hp, DUMMY_HP, "no damage out of the dash")
	stub.dashing = false
	await physics_frames(2)
	check_eq(swings[0], 1, "the punch pressed during the dash starts right after it")
	return true


func test_disabling_cancels_punch_in_windup() -> bool:
	var fists := _make_fists()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	var resolved := [0]
	fists.swing_resolved.connect(func(_hits: int, _kills: int) -> void: resolved[0] += 1)
	check(fists.try_swing(), "punch started")
	await physics_frames(1)
	fists.enabled = false
	await physics_frames(PUNCH_FRAMES)
	check_near(dummy.health.hp, DUMMY_HP, "a punch cancelled in its windup deals no damage")
	check_eq(resolved[0], 0, "it never lands")
	fists.enabled = true
	check(not fists.try_swing(), "the cancelled punch still spent its interval")
	return true


func test_punch_of_dead_owner_deals_no_damage() -> bool:
	var stub := OwnerStub.new()
	var fists := _make_fists(stub)
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	check(fists.try_swing(), "punch started")
	# Dies in the windup; nobody has disabled the fists.
	stub.health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_CONTACT))
	await physics_frames(PUNCH_FRAMES)
	check_near(dummy.health.hp, DUMMY_HP, "the punch of an owner who died in the windup deals no damage")
	return true


func test_owner_without_control_does_not_punch() -> bool:
	var stub := OwnerStub.new()
	var fists := _make_fists(stub)
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)
	stub.control_enabled = false
	Input.action_press(&"punch")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"punch")
	await physics_frames(SETTLE_FRAMES)
	check_eq(swings[0], 0, "no punch while the owner's control is off (an end screen is open)")
	stub.control_enabled = true
	await seconds(0.3)
	check_eq(swings[0], 0, "and the press made then does not come out later")
	Input.action_press(&"punch")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"punch")
	check_eq(swings[0], 1, "with control back the fists punch again")
	return true


func test_player_kills_a_creep_with_three_punches() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	# No target: the creep stands and takes it.
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, -1.5)
	add_node(creep)
	await physics_frames(SETTLE_FRAMES)
	var deaths: Array[HitInfo] = []
	var on_died := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			deaths.append(hit)
	Events.enemy_died.connect(on_died)
	var punches := 0
	for i in 3:
		check(is_instance_valid(creep) and not creep.health.is_dead(), "the creep is alive before punch %d" % (i + 1))
		Input.action_press(&"punch")
		await physics_frames(2)
		Input.action_release(&"punch")
		punches += 1
		# Rules: not less than 0.28 s between punches.
		await seconds(0.32)
	Events.enemy_died.disconnect(on_died)
	check_eq(deaths.size(), 1, "a creep of 30 hp is dead after the series of three punches")
	if deaths.size() == 1:
		check_eq(deaths[0].kind, HitInfo.KIND_MELEE, "killed by a punch")
		check(deaths[0].source == player, "by the player")
	return true


## Punches three times in a row and returns the hits that landed.
func _series(fists: Fists, gap: float) -> Array[HitInfo]:
	var hits: Array[HitInfo] = []
	fists.hit_landed.connect(func(_hurtbox: Hurtbox, hit: HitInfo) -> void: hits.append(hit))
	for i in 3:
		if not fists.try_swing():
			failures.append("punch %d of the series was refused" % (i + 1))
		await seconds(gap)
	return hits


func test_series_of_three_is_10_10_15() -> bool:
	var fists := _make_fists()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.0))
	await physics_frames(SETTLE_FRAMES)
	var steps: Array[int] = []
	fists.swing_started.connect(func() -> void: steps.append(fists.combo_step()))
	var hits := await _series(fists, 0.3)
	check_eq(steps, [0, 1, 2] as Array[int], "the punches are the first, the second and the third")
	check_eq(hits.size(), 3, "all three landed")
	if hits.size() == 3:
		# Rules, section 2.1-2.2.
		check_near(hits[0].amount, 10.0, "first punch: 10")
		check_near(hits[1].amount, 10.0, "second punch: 10")
		check_near(hits[2].amount, 15.0, "third punch: 15")
		check_near(hits[0].knockback, 3.0, "first punch pushes at 3 m/s")
		check_near(hits[1].knockback, 3.0, "second punch pushes at 3 m/s")
		check_near(hits[2].knockback, 12.0, "third punch knocks back at 12 m/s")
		check_eq(hits[2].tag, Fists.FINISHER_TAG, "the third hit is marked as the finisher")
		check_eq(hits[0].tag, &"", "the first is not")
	check_near(dummy.health.hp, DUMMY_HP - 35.0, "35 damage in all")
	return true


func test_finisher_knocks_back_about_two_and_a_half_metres() -> bool:
	var fists := _make_fists()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.0))
	await physics_frames(SETTLE_FRAMES)
	await _series(fists, 0.3)
	await seconds(0.8)
	# Rules: 12 m/s, about 2.4 m; the two light pushes add about 0.15 m each.
	var travelled := -dummy.global_position.z - 1.0
	check(travelled > 2.2 and travelled < 3.2, "the finisher threw the target back by about 2.4 m, got %.2f" % travelled)
	return true


func test_series_starts_over_after_the_window() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	fists.try_swing()
	await seconds(0.5)
	check(fists.try_swing(), "0.5 s after the first punch")
	check_eq(fists.combo_step(), 1, "inside the window of 0.6 s the series goes on")
	await seconds(0.7)
	check(fists.try_swing(), "0.7 s after the second punch")
	check_eq(fists.combo_step(), 0, "past the window the series starts over")
	check(not fists.is_finisher(), "so this punch is no finisher")
	return true


func test_pause_after_the_finisher() -> bool:
	var fists := _make_fists()
	await physics_frames(SETTLE_FRAMES)
	for i in 2:
		fists.try_swing()
		await seconds(0.3)
	check(fists.try_swing(), "the third punch")
	check(fists.is_finisher(), "is the finisher")
	await seconds(0.3)
	check(not fists.try_swing(), "0.3 s after the finisher the fists still rest (the interval of a punch is not enough)")
	await seconds(0.17)
	check(fists.try_swing(), "0.47 s after it they punch again: the pause is 0.45 s")
	check_eq(fists.combo_step(), 0, "and a new series begins")
	return true


# --- the strike out of a dash (rules, section 1.6, D-038) ----------------------------

const DASH_SOURCE := &"test_fists_dash"


func test_dash_strike_numbers_come_from_the_rules() -> bool:
	_make_fists()
	await physics_frames(1)
	var expected: Dictionary[StringName, float] = {
		&"player/dash_strike": 1.0, &"player/dash_strike_window": 0.15,
		&"player/dash_strike_lunge": 1.5, &"player/dash_strike_damage": 15.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	return true


## A player looking along -Z, a dummy far ahead, and his fists.
func _dash_scene(dummy_at: Vector3) -> Array:
	Tuning.remove_modifiers(DASH_SOURCE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	var dummy := _make_dummy(dummy_at)
	return [player, player.get_node(^"WeaponMount/Fists") as Fists, dummy]


func _dash(player: Player) -> void:
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")


var _struck: Array[int] = []


func _on_struck(hits: int) -> void:
	_struck.append(hits)


func test_a_press_in_the_dash_lunges_and_strikes_along_it() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -6.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	var dummy: Dummy = scene[2]
	await physics_frames(SETTLE_FRAMES)
	var hits: Array[HitInfo] = []
	fists.hit_landed.connect(func(_hurtbox: Hurtbox, hit: HitInfo) -> void: hits.append(hit))
	_struck.clear()
	Events.player_dash_struck.connect(_on_struck)
	await _dash(player)
	check(player.is_dashing(), "the dash is on: the case under test")
	fists.press()
	var dash_end := 0.0
	for i in 30:
		await physics_frames(1)
		if not player.is_dashing():
			break
	dash_end = player.global_position.z
	check(fists.is_dash_striking() or not hits.is_empty(), "right after the dash: the strike")
	await seconds(0.3)
	var lunge := dash_end - player.global_position.z
	check_near(lunge, 1.5, "the lunge is player/dash_strike_lunge long, along the dash", 0.15)
	check_eq(hits.size(), 1, "the blow lands on the dummy 1 m ahead of the lunge")
	if hits.size() == 1:
		check_near(hits[0].amount, 15.0, "for player/dash_strike_damage")
		check_near(hits[0].knockback, 12.0, "knocking back like the finisher")
		check_eq(hits[0].tag, Fists.DASH_STRIKE_TAG, "marked as the strike out of a dash")
		check_eq(hits[0].kind, HitInfo.KIND_MELEE, "a blow of the fists")
	check_eq(_struck, [1] as Array[int], "Events.player_dash_struck(1): the log counts it apart")
	check_near(dummy.health.hp, DUMMY_HP - 15.0, "one blow")
	Events.player_dash_struck.disconnect(_on_struck)
	return true


func test_the_series_starts_over_after_a_pause() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -6.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	await physics_frames(SETTLE_FRAMES)
	# Two punches of a series first: the strike out of the dash resets it.
	fists.try_swing()
	await seconds(0.3)
	fists.try_swing()
	check_eq(fists.combo_step(), 1, "control: the second punch of a series")
	await seconds(0.3)
	await _dash(player)
	for i in 30:
		await physics_frames(1)
		if not player.is_dashing():
			break
	check(fists.try_dash_strike(), "within the window after the dash: the strike")
	await seconds(Fists.DASH_STRIKE_LUNGE_SEC + 0.3)
	check(not fists.try_swing(), "0.3 s after the blow the fists still rest")
	await seconds(0.2)
	check(fists.try_swing(), "after the pause of 0.45 s they punch")
	check_eq(fists.combo_step(), 0, "the series starts over")
	check(not fists.is_finisher(), "with a first punch")
	return true


func test_the_window_after_the_dash() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -9.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	await physics_frames(SETTLE_FRAMES)
	await _dash(player)
	for i in 30:
		await physics_frames(1)
		if not player.is_dashing():
			break
	await seconds(0.1)
	check(fists.can_dash_strike(), "0.1 s after the dash: still the strike")
	await seconds(0.1)
	check(not fists.can_dash_strike(), "0.2 s after it: past player/dash_strike_window")
	var steps: Array[bool] = []
	fists.swing_started.connect(func() -> void: steps.append(fists.is_dash_striking()))
	fists.press()
	await physics_frames(2)
	check_eq(steps, [false] as Array[bool], "a press then is an ordinary punch")
	check(not player.is_lunging(), "without a lunge")
	return true


func test_the_knob_switches_the_strike_off() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -9.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	Tuning.add_modifier(DASH_SOURCE, &"player/dash_strike", Tuning.Op.SET, 0.0)
	await physics_frames(SETTLE_FRAMES)
	await _dash(player)
	fists.press()
	for i in 30:
		await physics_frames(1)
		if not player.is_dashing():
			break
	await physics_frames(2)
	check(not fists.is_dash_striking() and not player.is_lunging(), "player/dash_strike = 0: no strike, no lunge")
	check_eq(fists.combo_step(), 0, "the press after the dash is an ordinary punch")
	Tuning.remove_modifiers(DASH_SOURCE)
	return true


## Rules: it breaks the windup of a creep, as any blow does.
func test_the_strike_breaks_a_creep_windup() -> bool:
	Tuning.remove_modifiers(DASH_SOURCE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(player, null)
	creep.position = Vector3(0.0, 0.0, -6.4)
	add_node(creep)
	await physics_frames(SETTLE_FRAMES)
	var fists := player.get_node(^"WeaponMount/Fists") as Fists
	await _dash(player)
	fists.press()
	var started := false
	for i in 60:
		await physics_frames(1)
		started = started or creep.state == Creep.State.WINDUP
		if creep.is_stunned():
			break
	check(started, "the creep wound up: the case under test")
	check(creep.is_stunned(), "the strike out of the dash staggered it")
	check_near(creep.health.hp, 30.0 - 15.0, "and took 15")
	return true


func test_an_enemy_stops_the_lunge() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -4.4))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	var dummy: Dummy = scene[2]
	await physics_frames(SETTLE_FRAMES)
	var dummy_at := dummy.global_position.z
	await _dash(player)
	fists.press()
	await seconds(0.6)
	# The blow knocks the dummy back afterwards: compare with where it stood.
	check(player.global_position.z > dummy_at + 0.5, "the lunge does not pass through the dummy: %.2f, the dummy stood at %.2f" % [player.global_position.z, dummy_at])
	check(dummy.health.hp < DUMMY_HP, "the blow lands on it")
	return true


# --- the pause of the series (rules 2.4a, task 2 step 3) -------------------------------

func test_after_the_finisher_no_dash_and_no_grab_for_a_while() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -6.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, -1.2)
	add_node(creep)
	await physics_frames(SETTLE_FRAMES)
	check_near(Tuning.default_of(&"fists/finisher_lock"), 0.45, "fists/finisher_lock is 0.45 by the rules")
	var grab := player.get_node(^"WeaponMount/Grab") as Grab
	for step in 2:
		check(await _until(func() -> bool: return fists.try_swing(), 60), "punch %d" % (step + 1))
		check_near(fists.finisher_lock_left(), 0.0, "an ordinary punch starts no pause")
	check(await _until(func() -> bool: return fists.try_swing(), 60), "the finisher")
	check_near(fists.finisher_lock_left(), 0.45, "the finisher starts the pause of the series")
	await physics_frames(2)
	await _dash(player)
	check(not player.is_dashing(), "no dash in the pause")
	check(not grab.try_grab(), "no grab in the pause")
	check(not grab.is_holding(), "nobody in the hands")
	await seconds(0.4)
	check_near(fists.finisher_lock_left(), 0.0, "over 0.45 s after the finisher")
	check(grab.try_grab(), "then the grab works")
	grab.drop(Grab.REASON_BROKEN)
	await seconds(0.5)
	await _dash(player)
	check(player.is_dashing() or player.time_since_dash_end() < 0.2, "and the dash")
	return true


func test_the_strike_out_of_a_dash_starts_no_pause() -> bool:
	var scene := _dash_scene(Vector3(0.0, 0.0, -6.0))
	var player: Player = scene[0]
	var fists: Fists = scene[1]
	await physics_frames(SETTLE_FRAMES)
	await _dash(player)
	check(player.is_dashing(), "control: the dash")
	fists.press()
	check(await _until(func() -> bool: return fists.is_dash_striking(), 30), "the strike out of the dash")
	check_near(fists.finisher_lock_left(), 0.0, "no pause of the series")
	check(await _until(func() -> bool: return not fists.is_dash_striking(), 30), "the strike lands")
	var grab := player.get_node(^"WeaponMount/Grab") as Grab
	check_near(grab.cooldown_left(), 0.0, "control: the grab is ready")
	check(not grab.is_holding(), "control: hands free")
	return true


func _until(condition: Callable, frames_max: int) -> bool:
	for i in frames_max:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()
