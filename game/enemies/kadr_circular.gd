## Task 73.5 (docs/tasks/73_playtest_task72.md; the author: «расходящуюся волну листов
## например через которую надо рывком пробегать»): «Циркуляр», the Kadrovik's ring of
## sheets. For `warn` its red round his desk (where it starts); then it goes out across
## the hall at `speed` - faster than the hero runs, so he cannot outrun it to a wall -
## a band `width` wide of turning sheets. It touches the hero once: `damage` and a push
## outwards. The dash's i-frames take him through it (Health.invulnerable: dodged, as
## the Brigade's chain is - BrigadeChain.bite); a dash outwards ends before it and it
## catches him after. Gaps (late sections): arcs [centre, half] of no sheets, no hurt.
## Past the hall's farthest corner it is gone; it goes with the room.
## Task 75.4 (the author: «не совсем понимаю когда дамажит волна бумаг»): what hurts is
## what is drawn - the red band on the floor exactly `width` wide, the sheets low over
## it and close (SHEET_STEP apart along it, never a hole a body goes through), none and
## no red in a gap; it strikes as the band reaches the hero's body.
extends Node3D

const GROUP := &"kadr_circulars"
const TAG := &"kadr_circular"
## The hero's body round his centre (the band touches him within its half and this).
const BODY := 0.35
## The sheets over the band: this far apart along it, at most this many (a MultiMesh),
## this high over the floor (low: seen where they are, over the red band, not before it).
const SHEET_STEP := 0.45
const MAX_SHEETS := 128
const SHEET_LIFT := 0.22
## A sheet: across the band (x) and along the way out (z) - it covers the band's width.
const SHEET_SIZE := Vector3(0.42, 0.02, 0.55)
const SEGMENTS := 96
## The band drawn as this many lines side by side (Telegraph draws a line up to 0.4 m solid).
const BAND_LINES := 3
## Its red round the desk before it goes.
const WARN_WIDTH := 0.16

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
var _multi: MultiMesh
var _sheets: MultiMeshInstance3D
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
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.mesh = box
	_multi.instance_count = MAX_SHEETS
	_multi.visible_instance_count = 0
	_multi.custom_aabb = AABB(Vector3(hall.position.x, -1.0, hall.position.y), Vector3(hall.size.x, 3.0, hall.size.y))
	_sheets = MultiMeshInstance3D.new()
	_sheets.name = "Sheets"
	_sheets.multimesh = _multi
	_sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheets)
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
		# Once a ring (the log: one dodge, not one a tick of his dash in the band).
		if dodged == 0:
			box.health.note_dodged(hit)
		dodged = 1
		return
	_done = true
	if box.take_hit(hit):
		hits += 1
		Events.sfx.emit(&"rivet_hit", hero.global_position)


func _draw() -> void:
	var now := reach()
	var moving := is_moving()
	var inside := hall.grow(-0.15)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	# Moving: BAND_LINES lines side by side make the band `width` wide; before: one thin red ring.
	var lanes := BAND_LINES if moving else 1
	var lane_width := width / float(BAND_LINES) if moving else WARN_WIDTH
	for i in SEGMENTS:
		var a := TAU * float(i) / float(SEGMENTS)
		var b := TAU * float(i + 1) / float(SEGMENTS)
		if in_gap((a + b) * 0.5):
			continue
		for lane in lanes:
			var r := now + (float(lane) - float(lanes - 1) * 0.5) * lane_width
			var from := centre + Vector3(cos(a), 0.0, sin(a)) * r
			var to := centre + Vector3(cos(b), 0.0, sin(b)) * r
			if not inside.has_point(Vector2(from.x, from.z)) or not inside.has_point(Vector2(to.x, to.z)):
				continue
			starts.append(from + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
			ends.append(to + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
	if starts.is_empty():
		_telegraph.clear()
	else:
		var alpha := Telegraph.ALPHA_STRONG if moving else lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, clampf(_time / maxf(warn, 0.01), 0.0, 1.0))
		# A hair wider than its share: the lanes meet with no seam.
		_telegraph.show_lines(starts, ends, lane_width + (0.02 if moving else 0.0), alpha)
	_place_sheets()


## The sheets' spots now (tests; the MultiMesh is written, never read back): along the
## band's middle SHEET_STEP apart, none in a gap or out of the hall; more than
## MAX_SHEETS - spread evenly over them. Empty before it goes.
func sheet_spots() -> PackedVector3Array:
	var out := PackedVector3Array()
	if not is_moving():
		return out
	var now := reach()
	var inside := hall.grow(-0.15)
	var count := clampi(ceili(TAU * now / SHEET_STEP), 8, 4096)
	for i in count:
		var angle := TAU * (float(i) + 0.5) / float(count)
		if in_gap(angle):
			continue
		var spot := centre + Vector3(cos(angle), 0.0, sin(angle)) * now
		if inside.has_point(Vector2(spot.x, spot.z)):
			out.append(spot)
	if out.size() <= MAX_SHEETS:
		return out
	var spread := PackedVector3Array()
	for i in MAX_SHEETS:
		spread.append(out[int(float(i) * float(out.size()) / float(MAX_SHEETS))])
	return spread


## The sheets over the band: each across it (its long side out from the desk), fluttering low.
func _place_sheets() -> void:
	var spots := sheet_spots()
	for i in spots.size():
		var way := Vector3(spots[i].x - centre.x, 0.0, spots[i].z - centre.z)
		var yaw := PI * 0.5 - atan2(way.z, way.x)
		var tilt := 0.35 * sin(_time * 9.0 + float(i) * 1.7)
		var roll := 0.25 * sin(_time * 6.0 + float(i) * 2.9)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, roll)
		var lift := SHEET_LIFT + 0.08 * sin(_time * 7.0 + float(i) * 2.3)
		_multi.set_instance_transform(i, Transform3D(basis, spots[i] + Vector3(0.0, lift, 0.0)))
	_multi.visible_instance_count = spots.size()
