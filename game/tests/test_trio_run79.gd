## Task 79.3 (docs/tasks/79_playtest_task78.md; the author on task-78: «уборщица одновременно
## кидает камни с потолка и бежит и эти два перка не стыкуются»; then «у трехликой только
## оставь связку разбега с чем то а не просто разбег, чтобы была динамика / либо на траектории
## ее бега чтобы камни не падали»; rules §7а.14): her run keeps its collapse - the stones fall
## as she runs, never on her way. A shadow lying on her way as her run's windup begins goes
## out with no fall; one off it stays.
## Red on the old code: «Разгон + обвал за спиной» dropped its aimed chunks on her line under
## and behind the hero - she ran into one (a crash) and her body met a chunk (test 1).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const DOUBLES := preload("res://enemies/boss_doubles.gd")
const SOURCE := &"test_trio_run79"
const FRAME := 1.0 / 60.0
const AT := Vector3(0.0, 0.0, -4.0)
## The hero stands here, ahead of her (+Z), her run's way through him.
const HERO := Vector3(0.0, 0.0, 1.0)

var _arena: Arena
var _player: Player


func _begin() -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_player.control_enabled = false
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = AT
	add_node(boss)
	return boss


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for node in _player.get_tree().get_nodes_in_group(BossChunk.GROUP):
			node.queue_free()
	super()


## One frame, the hero kept where he stands and healed.
func _frame() -> void:
	await physics_frames(1)
	_player.global_position = HERO
	_player.health.heal(1000.0)


## `combo` begun now, its first blow's windup next (her own moves held till then).
func _force(boss: Boss, combo: Dictionary) -> void:
	boss.own_moves = false
	var waited := 0.0
	while waited < 8.0 and boss.state != Boss.State.RECOVERY and boss.state != Boss.State.IDLE:
		await _frame()
		waited += FRAME
	boss.combos.cut(boss)
	boss.combos.combo = combo
	boss.combos.step = 0
	boss.combos.last_name = combo["name"]
	boss.combos.doubles.begin(combo)
	boss.set(&"_state_left", 0.0)
	boss.own_moves = true


static func _double(name: StringName) -> Dictionary:
	for one: Dictionary in DOUBLES.DOUBLES[Boss.CLEANER]:
		if one["name"] == name:
			return one
	return {}


## Her body and a chunk's lying square (BossChunk: radius x FOOTPRINT) meet.
static func _touches(boss: Boss, chunk: BossChunk) -> bool:
	var half := chunk.radius * BossChunk.FOOTPRINT * 0.5
	var d := Enemy.flat(boss.global_position) - Enemy.flat(chunk.at)
	var nearest := Vector2(clampf(d.x, -half, half), clampf(d.z, -half, half))
	return Vector2(d.x, d.z).distance_to(nearest) < boss.body_radius


func test_the_stones_fall_as_she_runs_never_on_her_way() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CLEANER)
	var crashes := [0]
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	await _force(boss, _double(&"charge_collapse"))
	var seen: Dictionary[int, bool] = {}
	var during := 0
	var met := 0
	var ran := false
	var t := 0.0
	while t < 4.0:
		await _frame()
		t += FRAME
		var running := boss.state == Boss.State.CHARGE or (boss.state == Boss.State.WINDUP and boss.attack == Boss.CHARGE)
		ran = ran or boss.state == Boss.State.CHARGE
		for node in boss.get_tree().get_nodes_in_group(BossChunk.GROUP):
			var chunk := node as BossChunk
			if chunk == null or chunk.is_queued_for_deletion():
				continue
			if not seen.has(chunk.get_instance_id()):
				seen[chunk.get_instance_id()] = true
				during += 1 if running else 0
			if boss.state == Boss.State.CHARGE and _touches(boss, chunk):
				met += 1
		if ran and boss.state != Boss.State.CHARGE and boss.state != Boss.State.WINDUP:
			break
	check(ran, "control: her run")
	check(during >= 2, "79.3 the stones still fall in her run's windup and her run: %d" % during)
	check_eq(met, 0, "79.3 no chunk on her way: her body met none in her run")
	check_eq(crashes[0], 0, "79.3 in an open room she crashes into none of her own stones")
	return true


func test_a_shadow_on_her_way_goes_out_one_off_it_stays() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CLEANER)
	await _force(boss, {"name": &"test_run", "blows": [Boss.CHARGE]})
	var ahead := BossChunk.new().setup(boss, (AT + HERO) * 0.5, 5.0, 15.0, 0.8, 2.0)
	var aside := BossChunk.new().setup(boss, Vector3(8.0, 0.0, -1.5), 5.0, 15.0, 0.8, 2.0)
	_arena.add_child(ahead)
	_arena.add_child(aside)
	check(ahead.in_shadow() and aside.in_shadow(), "control: two shadows down")
	var waited := 0.0
	while waited < 2.0 and not (boss.state == Boss.State.WINDUP and boss.attack == Boss.CHARGE):
		await _frame()
		waited += FRAME
	check(boss.state == Boss.State.WINDUP and boss.attack == Boss.CHARGE, "control: her run's windup")
	await _frame()
	check(not is_instance_valid(ahead) or ahead.is_queued_for_deletion(), "79.3 the shadow on her way goes out as her windup begins")
	check(is_instance_valid(aside) and aside.in_shadow(), "79.3 the shadow off her way stays")
	return true
