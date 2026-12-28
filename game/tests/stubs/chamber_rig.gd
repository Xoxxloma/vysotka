## A chamber with its own passives in the hero's drum as the game rigs them (Stage.add_drum): the real hero at the origin
## aiming ahead, the shot through the hero's effects; dummies and enemies round him, what each lost. No walls unless a
## test builds an arena.
extends RefCounted

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
## A body no shot of a test kills.
const TOUGH := 1000.0

var hero: Player
var rig: Stage.DrumRig
## The run whose cards the hero holds.
var run := RunState.new()
## Every blow heard on the bus, in order: [enemy, hit].
var hits: Array[Array] = []
var _case: TestCase


## Built for `case`: `chamber` in the drum with `passives` beside it.
func _init(case: TestCase, chamber: StringName, passives: Array[StringName]) -> void:
	_case = case
	hero = PLAYER_SCENE.instantiate() as Player
	case.add_node(hero)
	hero.set_aim_override(AHEAD)
	var holder := Node.new()
	case.add_node(holder)
	rig = Stage.add_drum(holder, hero, func() -> RunState: return run)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	hold(chamber, passives)
	Events.enemy_hit.connect(_on_enemy_hit)


## Off the bus, the drum empty (a test's cleanup).
func close() -> void:
	Events.enemy_hit.disconnect(_on_enemy_hit)
	hold(ModuleDb.NONE, [])


## The drum holds `chamber` and `passives` now, nothing else; the passives at `level`.
func hold(chamber: StringName, passives: Array[StringName], level: int = 1) -> void:
	var layout: Array[StringName] = []
	if chamber != ModuleDb.NONE:
		layout.append(chamber)
	layout.append_array(passives)
	rig.drum.drum.setup_augments(layout)
	for id in passives:
		while rig.drum.drum.raise_level(id, level):
			pass
	Events.drum_changed.emit()


## `chamber` at its third level and overclocked, till the next hold().
func raise_chamber(chamber: StringName) -> void:
	while rig.drum.drum.raise_level(chamber, 3):
		pass
	_case.check(rig.drum.drum.overclock(chamber), "control: overclocked")
	Events.drum_changed.emit()


## The number of `level` of the three a rule gives («20 / 27 / 34»).
static func at_level(level: int, one: float, two: float, three: float) -> float:
	return [one, two, three][level - 1] as float


func fire(chamber: StringName) -> void:
	rig.effects.cast(chamber)


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	hits.append([enemy, hit])


## A dummy at `at` that no shot kills, not moved by the others.
func dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var out := DUMMY_SCENE.instantiate() as Dummy
	out.respawn = false
	out.position = at
	_case.add_node(out)
	out.health.max_hp = hp
	out.health.reset()
	return out


## A wall of the room, its middle at `at`.
func wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_case.add_node(body)
	body.global_position = at


static func lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## The amounts of the blows tagged `tag` that `enemy` took.
func blows(enemy: Actor, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	for row in hits:
		var hit: HitInfo = row[1]
		if row[0] == enemy and hit.tag == tag:
			out.append(hit.amount)
	return out


## One blow of the hero's fists on whoever is in their arc now, landed.
func punch() -> void:
	(hero.get_node(^"WeaponMount/Fists") as Fists).try_swing()
	await wait(0.12)


func wait(seconds: float) -> void:
	await _case.physics_frames(ceili(seconds * Engine.physics_ticks_per_second))
