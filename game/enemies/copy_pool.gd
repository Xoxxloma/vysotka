## A copy's «Керогаз» (§8яе.3): a burning patch where the hero stood (its red strip the telegraph's); every
## `module/arson/sec` it deals the hero's tick x the copy's strength to the hero in it. Its fire is the
## chamber's monochrome (ChamberFx.flames, §8яд.5в).
class_name CopyPool
extends Node3D

const TAG := &"arson"

var source: Node
var outline: PackedVector3Array = PackedVector3Array()
var seconds: float = 3.0
var tick: float = 0.25
var damage: float = 3.0
var ticks: int = 0
var _age: float = 0.0
var _next: float = 0.0
var _centre: Vector3 = Vector3.ZERO
## The hero (engineering §11.2: no search of the tree in a tick).
var _heroes: GroupList


## Call before add_child().
func setup(p_source: Node, at: Vector3, p_outline: PackedVector3Array, p_seconds: float, p_tick: float, p_damage: float) -> CopyPool:
	source = p_source
	_centre = at
	outline = p_outline
	seconds = p_seconds
	tick = maxf(p_tick, 0.05)
	damage = p_damage
	return self


func _ready() -> void:
	name = "CopyPool"
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_next = tick
	var reach := 0.0
	for point in outline:
		reach = maxf(reach, Flat.distance(point, _centre))
	ChamberFx.flames(self, _centre, maxf(reach * 0.7, 0.5), seconds)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_age += delta
	while _next <= _age and _next <= seconds:
		_burn()
		_next += tick
	if _age >= seconds:
		queue_free()


func _burn() -> void:
	var hero := _heroes.first() as Node3D
	if hero == null or not _covers(hero.global_position):
		return
	# The hero is a body (Actor): his Hurtbox child is its `hurtbox`.
	var box := (hero as Actor).hurtbox if hero is Actor else null
	if box == null:
		return
	ticks += 1
	box.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else null, Vector3.ZERO, 0.0, TAG).afar())


func _covers(point: Vector3) -> bool:
	var polygon := PackedVector2Array()
	for at in outline:
		polygon.append(Vector2(at.x, at.z))
	return polygon.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon)
