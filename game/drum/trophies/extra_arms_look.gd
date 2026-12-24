## «Лишние руки»'s arm (rules §8яф.24): one of the Conductor's machine arms without his baton, dark cold steel with the
## hero's teal at its joints, out of the hero's back for the moment of its blow - over his shoulder, down on the enemy
## and back. Two bones solved to the enemy's chest; farther than it is long it grows. Its meshes are the Conductor's
## model's (art/trophies/), its two materials static and warmed (engineering §11.1).
extends Node3D

const UPPER := preload("res://art/trophies/arm_upper.res")
const FORE := preload("res://art/trophies/arm_fore.res")
## The meshes' own lengths: the shoulder to the elbow, the elbow to the knuckles.
const UPPER_LONG := 0.36
const FORE_LONG := 0.5
## How many times his own arm's size it is: it reads from the game's camera.
const SIZE := 2.1
## The most of its length it straightens to, where it folds to over the shoulder (of its length).
const STRAIGHT := 0.97
## Its root on the hero's back: to the side, up, behind (m); the lower pair's and the upper pair's.
const ROOT_SIDE := 0.24
const ROOT_BACK := 0.2
const ROOT_HIGH: Array[float] = [1.45, 1.12]
const CHEST := 1.0
## Folded: up over the shoulder, a little back.
const FOLDED := Vector3(0.75, 1.25, 0.35)
const HOLD_SEC := 0.07
const BACK_SEC := 0.16
const STEEL := Color(0.33, 0.37, 0.42)
const SPARKS := 6
const WARM_SEC := 0.3
const WARM_DEPTH := 4.0

static var _steel_look: StandardMaterial3D
static var _joint_look: StandardMaterial3D
static var _warmed: bool = false

## Which of the four: 0 the upper left, 1 the upper right, 2 the lower left, 3 the lower right.
var corner: int = 0
var _hero: Hero
var _target: Actor
var _aim: Vector3 = Vector3.FORWARD
var _to: Vector3
var _coming: float = 0.0
var _left: float = 0.0
var _after: float = -1.0
var _upper: MeshInstance3D
var _fore: MeshInstance3D


func _init() -> void:
	name = "ExtraArm"
	top_level = true
	visible = false
	_upper = _part(UPPER)
	_fore = _part(FORE)
	add_child(_upper)
	add_child(_fore)


## Out of `hero`'s back, down on `target` in `seconds`.
func reach(hero: Hero, target: Actor, seconds: float) -> void:
	_hero = hero
	_coming = maxf(seconds, 0.01)
	_left = _coming
	_after = -1.0
	turn_to(target)
	_pose(0.0)
	visible = true
	reset_physics_interpolation()


func turn_to(target: Actor) -> void:
	_target = target
	_to = target.global_position + Vector3(0.0, CHEST, 0.0)


## The blow lands: sparks, a moment there, back.
func land() -> void:
	_after = 0.0
	ChamberFx.sparks_burst(self, _to, SPARKS, 2.6, 0.22)


## Gone at once.
func fold() -> void:
	visible = false
	_target = null


func advance(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(_hero) or not _hero.is_inside_tree():
		fold()
		return
	var held: Variant = _target
	if is_instance_valid(held) and _target.is_inside_tree():
		_to = _target.global_position + Vector3(0.0, CHEST, 0.0)
	if _after < 0.0:
		_left -= delta
		var share := clampf(1.0 - _left / _coming, 0.0, 1.0)
		_pose(share * share)
		# Its blow never came (its enemy gone, nobody near): back.
		if _left < -HOLD_SEC:
			_after = HOLD_SEC
		return
	_after += delta
	var back := clampf((_after - HOLD_SEC) / BACK_SEC, 0.0, 1.0)
	_pose(1.0 - back)
	if back >= 1.0:
		fold()


## The arm at `out` of its way (0 folded over the shoulder, 1 on the enemy).
func _pose(out: float) -> void:
	var way := Flat.of(_to) - Flat.of(_hero.global_position)
	if way.length() > 0.05:
		_aim = way.normalized()
	var side := _aim.cross(Vector3.UP) * (-1.0 if corner % 2 == 0 else 1.0)
	var root := _hero.global_position + Vector3(0.0, ROOT_HIGH[corner >> 1], 0.0) - _aim * ROOT_BACK + side * ROOT_SIDE
	var folded := root + (side * FOLDED.x + Vector3.UP * FOLDED.y - _aim * FOLDED.z) * UPPER_LONG * SIZE
	# Down on him over an arc, not through the hero's head.
	var hand := folded.lerp(_to, out) + Vector3.UP * sin(PI * out) * 0.45
	var grown := lerpf(0.35, 1.0, clampf(out * 4.0, 0.0, 1.0)) * SIZE
	var long := maxf((hand - root).length(), 0.05)
	var size := maxf(grown, long / ((UPPER_LONG + FORE_LONG) * STRAIGHT))
	var a := UPPER_LONG * size
	var b := FORE_LONG * size
	var reach_now := maxf(long, absf(a - b) + 0.01)
	var to_hand := (hand - root) / long
	var bend := acos(clampf((a * a + reach_now * reach_now - b * b) / (2.0 * a * reach_now), -1.0, 1.0))
	var pole := (Vector3.UP + side * 0.6).slide(to_hand)
	pole = pole.normalized() if pole.length() > 0.01 else side
	var elbow := root + (to_hand * cos(bend) + pole * sin(bend)) * a
	_lay(_upper, root, elbow, size)
	_lay(_fore, elbow, root + to_hand * reach_now, size)


## A bone's mesh from `from` along to `to` (its length along its own up), `size` times its own.
static func _lay(part: MeshInstance3D, from: Vector3, to: Vector3, size: float) -> void:
	var up := (to - from).normalized()
	var right := up.cross(Vector3.BACK)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	part.global_transform = Transform3D(Basis(right, up, right.cross(up)).scaled(Vector3.ONE * size), from)


static func _part(mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.set_surface_override_material(0, steel_look())
	part.set_surface_override_material(1, joint_look())
	return part


static func steel_look() -> StandardMaterial3D:
	if _steel_look == null:
		_steel_look = StandardMaterial3D.new()
		_steel_look.albedo_color = STEEL
		_steel_look.metallic = 0.55
		_steel_look.roughness = 0.45
		_steel_look.rim_enabled = true
		_steel_look.rim = 0.6
	return _steel_look


static func joint_look() -> StandardMaterial3D:
	if _joint_look == null:
		_joint_look = StandardMaterial3D.new()
		_joint_look.albedo_color = Palette.HERO_DIM
		_joint_look.emission_enabled = true
		_joint_look.emission = Palette.HERO
		_joint_look.emission_energy_multiplier = 1.4
	return _joint_look


## An arm drawn once a game under the floor at `at`.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = "ExtraArmWarmup"
	parent.add_child(holder)
	holder.global_position = at + Vector3.DOWN * WARM_DEPTH
	holder.add_child(_part(UPPER))
	holder.add_child(_part(FORE))
	holder.create_tween().tween_callback(holder.queue_free).set_delay(WARM_SEC)
