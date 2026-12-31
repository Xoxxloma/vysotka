## Test helper for the boss of tier 1, the Triple-Faced (rules §7а): her arena with the hero, the run
## of the game's time, a blow on her, her face now and her last words; test_boss*.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const BOSS_BLOWS := preload("res://tests/stubs/boss_blows.gd")
const SOURCE := &"test_boss"
const HERO := Vector3(0.0, 0.0, 6.0)
const AT := Vector3(0.0, 0.0, 2.0)
var _arena: Arena
var _player: Player
## The hero's hits: tag -> total amount.
var _taken: Dictionary = {}


func _begin(barrels: PackedVector2Array = PackedVector2Array()) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.barrels = barrels
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_DOOR] as Array[StringName]
	layout.hatches = [Rect2(-1.0, -9.0, 2.0, 1.2)] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_taken.clear()
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken[hit.tag] = float(_taken.get(hit.tag, 0.0)) + hit.amount)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = AT
	add_node(boss)
	return boss


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	# What she called, spilt and threw is no node of the test: freed here, not
	# left to the tests that run after.
	for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, FallingChunk.GROUP]:
		for node in _player.get_tree().get_nodes_in_group(group):
			if node is Boss or not (node.has_meta(Boss.TENANT_META) or group != Groups.ENEMIES):
				continue
			node.queue_free()


func _hit(boss: Boss, amount: float) -> void:
	boss.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _player))


func _run(seconds: float, hold_hero: bool = true) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += 1.0 / 60.0
		if hold_hero:
			_player.global_position = HERO
		_player.health.heal(1000.0)
