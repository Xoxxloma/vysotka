## game-developer2's find on build task-34 (seed 990099, room 3: a wave walking in
## cost the director 20-190 ms a frame in a window - the first of each kind in a
## launch: its model's toon, its clips' lift, its look's own clips): one of each
## kind of a fighting room's waves made as the room is built (run/enemy_warm.gd) -
## into the tree, its _ready run, freed at once: nothing of it left (no node, no
## enemy in the group, no error after), each kind once a launch, none headless
## unless forced. The spot under a body: one pair of pictures a colour, shared.
extends TestCase

const WARM := preload("res://run/enemy_warm.gd")
const CREEP := preload("res://enemies/creep.tscn")
const SHOOTER := preload("res://enemies/shooter.tscn")


func cleanup() -> void:
	WARM.forget()
	super()


static func _waves(scenes: Array[PackedScene]) -> Array:
	var def := WaveDef.new()
	for scene in scenes:
		var entry := WaveEntry.new()
		entry.scene = scene
		entry.count = 2
		def.entries.append(entry)
	return [def, null]


func test_one_of_each_kind_freed_at_once() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	var waves := _waves([CREEP, CREEP, SHOOTER] as Array[PackedScene])
	var enemies := tree.get_nodes_in_group(Enemy.GROUP).size()
	check_eq(WARM.warm(waves, holder), 0, "headless: none unless forced (the tests, the bots)")
	check(not WARM.is_warm(CREEP), "control: none made")
	check_eq(WARM.warm(waves, holder, true), 2, "one of each kind of the waves")
	check(WARM.is_warm(CREEP) and WARM.is_warm(SHOOTER), "the creep and the shooter made")
	check_eq(holder.get_child_count(), 0, "nothing of them left under it")
	check_eq(tree.get_nodes_in_group(Enemy.GROUP).size(), enemies, "no enemy of them in the group")
	check_eq(WARM.warm(waves, holder, true), 0, "each kind once a launch")
	await frames(3)
	check_eq(holder.get_child_count(), 0, "a few frames on: still nothing (their deferred calls gone with them)")
	return true


func test_the_spot_pictures_shared() -> bool:
	var red := CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY)
	check(red != null and red == CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY), "one picture a colour, every body's")
	check(red != CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY, true), "its glow its own")
	check(red != CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ELITE), "another colour its own")
	return true
