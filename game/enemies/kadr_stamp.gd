## Task 72 (design.md §8яэ.4, «Печать»; its base the workshops' press, MachinePress):
## one blow of the Kadrovik's stamp on a plate of the floor. For `warn` seconds the
## plate's red outline (danger, as the press's) and the stamp's head hanging over it
## (the paw - its look a prototype: a dark block); then the head falls - `damage` to
## the hero (and, only while `enemy/friendly_fire` is on - task 110: off - to enemies,
## not the Kadrovik) whose body stands on the plate. Where
## it struck stays the «ОТКАЗАНО» print for `refusal_sec`: the hero standing in it
## takes `refusal_damage` every `refusal_tick` - it only hurts (the author: «не нужно
## бафать ГГ штампом»), nothing of his is helped by it. Goes with the room.
extends Node3D

const GROUP := &"kadr_stamps"
const TAG := &"kadr_stamp"
const REFUSAL_TAG := &"kadr_refusal"
## The head over the plate, its fall, its rise (as the press's).
const HEAD_REST := 3.0
const FALL_SEC := 0.08
const RISE_SEC := 0.35
const HEAD_THICK := 0.35
const MAX_VICTIMS := 16
const COLOR_HEAD := Color(0.2, 0.2, 0.22)
const COLOR_INK := Color(0.7, 0.06, 0.05, 0.55)
const REFUSAL_TEXT := "ОТКАЗАНО"
## Task 81.4 (the author: «отказано должен быть ровно в штампе а сейчас надпись
## огромная», then «надпись отказано пусть идет по диагонали как и шла»): the word
## lies inside the plate - centred, tilted WORD_TILT as before, its turned box with
## this share of the plate's side free on each edge (the font's box with its whole
## outline; the shaped label leaves about 10 %); its letters scaled to the plate, any size.
const WORD_MARGIN := 0.085
const WORD_TILT := -14.0
const WORD_FONT := 72
## Dark ink on the red plate (read on a small one too): a dark red, its outline the same.
const COLOR_WORD := Color(0.16, 0.0, 0.0)
const WORD_OUTLINE := 10

enum Phase { WARN, FALLEN, PRINT, GONE }

var source: Node3D
## The plate in the world's XZ (axis-aligned).
var rect: Rect2 = Rect2()
var warn: float = 0.8
var damage: float = 20.0
var refusal_sec: float = 5.0
var refusal_damage: float = 6.0
var refusal_tick: float = 0.5
## The record (tests): the blow struck the hero; the print burnt him this often.
var struck_hero: bool = false
var burns: int = 0

var phase: Phase = Phase.WARN
var _time: float = 0.0
var _tick_left: float = 0.0
var _telegraph: Telegraph
var _head: MeshInstance3D
var _print: Node3D
var _room: WeakRef
## Engineering §7: the head's and the ink's materials one for all his stamps -
## the Kadrovik's (materials(), made as his fight is built); its own with none.
var head_material: StandardMaterial3D
var ink_material: StandardMaterial3D


## Call before add_child(): a stamp on the plate of `size` centred on `centre`.
func setup(p_source: Node3D, centre: Vector3, size: Vector2, p_warn: float, p_damage: float, p_refusal_sec: float, p_refusal_damage: float, p_tick: float) -> Node3D:
	source = p_source
	rect = Rect2(Vector2(centre.x, centre.z) - size * 0.5, size)
	warn = maxf(p_warn, 0.0)
	damage = p_damage
	refusal_sec = p_refusal_sec
	refusal_damage = p_refusal_damage
	refusal_tick = maxf(p_tick, 0.05)
	return self


func _ready() -> void:
	name = "KadrStamp"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	_room = weakref(Rivet.room_of(self)) if Rivet.room_of(self) != null else null
	_telegraph = Telegraph.new()
	_telegraph.name = "Outline"
	add_child(_telegraph)
	_head = MeshInstance3D.new()
	_head.name = "Head"
	var box := BoxMesh.new()
	box.size = Vector3(rect.size.x * 0.8, HEAD_THICK, rect.size.y * 0.8)
	if head_material == null or ink_material == null:
		var made := materials()
		head_material = made[0]
		ink_material = made[1]
	box.material = head_material
	_head.mesh = box
	_head.position.y = HEAD_REST
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_head)
	_telegraph.show_polygon(corners(), Telegraph.ALPHA_ZONE)


## [the head's, the ink's] materials (the Kadrovik makes them once, as his fight is built).
static func materials() -> Array[StandardMaterial3D]:
	var head := StandardMaterial3D.new()
	head.albedo_color = COLOR_HEAD
	head.roughness = 0.6
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = COLOR_INK
	return [head, ink]


## The plate's corners on the floor (the world's).
func corners() -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		out.append(Vector3(corner.x, Telegraph.FLOOR_Y, corner.y))
	return out


func covers(world_point: Vector3) -> bool:
	return rect.has_point(Vector2(world_point.x, world_point.z))


## True while its outline is lit (the blow to come).
func is_warning() -> bool:
	return phase == Phase.WARN


## True while its «ОТКАЗАНО» lies on the floor.
func is_print() -> bool:
	return phase == Phase.PRINT


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	_time += delta
	match phase:
		Phase.WARN:
			_telegraph.show_polygon(corners(), lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, clampf(_time / maxf(warn, 0.01), 0.0, 1.0)))
			if _time >= maxf(warn - FALL_SEC, 0.0):
				_head.position.y = lerpf(HEAD_REST, 0.05, clampf((_time - (warn - FALL_SEC)) / FALL_SEC, 0.0, 1.0))
			if _time >= warn:
				_blow()
		Phase.FALLEN, Phase.PRINT:
			_head.position.y = lerpf(0.05, HEAD_REST, clampf(_time / RISE_SEC, 0.0, 1.0))
			_head.visible = _time < RISE_SEC
			if phase == Phase.FALLEN and _time >= RISE_SEC * 0.5:
				phase = Phase.PRINT
			_burn(delta)
			if _time >= refusal_sec:
				phase = Phase.GONE
				queue_free()


func _blow() -> void:
	phase = Phase.FALLEN
	_time = 0.0
	_telegraph.clear()
	Events.sfx.emit(&"press_slam", global_position)
	Events.camera_shake_requested.emit(0.25)
	var mask := Layers.PLAYER_HURTBOX | (Layers.ENEMY_HURTBOX if Tuning.f(&"enemy/friendly_fire", Enemy.BASE_TUNING[&"enemy/friendly_fire"]) > 0.0 else 0)  # Task 110.
	for box in _hurtboxes(mask):
		var owner := box.get_parent() as Node3D
		var away := Vector3(owner.global_position.x - global_position.x, 0.0, owner.global_position.z - global_position.z)
		var hit := HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, away.normalized() if away.length() > 0.01 else Vector3.BACK, 0.0, TAG)
		if box.take_hit(hit) and owner is Player:
			struck_hero = true
	if refusal_sec > 0.0:
		_lay_print()
		_tick_left = refusal_tick


## «ОТКАЗАНО» burns the hero standing in it, every refusal_tick.
func _burn(delta: float) -> void:
	if refusal_sec <= 0.0 or refusal_damage <= 0.0:
		return
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left += refusal_tick
	for box in _hurtboxes(Layers.PLAYER_HURTBOX):
		var hit := HitInfo.make(refusal_damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, Vector3.ZERO, 0.0, REFUSAL_TAG)
		if box.take_hit(hit):
			burns += 1


## The hurtboxes of `mask` whose owners stand on the plate (not the stamp's own Kadrovik).
func _hurtboxes(mask: int) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if not is_inside_tree():
		return out
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x + 2.0, 4.0, rect.size.y + 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.0, 0.0))
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_VICTIMS):
		var box := result.get("collider") as Hurtbox
		if box == null or out.has(box):
			continue
		var owner := box.get_parent() as Node3D
		if owner == null or owner == source:
			continue
		var enemy := owner as Enemy
		if enemy != null and not enemy.is_active():
			continue
		if covers(owner.global_position):
			out.append(box)
	return out


## The print: the ink's red plate and the word, flat on the floor.
func _lay_print() -> void:
	_print = Node3D.new()
	_print.name = "Refusal"
	add_child(_print)
	var plate := MeshInstance3D.new()
	plate.name = "Ink"
	var quad := PlaneMesh.new()
	quad.size = rect.size * 0.92
	quad.material = ink_material
	plate.mesh = quad
	plate.position.y = Telegraph.FLOOR_Y + 0.01
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_print.add_child(plate)
	var word := Label3D.new()
	word.name = "Word"
	word.text = REFUSAL_TEXT
	word.font_size = WORD_FONT
	word.outline_size = WORD_OUTLINE
	word.pixel_size = word_pixel_size(rect.size, word.font)
	word.modulate = COLOR_WORD
	word.outline_modulate = COLOR_WORD
	word.rotation_degrees = Vector3(-90.0, 0.0, WORD_TILT)
	word.position.y = Telegraph.FLOOR_Y + 0.03
	word.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_print.add_child(word)


## The word's pixel_size for a plate of `size`: its letters (and their outline),
## turned `tilt` degrees, fill the plate less WORD_MARGIN on each edge, by the
## tighter of the turned box's width and height. Measured by the font itself (the
## label has no shape before it is in a tree).
static func word_pixel_size(size: Vector2, font: Font = null, tilt: float = WORD_TILT) -> float:
	var used: Font = font if font != null else ThemeDB.fallback_font
	var text := used.get_string_size(REFUSAL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, -1, WORD_FONT)
	var letters := Vector2(text.x, used.get_height(WORD_FONT)) + Vector2.ONE * WORD_OUTLINE
	var c := absf(cos(deg_to_rad(tilt)))
	var s := absf(sin(deg_to_rad(tilt)))
	var turned := Vector2(letters.x * c + letters.y * s, letters.x * s + letters.y * c)
	var room := size * (1.0 - 2.0 * WORD_MARGIN)
	return maxf(minf(room.x / turned.x, room.y / turned.y), 0.0)
