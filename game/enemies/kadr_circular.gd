## Task 73.5 (docs/tasks/73_playtest_task72.md; the author: «расходящуюся волну листов
## например через которую надо рывком пробегать»): «Циркуляр», the Kadrovik's ring of
## sheets. For `warn` its red round his desk (where it starts); then it goes out across
## the hall at `speed` - faster than the hero runs, so he cannot outrun it to a wall -
## a band `width` wide of turning sheets. It touches the hero once: `damage` and a push
## outwards. The dash's i-frames take him through it (Health.invulnerable: dodged, as
## the Brigade's chain is - BrigadeChain.bite); a dash outwards ends before it and it
## catches him after. Gaps (late sections): arcs [centre, half] of no sheets, no hurt.
## Past the hall's farthest corner it is gone; it goes with the room.
extends Node3D

const GROUP := &"kadr_circulars"
const TAG := &"kadr_circular"
## The hero's body round his centre (the band touches him within its half and this).
const BODY := 0.35
const SHEETS := 56
const SHEET_LIFT := 0.7
const SHEET_SIZE := Vector3(0.42, 0.02, 0.55)
const SEGMENTS := 72
const LINE_WIDTH := 0.22

var source: Node3D
var centre: Vector3 = Vector3.ZERO
var hall: Rect2 = Rect2()
var radius: float = 1.5
var speed: float = 8.0
var width: float = 0.6
var warn: float = 0.5
var damage: float = 16.0
var knock: float = 4.0
## [Vector2(angle, half)] in radians: no sheets, no hurt there.
var gaps: Array[Vector2] = []
var hero: Node3D
## Its paper (the Kadrovik's, made once as his fight is built).
var paper_material: StandardMaterial3D
## The record (tests): it struck the hero; he went through it in his dash.
var hits: int = 0
var dodged: int = 0

var _time: float = 0.0
var _done: bool = false
var _telegraph: Telegraph
var _sheets: Array[MeshInstance3D] = []
var _room: WeakRef


func setup(p_source: Node3D, p_centre: Vector3, p_hall: Rect2, p_radius: float, p_speed: float, p_width: float, p_warn: float, p_damage: float, p_knock: float, p_gaps: Array[Vector2]) -> Node3D:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	hall = p_hall
	radius = maxf(p_radius, 0.1)
	speed = maxf(p_speed, 0.1)
	width = maxf(p_width, 0.05)
	warn = maxf(p_warn, 0.0)
	damage = p_damage
	knock = p_knock
	gaps = p_gaps
	return self


func _ready() -> void:
	name = "KadrCircular"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_room = weakref(Rivet.room_of(self)) if Rivet.room_of(self) != null else null
	_telegraph = Telegraph.new()
	_telegraph.name = "Ring"
	add_child(_telegraph)
	if paper_material == null:
		paper_material = preload("res://enemies/kadr_sheet.gd").paper()
	var box := BoxMesh.new()
	box.size = SHEET_SIZE
	box.material = paper_material
	for i in SHEETS:
		var sheet := MeshInstance3D.new()
		sheet.name = "Sheet%d" % i
		sheet.mesh = box
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.visible = false
		add_child(sheet)
		_sheets.append(sheet)
	_draw()


## True while it goes out (its red over).
func is_moving() -> bool:
	return _time >= warn


## Its radius now (from his desk).
func reach() -> float:
	return radius + speed * maxf(_time - warn, 0.0)


## True when `angle` (radians, atan2(z, x) round the centre) is in one of its gaps.
func in_gap(angle: float) -> bool:
	for gap in gaps:
		if absf(angle_difference(angle, gap.x)) <= gap.y:
			return true
	return false


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	var before := reach()
	_time += delta
	if is_moving():
		_strike(before, reach())
	_draw()
	if reach() > _farthest() + width:
		queue_free()


func _farthest() -> float:
	var far := 0.0
	for corner: Vector2 in [hall.position, Vector2(hall.end.x, hall.position.y), hall.end, Vector2(hall.position.x, hall.end.y)]:
		far = maxf(far, corner.distance_to(Vector2(centre.x, centre.z)))
	return far


## The hero the band swept over this tick (from `before` to `now`), outside its gaps.
func _strike(before: float, now: float) -> void:
	if _done or not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	var offset := Vector2(hero.global_position.x - centre.x, hero.global_position.z - centre.z)
	var at := offset.length()
	var half := width * 0.5 + BODY
	if at < before - half or at > now + half or in_gap(offset.angle()):
		return
	var box := hero.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return
	var way := Vector3(offset.x, 0.0, offset.y).normalized() if at > 0.01 else Vector3.BACK
	var friction := Tuning.f(&"player/friction", 60.0)
	var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, source if is_instance_valid(source) else self, way, sqrt(2.0 * friction * maxf(knock, 0.0)), TAG)
	if box.health != null and box.health.invulnerable:
		box.health.note_dodged(hit)
		dodged = 1
		return
	_done = true
	if box.take_hit(hit):
		hits += 1
		Events.sfx.emit(&"rivet_hit", hero.global_position)


func _draw() -> void:
	var now := reach()
	var inside := hall.grow(-0.15)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for i in SEGMENTS:
		var a := TAU * float(i) / float(SEGMENTS)
		var b := TAU * float(i + 1) / float(SEGMENTS)
		if in_gap((a + b) * 0.5):
			continue
		var from := centre + Vector3(cos(a), 0.0, sin(a)) * now
		var to := centre + Vector3(cos(b), 0.0, sin(b)) * now
		if not inside.has_point(Vector2(from.x, from.z)) or not inside.has_point(Vector2(to.x, to.z)):
			continue
		starts.append(from + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
		ends.append(to + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
	if starts.is_empty():
		_telegraph.clear()
	else:
		var alpha := Telegraph.ALPHA_STRONG if is_moving() else lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, clampf(_time / maxf(warn, 0.01), 0.0, 1.0))
		_telegraph.show_lines(starts, ends, LINE_WIDTH if is_moving() else LINE_WIDTH * 0.6, alpha)
	for i in _sheets.size():
		var sheet := _sheets[i]
		var angle := TAU * (float(i) + 0.5) / float(_sheets.size())
		var spot := centre + Vector3(cos(angle), 0.0, sin(angle)) * now
		sheet.visible = is_moving() and not in_gap(angle) and inside.has_point(Vector2(spot.x, spot.z))
		if sheet.visible:
			sheet.position = spot + Vector3(0.0, SHEET_LIFT, 0.0)
			sheet.rotation = Vector3(0.3, -angle + _time * TAU * 1.5, 0.0)
