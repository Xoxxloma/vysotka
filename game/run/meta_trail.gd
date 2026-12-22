## «Шлейф» (rules §8м.4, task 18, the engineer's lasting purchase): every dash
## lays a strip of interference along its way on the floor - teal, the hero's
## own trace (§8г.15), as «Стриж»'s lane - `meta/trail/width` wide; it lives
## `meta/trail/life` from the dash's end and fades. An enemy touching a live
## strip walks `meta/trail/slow` as fast for `meta/trail/sec` (Enemy.slow, the
## slow of «Конспект»); a touch does not renew it, and for `meta/trail/immune`
## after it ends no strip takes him again; the boss and the elites never (the
## critic's review, f8c3991). Each charge of the dash its own strip; the blow
## out of a dash is as it was.
##
## The knobs are MetaPerks' (F1 «Мета»); the purchase acts while
## MetaPerks.steps_acting(&"trail") > 0 - checked as each dash begins.
## RunDirector keeps one in a run (setup); game time only, it stands in a pause.
class_name MetaTrail
extends Node3D

const GROUP := &"meta_trail"
const ID := &"trail"
## The strip on the floor: its height, as ModuleEffects' traces.
const HEIGHT := 0.05
const ALPHA := 0.6
## The share of its life it shows at full strength, then fades out.
const HOLD_SHARE := 0.5
## Shorter than this a dash leaves a strip of this length (a dash into a wall).
const MIN_LENGTH := 0.3
## The interference: bands across the strip every this many metres, its edges
## soft; it flickers a little (FLICKER of its strength, FLICKER_HZ).
const BAND_STEP := 0.28
const FLICKER := 0.18
const FLICKER_HZ := 11.0
## The texture's size: across the strip, along one band.
const TEXTURE_SIZE := Vector2i(32, 8)

## One texture of the bands for every strip (built at the first).
static var _bands: ImageTexture


## The strip's look: bright in the middle, soft to its edges; a band and a gap
## along it, the gap dimmer - scanlines of interference.
static func bands() -> ImageTexture:
	if _bands != null:
		return _bands
	var image := Image.create(TEXTURE_SIZE.x, TEXTURE_SIZE.y, false, Image.FORMAT_RGBA8)
	for x in TEXTURE_SIZE.x:
		var across := absf((x + 0.5) / TEXTURE_SIZE.x * 2.0 - 1.0)
		var edge := 1.0 - smoothstep(0.55, 1.0, across)
		for y in TEXTURE_SIZE.y:
			var band := 1.0 if y * 2 < TEXTURE_SIZE.y else 0.4
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, edge * band))
	_bands = ImageTexture.create_from_image(image)
	return _bands


## A strip of one dash: from its start to where the hero is (still growing) or
## came out (laid), `width` wide.
class Strip:
	extends MeshInstance3D

	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var width: float = 1.0
	## Growing: the dash is still on, the life has not begun.
	var growing: bool = true
	var life: float = 1.0
	var left: float = 1.0
	var _material: StandardMaterial3D

	func _init() -> void:
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.0, 1.0)
		mesh = plane
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.albedo_color = Color(Palette.HERO, ALPHA)
		_material.albedo_texture = MetaTrail.bands()
		_material.texture_repeat = true
		material_override = _material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true
		# Laid in place: interpolation would smear it from the origin.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	## The strip from `from` to `p_to`, on the floor.
	func stretch(p_to: Vector3) -> void:
		to = Vector3(p_to.x, from.y, p_to.z)
		var along := to - from
		var length := maxf(along.length(), MIN_LENGTH)
		var direction := along.normalized() if along.length() > 0.01 else Vector3.FORWARD
		var basis := Basis.looking_at(direction, Vector3.UP).scaled_local(Vector3(width, 1.0, length))
		var middle := (from + to) * 0.5 if along.length() >= MIN_LENGTH else from + direction * MIN_LENGTH * 0.5
		global_transform = Transform3D(basis, middle + Vector3(0.0, HEIGHT, 0.0))
		# The bands keep their step in metres whatever the length.
		_material.uv1_scale = Vector3(1.0, length / BAND_STEP, 1.0)

	## True when a body of `radius` standing at `point` touches the strip.
	func touches(point: Vector3, radius: float) -> bool:
		var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
		var length := maxf(along.length(), MIN_LENGTH)
		var direction := along.normalized() if along.length() > 0.01 else Vector3.FORWARD
		var offset := Vector3(point.x - from.x, 0.0, point.z - from.z)
		var at := offset.dot(direction)
		if at < -radius or at > length + radius:
			return false
		var side := Vector3(-direction.z, 0.0, direction.x)
		return absf(offset.dot(side)) <= width * 0.5 + radius

	## Moves its life on by `delta` (`clock` the trail's time, for the flicker);
	## true when it is over.
	func advance(delta: float, clock: float = 0.0) -> bool:
		var fade := 0.0
		if not growing:
			left -= delta
			if left <= 0.0:
				return true
			var gone := 1.0 - left / maxf(life, 0.001)
			fade = clampf((gone - HOLD_SHARE) / maxf(1.0 - HOLD_SHARE, 0.001), 0.0, 1.0)
		var flicker := 1.0 - FLICKER * (0.5 + 0.5 * sin(clock * TAU * FLICKER_HZ + from.x * 3.0))
		_material.albedo_color.a = ALPHA * (1.0 - fade) * flicker
		return false

	## Its strength now (the alpha of its colour; for tests).
	func strength() -> float:
		return _material.albedo_color.a


var _player: Node3D
var _strips: Array[Strip] = []
## The strip of the dash on now, null with none.
var _growing: Strip
## Game seconds, moved by advance().
var _clock: float = 0.0
## Enemy instance id -> the clock from which a strip may slow him again (the
## slow's end plus `meta/trail/immune`).
var _free_at: Dictionary[int, float] = {}


func _ready() -> void:
	name = "MetaTrail"
	add_to_group(GROUP)
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.tier_room_started.connect(_on_room_started)


func _physics_process(delta: float) -> void:
	advance(delta)


## The hero whose dashes lay the strips.
func setup(player: Node3D) -> void:
	_player = player


## A run or a room begins: no strips, no one immune.
func reset() -> void:
	for strip in _strips:
		if is_instance_valid(strip):
			strip.queue_free()
	_strips.clear()
	_growing = null
	_free_at.clear()


## True while the purchase acts this run.
static func acting() -> bool:
	return MetaPerks.steps_acting(ID) > 0


## The strips on the floor now, the growing one too (for tests).
func strips() -> Array[Strip]:
	var out: Array[Strip] = []
	for strip in _strips:
		if is_instance_valid(strip):
			out.append(strip)
	return out


## Seconds till a strip may slow `enemy` again (his slow's end plus
## `meta/trail/immune`); 0 when one may now.
func free_in(enemy: Node) -> float:
	if enemy == null:
		return 0.0
	return maxf(_free_at.get(enemy.get_instance_id(), -INF) - _clock, 0.0)


## Moves the strips on by `delta` seconds of the game and slows who touches them.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	if _growing != null:
		if is_instance_valid(_player) and _player.has_method(&"is_dashing") and not _player.call(&"is_dashing"):
			# The dash ended without its signal (a stun, a hit, a pit): laid where he is.
			_lay()
		elif is_instance_valid(_player):
			_growing.stretch(_player.global_position)
	var gone: Array[Strip] = []
	for strip in _strips:
		if not is_instance_valid(strip) or strip.advance(delta, _clock):
			gone.append(strip)
	for strip in gone:
		_strips.erase(strip)
		if is_instance_valid(strip):
			strip.queue_free()
	if not _strips.is_empty():
		_slow_touching()


## True when `enemy` may be slowed by a strip at all: not the boss, not an elite.
static func slows(enemy: Enemy) -> bool:
	return enemy != null and not enemy is Boss and not enemy.is_elite


func _slow_touching() -> void:
	if not is_inside_tree():
		return
	var seconds := MetaPerks.tuned(&"meta/trail/sec")
	var scale := MetaPerks.tuned(&"meta/trail/slow")
	var immune := MetaPerks.tuned(&"meta/trail/immune")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health == null or enemy.health.is_dead():
			continue
		if not slows(enemy):
			continue
		var id := enemy.get_instance_id()
		if _clock < _free_at.get(id, -INF):
			continue
		for strip in _strips:
			if is_instance_valid(strip) and strip.touches(enemy.global_position, enemy.body_radius):
				enemy.slow(seconds, scale)
				_free_at[id] = _clock + seconds + immune
				break


func _on_dashed() -> void:
	if not acting() or not is_instance_valid(_player) or not is_inside_tree():
		return
	if _growing != null:
		_lay()
	var strip := Strip.new()
	strip.name = "Strip"
	strip.width = maxf(MetaPerks.tuned(&"meta/trail/width"), 0.05)
	strip.from = Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	add_child(strip)
	strip.stretch(_player.global_position)
	_strips.append(strip)
	_growing = strip


func _on_dash_ended() -> void:
	if _growing != null:
		_lay()


## The growing strip laid where the hero came out; its life begins.
func _lay() -> void:
	if is_instance_valid(_growing):
		if is_instance_valid(_player):
			_growing.stretch(_player.global_position)
		_growing.growing = false
		_growing.life = maxf(MetaPerks.tuned(&"meta/trail/life"), 0.01)
		_growing.left = _growing.life
	_growing = null


func _on_room_started(_info: Dictionary) -> void:
	reset()
