## tier4.md §1.0 the stage's hazards of tier 4: the footlights (a low wall, two live sections), the fly batten
## (warned, 30 to enemies on it, lies a wall, goes up) and the traps and lifts (open on a cycle, a flung enemy
## falls, the hero walled off; held while someone stands on it); the nav changes on the fly.
extends TestCase

const SOURCE := &"test_palace_stage_hazards"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FOOTLIGHTS := preload("res://rooms/palace/footlights.gd")
const BATTEN := preload("res://rooms/palace/fly_batten.gd")
const TRAP := preload("res://rooms/palace/stage_trap.gd")

var _arena: Arena
var _player: Player
var _took: Array[StringName] = []
var _fell: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.env_took.is_connected(_on_took):
		Events.env_took.disconnect(_on_took)
	if Events.enemy_fell.is_connected(_on_fell):
		Events.enemy_fell.disconnect(_on_fell)
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"dash"]:
		Input.action_release(action)
	super()


func _on_took(_enemy: Node3D, what: StringName) -> void:
	_took.append(what)


func _on_fell(_enemy: Node3D, _at: Vector3) -> void:
	_fell += 1


func _stage() -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"t4_presidium"
	layout.dress = TierDef.PALACE_DRESS
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(0.0, 6.5)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.5)
	add_node(_player)
	Events.env_took.connect(_on_took)
	Events.enemy_fell.connect(_on_fell)
	_took = []
	_fell = 0
	return _arena


func _enemy(at: Vector3, hunts: bool = false) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(_player if hunts else null, _arena.nav if hunts else null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


# --- the footlights ----------------------------------------------------------------

func test_the_footlights_are_a_low_wall_with_two_live_sections() -> bool:
	_stage()
	var lights := FOOTLIGHTS.new().setup(Vector2(-6.0, -4.0), Vector2(6.0, -4.0), Vector2(0.0, 1.0)) as FOOTLIGHTS
	_arena.add_child(lights)
	await physics_frames(2)
	check_eq(int(lights.sections()), 6, "tier4.md: 12 m in sections of 2 m")
	check_eq(lights.live_sections().size(), 2, "only two of them live")
	check(not _arena.layout.is_free(Vector2(0.0, -4.0), 0.3), "a wall in the layout")
	var way := _arena.nav.find_path(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -7.0))
	check(way.size() > 1, "the nav goes round it, not across")
	return true


func test_flung_into_a_live_section_out_into_a_dead_one_only_stunned() -> bool:
	_stage()
	# A wall's blow (§2.15) would kill a creep of 30: the slam itself is the point.
	_knob(&"creep/hp", 500.0)
	var lights := FOOTLIGHTS.new().setup(Vector2(-6.0, -4.0), Vector2(6.0, -4.0), Vector2(0.0, 1.0)) as FOOTLIGHTS
	_arena.add_child(lights)
	await physics_frames(2)
	var live: PackedInt32Array = lights.live_sections()
	var dead := -1
	for index in int(lights.sections()):
		if not live.has(index):
			dead = index
			break
	var live_x := -6.0 + 2.0 * live[0] + 1.0
	var dead_x := -6.0 + 2.0 * dead + 1.0
	var at_live := _enemy(Vector3(live_x, 0.0, -1.0))
	var at_dead := _enemy(Vector3(dead_x, 0.0, -1.0))
	await physics_frames(2)
	at_live.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 14.0))
	at_dead.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 14.0))
	await seconds(0.6)
	check_eq(_took, [RoomLayout.HAZARD_PANEL] as Array[StringName], "tier4.md: the live section takes one, the dead one none")
	check(not is_instance_valid(at_live) or at_live.health.is_dead(), "out at the live section")
	check(is_instance_valid(at_dead) and not at_dead.health.is_dead(), "at a dead one alive")
	check(is_instance_valid(at_dead) and at_dead.health.hp < at_dead.health.max_hp, "a wall's blow (§2.15) there")
	check(Flat.of(at_dead.global_position).z > -4.0, "the wall held it (it did not go over)")
	var shock := lights.panel(live[0]) as EnvTarget
	check(shock != null and not shock.is_ready(), "the live section dark for env/recharge")
	return true


# --- the fly batten ------------------------------------------------------------------

func test_the_batten_warns_falls_lies_a_wall_and_goes_up() -> bool:
	_stage()
	var batten := BATTEN.new().setup(Vector2(0.0, -2.0), Vector2.RIGHT, 0.0) as BATTEN
	_arena.add_child(batten)
	var on_strip := _enemy(Vector3(3.0, 0.0, -2.3))
	var off_strip := _enemy(Vector3(3.0, 0.0, 0.5))
	_player.teleport(Vector3(-3.0, 0.0, -2.0))
	await physics_frames(3)
	on_strip.set_physics_process(false)
	off_strip.set_physics_process(false)
	var hero_hp := _player.health.hp
	var hp := on_strip.health.hp
	batten.set(&"clock", BATTEN.period() - BATTEN.warn_sec() - 0.1)
	await physics_frames(2)
	check(not batten.is_warning(), "no strip yet")
	await seconds(0.15)
	check(batten.is_warning(), "tier4.md: the red strip 0.8 s before")
	check_eq(batten.falls, 0, "not before its warning")
	await seconds(BATTEN.warn_sec())
	check_eq(batten.falls, 1, "it falls on its timer")
	check(not is_instance_valid(on_strip) or on_strip.health.is_dead() or on_strip.health.hp <= hp - 30.0 + 0.01, "30 to the enemy on the strip")
	check_near(off_strip.health.hp, off_strip.health.max_hp, "off the strip nobody")
	check_near(_player.health.hp, hero_hp, "the hero on the strip not hurt (task 44)", 0.01)
	check(absf(_player.global_position.z + 2.0) >= BATTEN.WALL * 0.5 + Player.BODY_RADIUS - 0.05, "the hero set out of its wall")
	check(batten.is_down(), "it lies")
	check(not _arena.layout.is_free(Vector2(0.0, -2.0), 0.3), "a wall while it lies")
	await seconds(BATTEN.down_sec() + 0.1)
	check(not batten.is_down(), "t4/batten_down 1.5 s, then up")
	check(_arena.layout.is_free(Vector2(0.0, -2.0), 0.3), "the floor free again")
	return true


func test_an_enemy_knocked_onto_the_strip_in_its_warning_lies_till_the_fall() -> bool:
	_stage()
	var batten := BATTEN.new().setup(Vector2(0.0, -2.0), Vector2.RIGHT, 0.0) as BATTEN
	_arena.add_child(batten)
	var creep := _enemy(Vector3(0.0, 0.0, 1.2))
	await physics_frames(2)
	batten.set(&"clock", BATTEN.period() - BATTEN.warn_sec() + 0.05)
	creep.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 14.0, Strike.TAG))
	var held := false
	for frame in 30:
		await physics_frames(1)
		if batten.covers(creep.global_position) and creep.is_stunned():
			held = true
			break
	check(held, "tier4.md: it lies on the strip")
	var max_hp := creep.health.max_hp
	while batten.falls == 0:
		await physics_frames(1)
	check(not is_instance_valid(creep) or creep.health.is_dead() or creep.health.hp < max_hp, "the fall finds it")
	return true


# --- the traps ---------------------------------------------------------------------------

func test_the_trap_s_cycle_and_its_pit() -> bool:
	_stage()
	var trap := TRAP.new().setup(Rect2(-1.0, -3.0, 2.0, 2.0)) as TRAP
	_arena.add_child(trap)
	await physics_frames(2)
	trap.set(&"clock", TRAP.shut_sec() - 0.1)
	await physics_frames(2)
	check(not trap.is_warning(), "shut")
	check(_arena.layout.is_free(Vector2(0.0, -2.0), 0.3), "shut, it is floor")
	await seconds(0.15)
	check(trap.is_warning(), "tier4.md: its red edge after 6 s shut")
	await seconds(TRAP.warn_sec() * 0.5)
	check(not trap.is_open(), "not before 0.6 s of its edge")
	await seconds(TRAP.warn_sec() * 0.5 + 0.05)
	check(trap.is_open(), "open")
	check(not _arena.layout.is_free(Vector2(0.0, -2.0), 0.3), "open, nobody's way")
	check(EnvTargets.hatch_at(_arena, Vector3(0.0, 0.0, -2.0)), "a pit as the hatch")
	var creep := _enemy(Vector3(0.0, 0.0, 1.5))
	await physics_frames(2)
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 14.0))
	await seconds(0.5)
	check_eq(_fell, 1, "tier4.md: a flung enemy falls")
	await seconds(TRAP.open_sec())
	check(not trap.is_open(), "open 3 s, then shut")
	check(_arena.layout.is_free(Vector2(0.0, -2.0), 0.3), "floor again")
	return true


## tier4.md «Облик»: shut it is the room's own floor within a thin line of brass flush with it, open a clean
## opening as wide as itself.
func test_shut_it_is_the_room_s_floor_open_a_clean_opening() -> bool:
	_stage()
	for lift: bool in [false, true]:
		var at := Rect2(3.0, -3.0, 3.0, 2.0) if lift else Rect2(-1.0, -3.0, 2.0, 2.0)
		var trap := TRAP.new().setup(at, lift) as TRAP
		_arena.add_child(trap)
		await physics_frames(3)
		var well := trap.get_node(^"Pit/Well") as MeshInstance3D
		check(not well.is_visible_in_tree(), "shut: no opening")
		for mesh: MeshInstance3D in trap.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.global_transform * mesh.get_aabb()
			if mesh.is_visible_in_tree():
				check(box.end.y < 0.02, "flush with the floor: %s %.3f" % [mesh.name, box.end.y])
				check(minf(box.size.x, box.size.z) <= 0.1, "nothing over the floor but thin lines: %s" % mesh.name)
		trap.set(&"clock", TRAP.warn_sec() - 0.01)
		trap.set(&"state", TRAP.State.WARNING)
		await seconds(0.5)
		check(trap.is_open() and well.is_visible_in_tree(), "control: open")
		check((well.mesh as PlaneMesh).size.is_equal_approx(at.size), "open over the whole of it: %s" % (well.mesh as PlaneMesh).size)
	return true


func test_open_it_is_a_wall_to_the_hero() -> bool:
	_stage()
	var trap := TRAP.new().setup(Rect2(-1.0, -3.0, 2.0, 2.0)) as TRAP
	_arena.add_child(trap)
	await physics_frames(2)
	trap.set(&"clock", TRAP.shut_sec() + 1.0)
	trap.set(&"state", TRAP.State.WARNING)
	await physics_frames(3)
	check(trap.is_open(), "control: open")
	_player.teleport(Vector3(0.0, 0.0, 0.5))
	await physics_frames(3)
	var health := _player.health.hp
	Input.action_press(&"move_up")
	await seconds(0.5)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.5)
	Input.action_release(&"move_up")
	check(not trap.covers(_player.global_position), "tier4.md: no walk, no dash takes the hero in")
	check_near(_player.health.hp, health, "and no fall", 0.01)
	return true


func test_nobody_standing_on_it_or_it_holds_its_warning() -> bool:
	_stage()
	var trap := TRAP.new().setup(Rect2(-1.0, -3.0, 2.0, 2.0)) as TRAP
	_arena.add_child(trap)
	var creep := _enemy(Vector3(0.2, 0.0, -2.0))
	await physics_frames(2)
	creep.set_physics_process(false)
	trap.set(&"clock", TRAP.shut_sec() - 0.05)
	await seconds(TRAP.warn_sec() + 0.5)
	check(trap.is_warning(), "tier4.md: an enemy on it - it does not open")
	check_eq(_fell, 0, "nobody fell")
	creep.global_position = Vector3(4.0, 0.0, -2.0)
	await physics_frames(3)
	check(trap.is_open(), "off it, it opens")
	trap.set(&"clock", TRAP.open_sec())
	await physics_frames(3)
	check(not trap.is_open(), "control: shut again")
	_player.teleport(Vector3(0.0, 0.0, -2.0))
	trap.set(&"clock", TRAP.shut_sec())
	await seconds(TRAP.warn_sec() + 0.3)
	check(trap.is_warning() and not trap.is_open(), "the hero on it - it does not open")
	return true


## One drawn across it does not stand on it, though the pull strikes nobody (Enemy.pull): it opens and takes him.
func test_one_drawn_over_it_does_not_hold_it() -> bool:
	_stage()
	var trap := TRAP.new().setup(Rect2(-1.0, -3.0, 2.0, 2.0)) as TRAP
	_arena.add_child(trap)
	var creep := _enemy(Vector3(-0.8, 0.0, -2.0))
	await seconds(TRAP.shut_sec() + TRAP.warn_sec() + 0.2)
	check(trap.is_warning(), "control: he stands on it - it does not open")
	for tick in 6:
		if is_instance_valid(creep):
			creep.pull(Vector3.RIGHT * 7.5, true)
		await physics_frames(1)
	check(trap.is_open(), "drawn over it: it opens")
	check_eq(_fell, 1, "and takes him")
	return true


## tier4.md «ждёт не дольше t4/trap_hold 2 с»: one standing on
## it holds its red edge 2 s at most, then the cycle is skipped - shut, no edge,
## a new t4/trap_shut before the next warning.
func test_one_standing_on_it_holds_it_2_s_then_the_cycle_is_skipped() -> bool:
	_stage()
	var trap := TRAP.new().setup(Rect2(-1.0, -3.0, 2.0, 2.0)) as TRAP
	_arena.add_child(trap)
	var creep := _enemy(Vector3(0.2, 0.0, -2.0))
	await physics_frames(2)
	creep.set_physics_process(false)
	check_near(TRAP.hold_sec(), 2.0, "t4/trap_hold 2 s")
	trap.set(&"clock", TRAP.shut_sec() - 0.02)
	await physics_frames(3)
	check(trap.is_warning(), "control: its edge")
	await seconds(TRAP.warn_sec() + TRAP.hold_sec() - 0.3)
	check(trap.is_warning(), "held up to 2 s past its warning")
	await seconds(0.5)
	check(not trap.is_warning() and not trap.is_open(), "then skipped: shut, its edge out")
	creep.global_position = Vector3(4.0, 0.0, -2.0)
	await seconds(TRAP.shut_sec() - 0.5)
	check(not trap.is_warning() and not trap.is_open(), "shut a whole new t4/trap_shut")
	await seconds(0.6 + TRAP.warn_sec() + 0.1)
	check(trap.is_open(), "the next cycle opens, nobody on it")
	return true


## The nav on the fly (tier4.md: «риск тот же, что у бьющегося стекла яруса 3»):
## a creep hunting the hero across a row of traps and a batten that keep opening
## and falling reaches him, never stands in an open trap, never stuck long.
func test_the_enemies_are_not_stuck_by_the_floor_changing() -> bool:
	_stage()
	_knob(&"t4/trap_shut", 0.8)
	_knob(&"t4/trap_warn", 0.3)
	_knob(&"t4/trap_open", 1.2)
	_knob(&"t4/batten_period", 2.0)
	_knob(&"t4/batten_warn", 0.4)
	_knob(&"t4/batten_down", 1.0)
	# The walkers' way, not their deaths, is measured here.
	_knob(&"t4/batten_damage", 0.0)
	var traps: Array[TRAP] = []
	# A row of traps wall to wall: the way over them is shut by turns, never round.
	for index in 12:
		var trap := TRAP.new().setup(Rect2(-12.0 + 2.0 * index, -1.0, 2.0, 2.0), false, 0.37 * index) as TRAP
		_arena.add_child(trap)
		traps.append(trap)
	var batten := BATTEN.new().setup(Vector2(0.0, 3.0), Vector2.RIGHT, 0.5) as BATTEN
	_arena.add_child(batten)
	_player.teleport(Vector3(0.0, 0.0, 6.0))
	await physics_frames(2)
	_player.set_physics_process(false)
	var creeps: Array[Enemy] = []
	for x: float in [-3.0, 0.0, 3.0]:
		creeps.append(_enemy(Vector3(x, 0.0, -6.0), true))
	await physics_frames(2)
	var still: Array[float] = [0.0, 0.0, 0.0]
	var was: Array[Vector3] = []
	for creep in creeps:
		was.append(creep.global_position)
	var longest := 0.0
	var in_pit := false
	var reached := 0
	var step := 0.25
	var time := 0.0
	while time < 15.0 and reached < creeps.size():
		await seconds(step)
		time += step
		reached = 0
		for index in creeps.size():
			var creep := creeps[index]
			if not is_instance_valid(creep) or creep.health.is_dead():
				continue
			if Flat.of(creep.global_position - _player.global_position).length() < 2.0:
				reached += 1
				still[index] = 0.0
				continue
			for trap in traps:
				if trap.is_open() and trap.covers(creep.global_position):
					in_pit = true
			if creep.global_position.distance_to(was[index]) < 0.05 and not creep.is_stunned():
				still[index] += step
				longest = maxf(longest, still[index])
			else:
				still[index] = 0.0
			was[index] = creep.global_position
	check(not in_pit, "no walker stands in an open trap")
	check(longest <= 2.5, "none stands still at a changing floor longer than 2.5 s (the longest %.2f s)" % longest)
	check_eq(reached, creeps.size(), "all reach the hero across it in 15 s (%.1f s)" % time)
	check_eq(_fell, 0, "a walker never falls")
	return true
