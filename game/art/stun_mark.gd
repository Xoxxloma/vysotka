## Task 81.2 (the author, 19 Dec 2026: «у нас сейчас оглушение визуально (по крайней мере
## я не видел) никак не показывается»): a stunned enemy's mark over its head, shown while
## Enemy.is_stunned() says so and gone the frame it ends (a held, a dead or a spawning
## enemy none). Every enemy's - a boss's, the Brigade's five, the Chief's alike: it asks
## is_stunned() alone, so whoever can be stunned shows it and whoever cannot never does.
##
## Its look (`fx/stun_mark`): 3 «круг из звёздочек» (LOOK_CIRCLE) - the author's pick of
## 19 Dec («круг из звездочек попробовать»), the default: CIRCLE_STARS four-pointed stars
## even round a circle of the ring's radius, the circle turning, the stars turned to the
## camera, twinkling out of step; the circle hung low enough by its body's height that on
## the screen it never touches its health bar (the brute's too). Kept at the knob till the
## author's last word: 0 none, 1 «искры» (LOOK_SPARKS) - SPARKS bigger stars circling the
## head; 2 «кольцо» (LOOK_RING) - a dashed ring over the head, turning and wobbling.
##
## The world's amber (NeonLook.AMBER, hue 0.08: not the danger's red, not the hero's teal,
## not static, below the three's gold), a dark rim round every piece, so it reads on light
## tiles as the white aim does. Under the hero's labels (theirs 0), over the health bar
## (EnemyHealthBar.PRIORITY). Its two materials are of the health bars' kind (unshaded,
## alpha, no depth test, both sides): that shader is drawn in every fight already, so a
## first stun compiles nothing (engineering §7); they and the meshes are static, shared.
##
## Put on every enemy by EnemyBars beside its bar (a warm-up's build none). A child of
## its enemy, top_level: it follows the enemy's place, its pieces turned to the camera.
## No class_name: preload("res://art/stun_mark.gd").
extends Node3D

const NODE_NAME := "StunMark"
const LOOK_NONE := 0
const LOOK_SPARKS := 1
const LOOK_RING := 2
const LOOK_CIRCLE := 3
const TUNING: Dictionary[StringName, float] = {
	## 0 none, 1 sparks, 2 ring, 3 a circle of stars (task 81.2: the author's pick).
	&"fx/stun_mark": 3.0,
}
const AMBER := NeonLook.AMBER
const RIM := Color(0.03, 0.03, 0.04, 0.85)
## Over the health bar (its back -3, its fill -2), under the hero's labels (0).
const PRIORITY := -1
## The orbit's height against the top of its hurtbox (the crown), metres.
const LIFT := -0.05
## The orbit's radius: its body's this many times, never under ORBIT_MIN (m).
const ORBIT_BODY := 1.15
const ORBIT_MIN := 0.42
## Its height is looked at again this often (an elite grows, a model comes).
const HEIGHT_EVERY := 0.5
## It pops in over this long (s), from POP_FROM of its size.
const POP_SEC := 0.1
const POP_FROM := 0.3

## Sparks: this many, a turn in SPARK_TURN s; a star's points' and waist's radii (m), its
## rim's margin; the twinkle - its size swings by TWINKLE at TWINKLE_HZ.
const SPARKS := 3
const SPARK_TURN := 0.8
const STAR_OUTER := 0.22
const STAR_INNER := 0.07
const STAR_RIM := 0.045
const TWINKLE := 0.18
const TWINKLE_HZ := 5.0

## Ring: this many dashes, each this share of its arc lit; its width and rim's margin (m);
## a turn in RING_TURN s; it leans WOBBLE rad, its lean going round in WOBBLE_TURN s.
const DASHES := 8
const DASH_SHARE := 0.62
const RING_WIDTH := 0.085
const RING_RIM := 0.035
const RING_TURN := 1.1
const WOBBLE := 0.28
const WOBBLE_TURN := 0.7

## Circle: this many stars, a turn in CIRCLE_TURN s; a star's radii and rim (m; task 81.2,
## the author: «звезды уменьшить над головой» - 0.17 -> 0.1). Its
## stars' top on the screen stays CIRCLE_GAP (m) under its health bar's line.
const CIRCLE_STARS := 6
const CIRCLE_TURN := 1.6
const SMALL_OUTER := 0.1
const SMALL_INNER := 0.033
const SMALL_RIM := 0.025
const CIRCLE_GAP := 0.05

static var _amber: StandardMaterial3D
static var _rim: StandardMaterial3D
static var _star: ArrayMesh
static var _star_rim: ArrayMesh
static var _ring: ArrayMesh
static var _ring_rim: ArrayMesh
static var _small: ArrayMesh
static var _small_rim: ArrayMesh

var enemy: Enemy
var _look: int = LOOK_NONE
## The look the pieces are built for (the knob may turn in F1 mid-fight).
var _built: int = LOOK_NONE
var _pieces: Array[Node3D] = []
var _height: float = 2.0
var _height_left: float = 0.0
var _shown_for: float = 0.0
var _clock: float = 0.0


## The mark of `target` (made once; null for none).
static func attach(target: Enemy) -> Node3D:
	if target == null:
		return null
	var had := of(target)
	if had != null:
		return had
	var mark: Node3D = (load("res://art/stun_mark.gd") as GDScript).new()
	mark.name = NODE_NAME
	mark.set(&"enemy", target)
	target.add_child(mark)
	return mark


## The mark of `target`, null when none.
static func of(target: Node) -> Node3D:
	return target.get_node_or_null(NODE_NAME) as Node3D if target != null else null


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The look the knob asks for now (LOOK_*).
static func look_now() -> int:
	return clampi(roundi(tuned(&"fx/stun_mark")), LOOK_NONE, LOOK_CIRCLE)


func _ready() -> void:
	for key: StringName in TUNING:
		tuned(key)
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


## True while it is seen (tests, probes).
func shown() -> bool:
	return visible


## Its look now (LOOK_*; LOOK_NONE while hidden).
func look() -> int:
	return _built if visible else LOOK_NONE


func _process(delta: float) -> void:
	_look = look_now()
	var on := _look != LOOK_NONE and _stunned()
	if not on:
		visible = false
		_shown_for = 0.0
		return
	if _built != _look:
		_build(_look)
	if not visible:
		_height_left = 0.0
		_clock = randf() * 10.0
	visible = true
	_shown_for += delta
	_clock += delta
	_height_left -= delta
	if _height_left <= 0.0:
		_height_left = HEIGHT_EVERY
		_height = EnemyHealthBar._top_of(enemy) + LIFT
	_place()


func _stunned() -> bool:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		return false
	return enemy.is_active() and enemy.is_stunned()


func _place() -> void:
	var at := enemy.global_position + Vector3.UP * _height
	global_transform = Transform3D(Basis.IDENTITY, at)
	var pop := lerpf(POP_FROM, 1.0, clampf(_shown_for / POP_SEC, 0.0, 1.0))
	var radius := maxf(enemy.body_radius * ORBIT_BODY, ORBIT_MIN)
	if _built == LOOK_SPARKS:
		_place_stars(radius, pop, SPARK_TURN, Vector3.ZERO)
	elif _built == LOOK_CIRCLE:
		_place_stars(radius, pop, CIRCLE_TURN, Vector3.DOWN * _circle_drop(radius))
	elif _built == LOOK_RING:
		var turn := Basis(Vector3.UP, TAU * _clock / RING_TURN)
		var lean_axis := Vector3(cos(TAU * _clock / WOBBLE_TURN), 0.0, sin(TAU * _clock / WOBBLE_TURN))
		var basis := Basis(lean_axis, WOBBLE) * turn
		_pieces[0].transform = Transform3D(basis.scaled(Vector3.ONE * radius * pop), Vector3.ZERO)


func _facing() -> Basis:
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	return camera.global_basis.orthonormalized() if camera != null else Basis(Vector3.RIGHT, -PI * 0.25)


## The stars even round the circle, `offset` from the crown, each turned to the camera.
func _place_stars(radius: float, pop: float, turn_sec: float, offset: Vector3) -> void:
	var facing := _facing()
	var spin := TAU * _clock / turn_sec
	for i in _pieces.size():
		var angle := spin + TAU * float(i) / float(_pieces.size())
		var twinkle := 1.0 + TWINKLE * sin(TAU * TWINKLE_HZ * _clock + float(i) * 2.1)
		var size := pop * twinkle
		var star := _pieces[i]
		star.transform = Transform3D(facing.scaled(Vector3.ONE * size), offset + Vector3(cos(angle), 0.0, sin(angle)) * radius)


## How far under the crown the circle hangs: on the screen (its up the camera's) the top
## of its farthest star - the circle's far side rises by its radius times the camera's
## lean - stays CIRCLE_GAP under the bottom of its health bar (bars/above over the crown).
func _circle_drop(radius: float) -> float:
	var up := _facing().y
	var lean := Vector2(up.x, up.z).length()
	var star := (SMALL_OUTER + SMALL_RIM) * (1.0 + TWINKLE)
	# The bar faces the camera: its half thickness is on the screen as it is.
	var under := star + CIRCLE_GAP + radius * lean + EnemyHealthBar.tuned(&"bars/thick") * 0.5 + EnemyHealthBar.BORDER
	return maxf(LIFT + under / maxf(up.y, 0.2) - EnemyHealthBar.tuned(&"bars/above"), 0.0)


func _build(look_id: int) -> void:
	for piece in _pieces:
		piece.queue_free()
	_pieces.clear()
	_built = look_id
	_ensure_shared()
	if look_id == LOOK_SPARKS:
		for i in SPARKS:
			_pieces.append(_piece("Spark%d" % i, _star, _star_rim))
	elif look_id == LOOK_CIRCLE:
		for i in CIRCLE_STARS:
			_pieces.append(_piece("Star%d" % i, _small, _small_rim))
	elif look_id == LOOK_RING:
		_pieces.append(_piece("Ring", _ring, _ring_rim))


## A piece: its amber over its dark rim.
func _piece(piece_name: String, mesh: Mesh, rim_mesh: Mesh) -> Node3D:
	var holder := Node3D.new()
	holder.name = piece_name
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(holder)
	for row: Array in [[rim_mesh, _rim, "Rim"], [mesh, _amber, "Lit"]]:
		var part := MeshInstance3D.new()
		part.name = row[2]
		part.mesh = row[0]
		part.material_override = row[1]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		holder.add_child(part)
	return holder


static func _ensure_shared() -> void:
	if _amber != null:
		return
	_amber = _material(AMBER, PRIORITY)
	_rim = _material(RIM, PRIORITY - 1)
	_star = _star_mesh(STAR_OUTER, STAR_INNER)
	_star_rim = _star_mesh(STAR_OUTER + STAR_RIM, STAR_INNER + STAR_RIM)
	_small = _star_mesh(SMALL_OUTER, SMALL_INNER)
	_small_rim = _star_mesh(SMALL_OUTER + SMALL_RIM, SMALL_INNER + SMALL_RIM)
	# The ring's radius is 1 (the piece is scaled to its orbit); its widths in metres
	# at ORBIT_MIN - a bigger body's ring a little bolder.
	var half := RING_WIDTH * 0.5 / ORBIT_MIN
	var rim := RING_RIM / ORBIT_MIN
	_ring = _ring_mesh(1.0 - half, 1.0 + half, DASH_SHARE)
	_ring_rim = _ring_mesh(1.0 - half - rim, 1.0 + half + rim, DASH_SHARE + 2.0 * rim * float(DASHES) / TAU)


## The health bars' kind (EnemyHealthBar._material): its shader already built.
static func _material(color: Color, priority: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = priority
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


## A flat four-pointed star in its XY plane (+Z its face), a fan round its middle.
static func _star_mesh(outer: float, inner: float) -> ArrayMesh:
	var points := PackedVector3Array()
	for i in 8:
		var angle := PI * 0.5 + TAU * float(i) / 8.0
		var r := outer if i % 2 == 0 else inner
		points.append(Vector3(cos(angle) * r, sin(angle) * r, 0.0))
	var verts := PackedVector3Array()
	for i in 8:
		verts.append(Vector3.ZERO)
		verts.append(points[i])
		verts.append(points[(i + 1) % 8])
	return _mesh_of(verts, Vector3.BACK)


## A dashed flat ring in its XZ plane between radii `inner` and `outer`: DASHES arcs,
## each `share` of its step lit.
static func _ring_mesh(inner: float, outer: float, share: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var step := TAU / float(DASHES)
	var cuts := 4
	for d in DASHES:
		var from := step * float(d) - step * share * 0.5
		for c in cuts:
			var a := from + step * share * float(c) / float(cuts)
			var b := from + step * share * float(c + 1) / float(cuts)
			var ia := Vector3(cos(a), 0.0, sin(a))
			var ib := Vector3(cos(b), 0.0, sin(b))
			verts.append_array([ia * inner, ia * outer, ib * outer, ia * inner, ib * outer, ib * inner])
	return _mesh_of(verts, Vector3.UP)


static func _mesh_of(verts: PackedVector3Array, normal: Vector3) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
