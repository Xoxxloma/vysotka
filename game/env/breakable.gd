## One thing of the room that breaks (task 5 §3, rules §2а): an obstacle of the
## room whose class is small or cover (RoomLayout.obstacle_breaks; `index` >= 0),
## or a small thing of a kit (KitItem in the group &"breakable"; `index` -1).
## A small thing breaks at any blow; a cover takes `break/cover_hits` heavy blows
## (the third of a series, the strike out of a dash), or one enemy thrown into
## it, or the brute's charge. Broken: its model swapped for the broken one (or
## sunk and tilted while there is none), debris thrown about, dust, a decal of
## splinters left on the floor; an obstacle no longer blocks a way or a shot
## (Arena.break_obstacle) till the room ends. Breakables makes them.
## Task 73.3: a cover of the institution's furniture (tier 3, soften) is soft:
## any blow of the hero's counts (a heavy one `break/office_heavy`), so does a
## blow an enemy lands on him by it; it takes `break/office_hits` (a big one
## `break/office_hits_big`), and a module breaks it whole (Breakables.module_blast).
class_name Breakable
extends Node3D

const GROUP := &"breakables"
const SMALL := &"small"
const COVER := &"cover"
## What broke it (Events.thing_broken).
const CAUSE_HIT := &"hit"
const CAUSE_THROW := &"throw"
const CAUSE_DASH := &"dash"
const CAUSE_CHARGE := &"charge"
const CAUSE_KNOCK := &"knock"
const CAUSE_MODULE := &"module"
## A broken model sits next to the whole one: assets/props/<name>_broken; it
## says whose it is by its meta BROKEN_OF (the whole one's instance id).
const BROKEN_SUFFIX := "_broken"
const BROKEN_OF := &"broken_of"
## The stand-in for a broken model: the thing sunk to this share of its height,
## tilted and turned this much (degrees, the least and the most): from the
## game's camera, high above, a sunk thing alone looks whole.
const SUNK := 0.3
const TILT_DEG := Vector2(20.0, 35.0)
const TURN_DEG := Vector2(15.0, 30.0)
## The decal of splinters: this much wider than the thing, this wide at most.
const DECAL_MARGIN := 0.6
const DECAL_MAX := 3.2
const DECAL_TEXTURE := "res://art/textures/floor/debris_decal.png"
## A cover broken shakes the camera this much; a small thing does not (rules §2а.9).
const COVER_SHAKE := 0.25

var break_class: StringName = SMALL
## The obstacle of the room it is (-1: a thing of a kit).
var index: int = -1
## Where it stands, flat (x = world X, y = world Z).
var footprint: Rect2 = Rect2()
## The look that is swapped when it breaks.
var look: Node3D
var arena: Node

## Task 73.3: the institution's furniture - any blow counts (soften).
var soft: bool = false

var _hits_left: int = 1
var _broken: bool = false
var _decal: Decal
var _rng := RandomNumberGenerator.new()


func setup(p_class: StringName, p_index: int, p_footprint: Rect2, p_look: Node3D, p_arena: Node) -> Breakable:
	break_class = p_class
	index = p_index
	footprint = p_footprint
	look = p_look
	arena = p_arena
	_hits_left = cover_hits() if break_class == COVER else 1
	_rng.seed = hash([break_class, index, footprint])
	name = "Breakable%d" % index if index >= 0 else "BreakableItem"
	return self


## Task 73.3: soft from now on - `hits` blows of any kind (a heavy one counts more).
func soften(hits: int) -> Breakable:
	soft = true
	_hits_left = maxi(hits, 1)
	return self


func _ready() -> void:
	add_to_group(GROUP)
	var centre := footprint.get_center()
	global_position = Vector3(centre.x, 0.0, centre.y)


static func cover_hits() -> int:
	return maxi(roundi(Tuning.f(&"break/cover_hits", Breakables.TUNING[&"break/cover_hits"])), 1)


func is_broken() -> bool:
	return _broken


## Blows still needed: 0 when broken.
func hits_left() -> int:
	return 0 if _broken else _hits_left


## The decal of splinters it left; null while whole.
func decal() -> Decal:
	return _decal


## The point of it nearest to `point`, flat.
func nearest(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, footprint.position.x, footprint.end.x), 0.0,
		clampf(point.z, footprint.position.y, footprint.end.y)
	)


## True when its footprint comes within `radius` of `point` (flat).
func near(point: Vector3, radius: float) -> bool:
	var at := nearest(point)
	return Vector2(at.x - point.x, at.z - point.z).length() <= radius


## A blow of the hero's. A small thing breaks at any; a cover only counts a
## heavy one (rules §2а). True when it broke.
func strike(heavy: bool, cause: StringName = CAUSE_HIT) -> bool:
	if _broken:
		return false
	if break_class == COVER and not heavy and not soft:
		return false
	_hits_left -= Breakables.office_heavy() if soft and heavy else 1
	if _hits_left > 0:
		_shudder()
		if soft:
			var manager := get_parent() as Breakables
			if manager != null:
				manager.throw_chips(nearest(global_position), footprint.size)
		return false
	break_now(cause)
	return true


## Breaks it now, whatever is left of it.
func break_now(cause: StringName) -> void:
	if _broken:
		return
	_broken = true
	_hits_left = 0
	if index >= 0 and is_instance_valid(arena) and arena.has_method(&"break_obstacle"):
		arena.call(&"break_obstacle", index)
	_swap_look()
	var manager := get_parent() as Breakables
	var centre := footprint.get_center()
	var at := Vector3(centre.x, 0.0, centre.y)
	if manager != null:
		manager.throw_debris(at, footprint.size, _rng.randi_range(5, 6) if break_class == COVER else _rng.randi_range(3, 4))
		manager.settle_inside(self)
	DustCloud.puff(at, get_parent())
	_lay_decal()
	if break_class == COVER:
		Events.camera_shake_requested.emit(COVER_SHAKE)
	Events.thing_broken.emit(self, break_class, cause)


## Broken with what it stood under (a cup on a table that broke): no debris of its own.
func settle() -> void:
	if _broken:
		return
	_broken = true
	_hits_left = 0


## A blow that did not break it yet: the look gives a little.
func _shudder() -> void:
	if not is_instance_valid(look):
		return
	var tween := look.create_tween()
	var rest := look.position
	tween.tween_property(look, ^"position", rest + Vector3(_rng.randf_range(-0.04, 0.04), 0.0, _rng.randf_range(-0.04, 0.04)), 0.04)
	tween.tween_property(look, ^"position", rest, 0.08)


## The whole model swapped for the broken one; while there is none, sunk and tilted.
func _swap_look() -> void:
	if not is_instance_valid(look):
		return
	for part in parts_of(look):
		var model := model_of(part)
		var prop := prop_of(model) if model != null else ""
		var broken := ObstacleLook.scene_of(prop + BROKEN_SUFFIX) if prop != "" else null
		if broken != null:
			var piece := broken.instantiate() as Node3D
			piece.name = "%sBroken" % model.name
			piece.set_meta(BROKEN_OF, model.get_instance_id())
			piece.transform = broken_transform(model.transform, ObstacleLook.bounds_of(prop), ObstacleLook.bounds_of(prop + BROKEN_SUFFIX))
			model.get_parent().add_child(piece)
			model.visible = false
			continue
		part.scale.y *= SUNK
		part.rotate_y(deg_to_rad(_rng.randf_range(TURN_DEG.x, TURN_DEG.y)) * (1.0 if _rng.randf() < 0.5 else -1.0))
		var axis := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
		if axis.length_squared() < 0.0001:
			axis = Vector3.RIGHT
		part.rotate(axis.normalized(), deg_to_rad(_rng.randf_range(TILT_DEG.x, TILT_DEG.y)))


## The broken model put in place of `model`; null when none was.
static func broken_piece_of(model: Node3D) -> Node3D:
	if model == null or model.get_parent() == null:
		return null
	for sibling in model.get_parent().get_children():
		if sibling.get_meta(BROKEN_OF, 0) == model.get_instance_id():
			return sibling as Node3D
	return null


## The things of a look: the children of its holder, a group's (Things, a kit) one level in.
static func parts_of(holder: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if holder.get_child_count() == 0 or holder.is_in_group(&"breakable"):
		out.append(holder)
		return out
	for child in holder.get_children():
		if child is not Node3D:
			continue
		var node := child as Node3D
		if node.get_class() == "Node3D" and node.get_child_count() > 1 and not node.is_in_group(&"breakable"):
			for inner in node.get_children():
				if inner is Node3D:
					out.append(inner as Node3D)
		else:
			out.append(node)
	return out


## The root of the model a part wears (the node with the meta &"prop", deepest
## first: a KitItem has it and so has its model); null when none says.
static func model_of(part: Node3D) -> Node3D:
	for found in part.find_children("*", "Node3D", true, false):
		if found.has_meta(&"prop"):
			return found as Node3D
	return part if part.has_meta(&"prop") else null


## The name of the prop a part wears as drawn (its meta &"prop", set by ObstacleLook
## and KitItem on the model's root; not a KitItem's `prop`, which may have fallen
## out as its alt); "" unknown or already broken: nothing to swap.
static func prop_of(part: Node3D) -> String:
	var prop := str(part.get_meta(&"prop", ""))
	if prop == "" or prop.ends_with(BROKEN_SUFFIX):
		return ""
	return prop


## Where the broken model goes for a whole one at `whole_at`: the bottom and the
## centre of its box where the whole one's were, as wide as the whole one.
static func broken_transform(whole_at: Transform3D, whole: AABB, broken: AABB) -> Transform3D:
	var wide := maxf(whole.size.x, whole.size.z) / maxf(maxf(broken.size.x, broken.size.z), 0.001)
	var basis := whole_at.basis * Basis.from_scale(Vector3.ONE * wide)
	var whole_foot := Vector3(whole.get_center().x, whole.position.y, whole.get_center().z)
	var broken_foot := Vector3(broken.get_center().x, broken.position.y, broken.get_center().z)
	return Transform3D(basis, whole_at * whole_foot - basis * broken_foot)


func _lay_decal() -> void:
	if not ResourceLoader.exists(DECAL_TEXTURE):
		return
	var side := minf(maxf(footprint.size.x, footprint.size.y) + DECAL_MARGIN, DECAL_MAX)
	_decal = Decal.new()
	_decal.name = "BrokenDecal"
	_decal.texture_albedo = load(DECAL_TEXTURE)
	_decal.size = Vector3(side, 0.6, side)
	_decal.position = Vector3(0.0, 0.2, 0.0)
	_decal.rotation.y = _rng.randf_range(0.0, TAU)
	_decal.modulate = RoomLook.COLOR_COLD_TINT
	# The floor's layer only: never on a character (CharacterVisual.CHARACTER_LAYER).
	_decal.cull_mask = 1
	add_child(_decal)
