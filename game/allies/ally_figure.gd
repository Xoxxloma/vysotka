## One of the three in the basement (rules §8и, D-052; docs/story.md) as the
## hero sees it: the teacher at his desk on his chair, the engineer standing at
## his bench, the doctor on a crate turned over by the car's seat. One script for
## the three, each scene its data (game/allies/<who>.tscn).
##
## The basement's place of an ally (game-developer2's BasementAlly) holds it as
## its "Look" and turns it: at work it looks along +Z of this node. work() (also
## on its own from the start) plays its work clips; talk(hero) drops the work and
## turns it to the hero, following him - the engineer all of him, a seated one
## his spine, neck and head (AllyLook), his hips where they sit; work() again
## when the talk is over.
##
## Its seat is its own: a prop model under it (the teacher's chair, the doctor's
## crate), scaled so that its top is where the figure sits (AllyLook.seat_top: a
## seat as high as its legs, or the seated clips', which the seat is fitted to).
## A body as wide as it stands in the hero's way (Layers.WORLD).
class_name AllyFigure
extends Node3D

signal clip_changed(clip: String)

const GROUP := &"ally_figures"
const BLEND_SEC := AllyLook.CLIP_BLEND_SEC
const ROUNDS_MIN := AllyLook.ROUNDS_MIN
const ROUNDS_MAX := AllyLook.ROUNDS_MAX
## The engineer turns to the hero (and back) in about this time.
const TURN_SEC := 0.12
## Its body: a cylinder this wide (metres), over its seat too.
const BODY_RADIUS := 0.32

@export var who: StringName = &""
@export var height: float = 1.8
@export var seated: bool = false
## How much of its clips' hips way it keeps (MixamoClip.HIPS_*).
@export var hips_motion: int = MixamoClip.HIPS_NONE
## Seated: its hips and its seat this much higher than its clips have them
## (the teacher's hands over his desk).
@export var lift: float = 0.0
@export var work_files: PackedStringArray = PackedStringArray()
@export var talk_files: PackedStringArray = PackedStringArray()
## Its seat: a prop (game/art/props/<seat_model>), turned over or not, where under
## it (this node's space) and turned (degrees); where on its height one sits
## (a share of it: the chair's seat, the bottom of a crate turned over).
@export var seat_model: String = ""
@export var seat_flip: bool = false
@export var seat_offset: Vector3 = Vector3.ZERO
@export var seat_yaw: float = 0.0
@export var seat_surface: float = 1.0
## A board laid on the seat, flush with its top (a crate turned over shows its
## bottom's frame, the planks inside it lower: one sits on the board).
@export var seat_lid: bool = false
const LID_COLOR := Color(0.3, 0.23, 0.16)
const LID_THICKNESS := 0.025
const LID_INSET := 0.03
## The thing it works at: the room's KitItem of that name nearest to it ("Desk",
## "Workbench").
@export var surface_item: String = ""
## The thing it works on, on the floor before it (a prop, game/art/props/<name>):
## where (this node's space), how high, turned (degrees). The engineer's clips
## crouch, kneel and reach for the floor: what he mends lies there.
@export var work_prop: String = ""
@export var work_prop_offset: Vector3 = Vector3.ZERO
@export var work_prop_height: float = 0.4
@export var work_prop_yaw: float = 0.0

var look: AllyLook
var _turn: Node3D
var _seat: Node3D
var _hero: Node3D
var _talking: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	_turn = Node3D.new()
	_turn.name = "Turn"
	add_child(_turn)
	look = AllyLook.new()
	look.name = "Look"
	look.model_name = who
	look.height = height
	look.seated = seated
	look.hips_motion = hips_motion
	look.lift = lift
	look.work_files = work_files
	look.talk_files = talk_files
	look.anchor = self
	# CharacterVisual turns its model to look along its -Z: this one along +Z.
	look.rotation.y = PI
	_turn.add_child(look)
	look.clip_changed.connect(func(clip: String) -> void: clip_changed.emit(clip))
	if seated and not seat_model.is_empty():
		_seat = _build_seat()
	if not work_prop.is_empty():
		_add_work_prop()
	_add_body()
	work()


func _process(delta: float) -> void:
	if seated or _turn == null:
		return
	# The engineer: all of him to the hero, back to his bench after.
	var yaw := 0.0
	if _talking and is_instance_valid(_hero):
		var local := to_local(_hero.global_position)
		if Vector2(local.x, local.z).length() > 0.05:
			yaw = atan2(local.x, local.z)
	_turn.rotation.y = lerp_angle(_turn.rotation.y, yaw, 1.0 - exp(-delta / TURN_SEC))


## At work: its work clips, turned back to its place.
func work() -> void:
	_talking = false
	_hero = null
	if look != null:
		look.work()


## Drops the work and turns to `hero`, following him, a talk clip playing.
func talk(hero: Node3D) -> void:
	_talking = true
	_hero = hero
	if look != null:
		look.talk(hero)


func is_talking() -> bool:
	return _talking


## The meshes of its body (not its seat): the ones an outline goes on.
func body_meshes() -> Array[MeshInstance3D]:
	return look.body_meshes() if look != null else ([] as Array[MeshInstance3D])


func work_clips() -> PackedStringArray:
	return look.work_clips() if look != null else PackedStringArray()


func talk_clips() -> PackedStringArray:
	return look.talk_clips() if look != null else PackedStringArray()


func current_clip() -> String:
	return look.current_clip() if look != null else ""


## Where its head looks (flat, the world), from the drawn skeleton.
func facing() -> Vector3:
	return look.facing() if look != null else Vector3.ZERO


## Its seat (the node "Seat"); null standing.
func seat() -> Node3D:
	return _seat


## The top of its seat in the world (y); its floor standing.
func seat_top() -> float:
	return global_position.y + (look.seat_top() if look != null else 0.0)


## The desk or the bench it works at: the room's KitItem `surface_item` nearest to it.
func work_surface() -> Node3D:
	if surface_item.is_empty():
		return null
	var room: Node = get_parent()
	while room != null and not room.has_method(&"get_doors"):
		room = room.get_parent()
	if room == null:
		room = get_parent()
	if room == null:
		return null
	var best: Node3D = null
	for node in room.find_children(surface_item, "", true, false):
		var item := node as Node3D
		if item != null and (best == null or item.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = item
	return best


## The seat's model, its top at AllyLook.seat_top() over this node's floor.
func _build_seat() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Seat"
	holder.position = seat_offset
	holder.rotation.y = deg_to_rad(seat_yaw)
	add_child(holder)
	var scene := ObstacleLook.scene_of(seat_model)
	var top := look.seat_top() if look != null else 0.0
	if scene == null or top <= 0.0:
		return holder
	var box := ObstacleLook.bounds_of(seat_model)
	var scale := top / maxf(box.size.y * seat_surface, 0.001)
	var prop := scene.instantiate() as Node3D
	prop.name = "Prop"
	prop.scale = Vector3.ONE * scale
	if seat_flip:
		# Its bottom up: turned over about its own X, its middle kept.
		prop.rotation.x = PI
		prop.position = Vector3(-box.get_center().x, box.end.y, box.get_center().z) * scale
	else:
		prop.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	holder.add_child(prop)
	if seat_lid:
		var board := BoxMesh.new()
		board.size = Vector3(box.size.x * scale - LID_INSET * 2.0, LID_THICKNESS, box.size.z * scale - LID_INSET * 2.0)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = LID_COLOR
		wood.roughness = 0.9
		board.material = wood
		var lid := MeshInstance3D.new()
		lid.name = "Lid"
		lid.mesh = board
		lid.position = Vector3(0.0, top - LID_THICKNESS * 0.5, 0.0)
		holder.add_child(lid)
	return holder


## What it works on, on the floor (work_prop): a prop as tall as work_prop_height.
func _add_work_prop() -> void:
	var scene := ObstacleLook.scene_of(work_prop)
	if scene == null:
		return
	var box := ObstacleLook.bounds_of(work_prop)
	var scale := work_prop_height / maxf(box.size.y, 0.001)
	var prop := scene.instantiate() as Node3D
	prop.name = "WorkProp"
	prop.scale = Vector3.ONE * scale
	prop.rotation.y = deg_to_rad(work_prop_yaw)
	var shift := Basis(Vector3.UP, prop.rotation.y) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
	prop.position = work_prop_offset + Vector3(shift.x, -box.position.y * scale, shift.z)
	add_child(prop)


func _add_body() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = height
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, height * 0.5, 0.0)
	body.add_child(collision)
	add_child(body)
