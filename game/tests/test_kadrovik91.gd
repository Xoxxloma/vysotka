## Task 91 (the author on the Kadrovik: «его стол и все остальное должно исчезать с ним + у него
## ОЧЕНЬ долгая анимация смерти»; «стол провалился в следующий уровень на крышу»; design.md §8яэ.4,
## the finale):
## - his last blow puts out every attack of his in the hall - nothing of his hurts the hero after it;
## - his finale kadr/final_sec 2.5 s (was 5), then his fall kadr/vanish_sec 0.4 s: from his last blow
##   to his being gone 2.9 s at most (the Trio's 2.94), the room cleared and its door within 3.7 s
##   (+ the waves' clear beat 0.8) - before, 5.8 s;
## - he and his desk are gone with his fall: none of it in his hall, none of it on the roof's stairs.
## Red on the old code: kadrovik.gd _die only took him out of the enemies (the WaveDirector kept him,
## his desk with him); _begin_final let what was in the air fall as it would.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_kadrovik91"
const FRAME := 1.0 / 60.0
## Task 91's numbers.
const FINAL_SEC := 2.5
const VANISH_SEC := 0.4
## From his last blow: gone (the Trio's 2.94 s), the room's door open (his death + the clear beat 0.8).
const GONE_MOST := 2.95
const DOOR_MOST := 3.7
## His steps that put attacks of every kind in the hall.
const ATTACKS: Array[StringName] = [&"stamp_run", &"visa", &"sheets_cross", &"resolution_cross", &"circular_double", &"archive_ring"]

var _arena: Arena
var _player: Node3D
var _director: RunDirector
var _waves: WaveDirector


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	KadrSeal.clear()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## His attacks of the hall alive (not on their way out).
func _his_attacks(kadr: Node) -> Array[Node]:
	var out: Array[Node] = []
	for group: StringName in [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, BossChunk.GROUP]:
		for node in tree.get_nodes_in_group(group):
			if node.get(&"source") == kadr and not node.is_queued_for_deletion():
				out.append(node)
	return out


## Any node of his figure still in the tree: the Kadrovik (his desk, file, paw, glass under him) or a
## corpse of his model (CharacterVisual's, lying and sinking after his death before task 91).
func _any_kadrovik() -> bool:
	for node in tree.root.find_children("*", "CharacterBody3D", true, false):
		if node is Kadrovik and not node.is_queued_for_deletion():
			return true
	for node in tree.get_nodes_in_group(CharacterVisual.CORPSES_GROUP):
		if not node.is_queued_for_deletion():
			return true
	return false


## His last blow: «Приказ», a window, a hit past his health (the hero's).
func _last_blow(kadr: Kadrovik, by: Node3D) -> void:
	kadr.section = 3
	kadr.open_window(Kadrovik.PAD, 5.0)
	kadr.health.apply_hit(HitInfo.make(kadr.health.hp + 100.0, HitInfo.KIND_MELEE, by, Vector3.FORWARD, 3.0))


# --- the rules ---------------------------------------------------------------------------

func test_task_91_numbers() -> bool:
	check_near(Kadrovik.TUNING[&"kadr/final_sec"], FINAL_SEC, "91: his finale 2.5 s (was 5)")
	check_near(Kadrovik.TUNING[&"kadr/vanish_sec"], VANISH_SEC, "91: his fall 0.4 s")
	check(FINAL_SEC + VANISH_SEC <= GONE_MOST, "91: his blow to gone no longer than the Trio's")
	return true


## His last blow with every attack of his in the air: they go at once, the hero standing in them
## takes nothing after it; he is gone after his finale and his fall, nothing of his left.
func test_his_last_blow_puts_out_his_attacks_and_he_goes_with_his_desk() -> bool:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"kadr/intro_sec", 30.0)
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 5.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	var hero := PLAYER_SCENE.instantiate() as Player
	hero.position = Vector3(0.0, 0.0, 5.0)
	add_node(hero)
	hero.control_enabled = false
	_player = hero
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(hero, _arena.nav)
	_arena.add_child(kadr)
	await physics_frames(3)
	for step in ATTACKS:
		kadr.moves.call(&"run", step)
	# A stamp right on him with a long red, a ring with no gap: all of it would land after the blow.
	kadr.moves.call(&"stamp_at", Vector3(0.0, 0.0, 5.0), 0.8)
	await physics_frames(6)
	var before := _his_attacks(kadr).size()
	check(before >= 6, "control: his attacks in the air (%d)" % before)
	var hp := hero.health.hp
	_last_blow(kadr, hero)
	check(kadr.is_final(), "control: his finale")
	await physics_frames(1)
	check_eq(_his_attacks(kadr).size(), 0, "§8яэ.4 (91): his last blow puts out every attack of his")
	var gone_at := -1.0
	var waited := 0.0
	var held := true
	while waited < 4.0:
		await physics_frames(1)
		waited += FRAME
		if gone_at < 0.0 and not is_instance_valid(kadr):
			gone_at = waited
		if waited < FINAL_SEC - 0.1 and not (is_instance_valid(kadr) and kadr.is_final()):
			held = false
	check(held, "§8яэ.4: his finale holds its %.1f s (his lines)" % FINAL_SEC)
	check_near(hero.health.hp, hp, "§8яэ.4 (91): nothing of his hurts the hero after his last blow", 0.01)
	check(gone_at > 0.0, "§8яэ.4 (91): he is gone after his fall")
	check(gone_at >= FINAL_SEC - 0.05 and gone_at <= GONE_MOST + 0.05, "§8яэ.4 (91): his blow to gone %.2f s (finale %.1f + fall %.1f; the Trio 2.94)" % [gone_at, FINAL_SEC, VANISH_SEC])
	check(not _any_kadrovik(), "§8яэ.4 (91): his figure and desk out of the tree")
	return true


## Through the director: his hall, his death in its real length, its door, the roof's stairs - none of him.
func test_his_fall_clears_his_hall_and_nothing_of_his_reaches_the_roof() -> bool:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"run/start_at_boss", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"roof/fall_sec", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_director.begin(9105)
	await physics_frames(3)
	check_eq(_arena.layout.id, OfficeRooms.BOSS_HALL_ID, "control: his hall")
	var kadr: Kadrovik = null
	for enemy in _waves.get_enemies():
		if enemy is Kadrovik:
			kadr = enemy as Kadrovik
	check(kadr != null, "control: the Kadrovik came")
	if kadr == null:
		return true
	_last_blow(kadr, stub)
	var waited := 0.0
	var gone_at := -1.0
	var door_at := -1.0
	while waited < 8.0 and door_at < 0.0:
		await physics_frames(1)
		waited += FRAME
		if gone_at < 0.0 and not is_instance_valid(kadr):
			gone_at = waited
		for door in _arena.get_doors():
			if door.is_open():
				door_at = waited
	check(gone_at > 0.0 and gone_at <= GONE_MOST + 0.05, "§8яэ.4 (91): his blow to gone %.2f s" % gone_at)
	check(door_at > 0.0 and door_at <= DOOR_MOST, "§8яэ.4 (91): his blow to his hall's door %.2f s (was 5.8)" % door_at)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8яэ.4: his fall, the room cleared")
	check(not _any_kadrovik(), "§8яэ.4 (91): nothing of him in his hall after his fall")
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await physics_frames(5)
	check(_director.on_stairs() and _director.on_roof(), "control: the roof's stairs")
	check(not _any_kadrovik(), "§8яэ.4 (91): none of him, his desk, on the roof's stairs")
	return true
