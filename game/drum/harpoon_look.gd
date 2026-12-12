## Rules §8яу.32 (task 50; the critic's 50b, the author: «сразу делай»): «Гарпун»
## seen. The shot is a hook along the aim, up to 14 m (`module/harpoon/reach`): the
## first enemy on its line is hooked and flies to the hero at 24 m/s
## (`module/harpoon/pull_speed`); a wall stops the hook. Here only its look: an
## amber cable with a steel hook on its end, seen while it pulls. The hook flies
## out at FLY_SPEED, the cable paying out after it in a slack wave that straightens
## as it goes; hooked, the cable is taut and trembles, the hook in the enemy's
## chest, wherever the pull takes it; let go, the cable goes out in RELEASE_SEC. A
## hook that hooked nobody comes back to the hand by itself and is gone. Its amber
## and its kinds of material - reach_fx.gd.
##
## game-developer's mechanics (task 50, slice 2), with
## `const HARPOON_LOOK := preload("res://drum/harpoon_look.gd")`:
##   var look := HARPOON_LOOK.fire(hero, point) as HARPOON_LOOK  # `point`: where the hook
##                                       # stops (the reach's end, a wall, the first enemy)
##   look.attach(enemy)                  # hooked: the hook goes to it and holds on
##   look.release()                      # the pull is over
## flight_sec() tells how long the hook takes to get somewhere (to time the hit by
## it, if wanted); reached() says the hook got where it flew. A hero or an enemy
## gone frees or lets go by itself.
## No class_name: preload("res://drum/harpoon_look.gd").
extends Node3D

## The hook got where it flew: the point it was fired at, or the enemy it holds.
signal reached(at: Vector3)

const REACH_FX := preload("res://drum/reach_fx.gd")
const SCRIPT_PATH := "res://drum/harpoon_look.gd"
## The hook's flight out (m/s): 14 m in 0.2 s; its way back when it hooked nobody.
const FLY_SPEED := 70.0
const BACK_SPEED := 45.0
## A hook that hooked nobody waits this long where it stopped, then comes back.
const MISS_HOLD := 0.08
## Back within this of the hand: gone.
const BACK_NEAR := 0.4
## Let go: the cable and the hook out in this.
const RELEASE_SEC := 0.15
## The cable leaves the hero's hand: this high, this far out toward the hook.
const HAND_HEIGHT := 1.1
const HAND_OUT := 0.35
## The hook holds on this high on an enemy (its chest).
const ENEMY_HEIGHT := 1.0
## The cable: its body this wide (amber, laid over the floor: the first frames'
## added pale amber washed out to a pink on the light floor), its glow this wide;
## this many points.
const CABLE_WIDTH := 0.08
const CABLE_GLOW := 0.3
const CABLE_GLOW_ALPHA := 0.4
const POINTS := 20
## Paying out: a slack wave this deep at the start, gone as the hook gets there;
## this many waves along; it runs along at WAVE_HZ.
const SLACK := 0.38
const WAVES := 2.5
const WAVE_HZ := 3.0
## Hooked: taut, trembling this much in its middle.
const TREMBLE := 0.03
## The hook: its shaft, its point, its three prongs (their length, their spread out).
## Sized to read from the fight's camera (~60 px a metre at 1600 x 900): the first
## frames' 0.42 m hook was a grey speck.
const SHAFT_LENGTH := 0.5
const SHAFT_RADIUS := 0.045
const POINT_LENGTH := 0.22
const POINT_RADIUS := 0.1
const PRONG_LENGTH := 0.32
const PRONG_WIDTH := 0.05
const PRONG_SPREAD_DEG := 38.0
## A soft amber light on the hook's point so it reads from the camera; brighter hooked.
const HOOK_FLARE := 0.7
const HOOK_FLARE_ALPHA := 0.7
const HOOK_FLARE_HOOKED := 0.95
## Hooked: sparks and a flare where it bit.
const BITE_SPARKS := 16
const BITE_SPEED := 3.5
const BITE_LIFE := 0.4
const BITE_FLARE := 0.9
const BITE_SEC := 0.15
## The flash at the hand as it fires: amber, short.
const FIRE_FLASH_ENERGY := 1.6
const FIRE_FLASH_SEC := 0.12
const FIRE_FLASH_REACH := 3.0

## Its stages: flying out, holding on, coming back (nobody hooked), going out.
const FLY := 0
const HOOKED := 1
const BACK := 2
const GONE := 3

var hero: Node3D
var target_point: Vector3 = Vector3.ZERO
var enemy: Node3D

var _stage: int = FLY
var _hook_at: Vector3 = Vector3.ZERO
var _flown: float = 0.0
var _way: float = 1.0
var _wait: float = 0.0
var _age: float = 0.0
var _fade: float = 1.0
var _cable: ImmediateMesh
var _core: StandardMaterial3D
var _glow: StandardMaterial3D
var _flare_material: StandardMaterial3D
var _hook: Node3D
var _rng := RandomNumberGenerator.new()


## Fires the hook from `hero`'s hand toward `point` (its place on the floor or in
## the air: the hook flies level at the hand's height), the look under `parent`
## (the hero's parent, the world, when null). Returns the look.
static func fire(from_hero: Node3D, point: Vector3, parent: Node = null) -> Node3D:
	var look := (load(SCRIPT_PATH) as GDScript).new() as Node3D
	look.name = "FxHarpoon"
	look.set(&"hero", from_hero)
	look.set(&"target_point", point)
	var under := parent if parent != null else from_hero.get_parent()
	under.add_child(look)
	look.call(&"_start")
	return look


## How long the hook takes to fly from `from` to `to` (the floor's distance).
static func flight_sec(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length() / FLY_SPEED


func _init() -> void:
	top_level = true
	# Drawn where it is: interpolation would smear the cable from the origin.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _start() -> void:
	global_transform = Transform3D.IDENTITY
	_rng.seed = hash([target_point.snappedf(0.01), Time.get_ticks_usec()])
	_core = REACH_FX.body(Color(REACH_FX.AMBER, 1.0))
	_glow = REACH_FX.glow(Color(REACH_FX.AMBER, CABLE_GLOW_ALPHA))
	_cable = ImmediateMesh.new()
	var cable := MeshInstance3D.new()
	cable.name = "Cable"
	cable.mesh = _cable
	cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cable)
	_hook = _make_hook()
	add_child(_hook)
	_hook_at = _place_of(hero)
	var hand := hand_point()
	_hook_at = hand
	_way = maxf(_flat(_target() - hand).length(), 0.01)
	ChamberFx.flash(get_parent(), Vector3(hand.x, hand.y - 1.2, hand.z), REACH_FX.AMBER_LIGHT, FIRE_FLASH_ENERGY, FIRE_FLASH_SEC, FIRE_FLASH_REACH)
	_draw_now()


## Hooked `who`: the hook goes on to it and holds on in its chest, the cable taut,
## till release(). A hook still flying flies on to it.
func attach(who: Node3D) -> void:
	if _stage == GONE or not is_instance_valid(who):
		return
	enemy = who
	if _stage == BACK:
		_stage = FLY
	if _stage == FLY and _hook_at.distance_to(_enemy_point()) <= 0.05:
		_bite()


## The pull is over: the cable and the hook go out in RELEASE_SEC. A hook still
## flying with nobody hooked comes back instead.
func release() -> void:
	match _stage:
		HOOKED:
			_go()
		FLY:
			if is_instance_valid(enemy):
				_go()
			else:
				_stage = BACK
		_:
			pass


func is_hooked() -> bool:
	return _stage == HOOKED


func is_flying() -> bool:
	return _stage == FLY


func is_coming_back() -> bool:
	return _stage == BACK


## Where the hook is now.
func hook_position() -> Vector3:
	return _hook_at


## The cable's leaving point: the hero's hand, HAND_OUT toward the hook.
func hand_point() -> Vector3:
	var at := _place_of(hero)
	var toward := _flat(_hook_at - at)
	if toward.length() < HAND_OUT:
		toward = _flat(target_point - at)
	var out := toward.normalized() * HAND_OUT if toward.length() > 0.01 else Vector3.ZERO
	return at + Vector3(0.0, HAND_HEIGHT, 0.0) + out


func _process(delta: float) -> void:
	if not is_instance_valid(hero):
		queue_free()
		return
	_age += delta
	match _stage:
		FLY:
			_fly(delta)
		HOOKED:
			if not is_instance_valid(enemy):
				_go()
			else:
				_hook_at = _enemy_point()
		BACK:
			_back(delta)
		GONE:
			_fade -= delta / RELEASE_SEC
			if _fade <= 0.0:
				queue_free()
				return
	_draw_now()


func _fly(delta: float) -> void:
	var goal := _target()
	var step := FLY_SPEED * delta
	var left := _hook_at.distance_to(goal)
	if left > step:
		_hook_at += (goal - _hook_at) / left * step
		_flown += step
		return
	_hook_at = goal
	_flown = _way
	if is_instance_valid(enemy):
		_bite()
		return
	if _wait <= 0.0:
		reached.emit(_hook_at)
	_wait += delta
	if _wait >= MISS_HOLD:
		_stage = BACK


func _back(delta: float) -> void:
	var hand := hand_point()
	var left := _hook_at.distance_to(hand)
	var step := BACK_SPEED * delta
	if left <= BACK_NEAR + step:
		queue_free()
		return
	_hook_at += (hand - _hook_at) / left * step


func _bite() -> void:
	_stage = HOOKED
	_hook_at = _enemy_point()
	_flown = _way
	_flare_material.albedo_color.a = HOOK_FLARE_HOOKED
	var world := get_parent()
	if world != null:
		var bite := ChamberFx._timed(world, BITE_LIFE + 0.1, "FxHarpoonBite")
		bite.global_transform = Transform3D.IDENTITY
		REACH_FX.burst(bite, _hook_at, BITE_SPARKS, BITE_SPEED, BITE_LIFE)
		REACH_FX.flare(bite, _hook_at, BITE_FLARE, REACH_FX.WHITE_HOT, BITE_SEC)
	reached.emit(_hook_at)


func _go() -> void:
	_stage = GONE
	_fade = 1.0


## Where the hook flies to: the enemy it holds, else the point it was fired at,
## level at the hand's height.
func _target() -> Vector3:
	if is_instance_valid(enemy):
		return _enemy_point()
	return Vector3(target_point.x, _place_of(hero).y + HAND_HEIGHT, target_point.z)


func _enemy_point() -> Vector3:
	return _place_of(enemy) + Vector3(0.0, ENEMY_HEIGHT, 0.0)


## A body's place as it is drawn (physics interpolation is on: its transform runs a
## step ahead of its model).
static func _place_of(body: Node3D) -> Vector3:
	if not is_instance_valid(body):
		return Vector3.ZERO
	return body.get_global_transform_interpolated().origin if body.is_inside_tree() else body.global_position


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## The cable from the hand to the hook (paying out in its slack wave, or taut and
## trembling) and the hook on its end, turned along the cable.
func _draw_now() -> void:
	var hand := hand_point()
	var points := _cable_points(hand)
	_core.albedo_color.a = _fade
	_glow.albedo_color.a = CABLE_GLOW_ALPHA * _fade
	_flare_material.albedo_color.a = (HOOK_FLARE_HOOKED if _stage == HOOKED else HOOK_FLARE_ALPHA) * _fade
	_cable.clear_surfaces()
	var viewer := get_viewport().get_camera_3d() if is_inside_tree() else null
	_ribbon(points, CABLE_GLOW, _glow, viewer)
	_ribbon(points, CABLE_WIDTH, _core, viewer)
	var along := _hook_at - (points[points.size() - 2] if points.size() > 1 else hand)
	var up := Vector3.UP if absf(along.normalized().y) < 0.98 else Vector3.RIGHT
	if along.length() > 0.001:
		_hook.global_transform = Transform3D(Basis.looking_at(along, up), _hook_at)
	else:
		_hook.global_position = _hook_at
	_hook.visible = _fade > 0.05


func _cable_points(hand: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var span := _hook_at - hand
	var side := Vector3(-span.z, 0.0, span.x).normalized() if _flat(span).length() > 0.01 else Vector3.RIGHT
	var slack := 0.0
	if _stage == FLY or _stage == BACK:
		slack = SLACK * clampf(1.0 - _flown / _way, 0.0, 1.0) if _stage == FLY else SLACK * 0.5
	var shake := TREMBLE if _stage == HOOKED else 0.0
	for i in POINTS:
		var t := float(i) / float(POINTS - 1)
		var bow := sin(t * PI)
		var at := hand.lerp(_hook_at, t)
		if slack > 0.0:
			at += side * sin(t * PI * WAVES * 2.0 - _age * TAU * WAVE_HZ) * slack * bow
			at.y -= slack * 0.6 * bow
		if shake > 0.0 and i > 0 and i < POINTS - 1:
			at += side * _rng.randf_range(-shake, shake) * bow
		points.append(at)
	return points


## A band `width` wide along `points`, turned to `viewer`, as one surface of the cable.
func _ribbon(points: PackedVector3Array, width: float, material: Material, viewer: Camera3D) -> void:
	if points.size() < 2:
		return
	_cable.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	var half := width * 0.5
	var edges: Array[Vector3] = []
	for i in points.size():
		var tangent := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var face := (viewer.global_position - points[i]) if viewer != null else Vector3.UP
		var across := tangent.cross(face)
		if across.length() < 0.0001:
			across = tangent.cross(Vector3.RIGHT)
		across = across.normalized() * half
		edges.append(points[i] - across)
		edges.append(points[i] + across)
	for i in points.size() - 1:
		var a := edges[i * 2]
		var b := edges[i * 2 + 1]
		var c := edges[i * 2 + 2]
		var d := edges[i * 2 + 3]
		for corner: Array in [[a, 0.0], [b, 1.0], [d, 1.0], [a, 0.0], [d, 1.0], [c, 0.0]]:
			_cable.surface_set_uv(Vector2(float(corner[1]), 0.5))
			_cable.surface_add_vertex(corner[0])
	_cable.surface_end()


## The hook: a steel shaft with a point and three prongs swept back, its point
## along -Z; a soft amber light on its point.
func _make_hook() -> Node3D:
	var hook := Node3D.new()
	hook.name = "Hook"
	var steel := REACH_FX.steel()
	var shaft := CylinderMesh.new()
	shaft.top_radius = SHAFT_RADIUS
	shaft.bottom_radius = SHAFT_RADIUS
	shaft.height = SHAFT_LENGTH
	shaft.radial_segments = 8
	shaft.rings = 1
	_part(hook, shaft, steel, Vector3(0.0, 0.0, SHAFT_LENGTH * 0.5), Vector3(-90.0, 0.0, 0.0), "Shaft")
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = POINT_RADIUS
	tip.height = POINT_LENGTH
	tip.radial_segments = 8
	tip.rings = 1
	_part(hook, tip, steel, Vector3(0.0, 0.0, -POINT_LENGTH * 0.5), Vector3(-90.0, 0.0, 0.0), "Point")
	var prong := BoxMesh.new()
	prong.size = Vector3(PRONG_WIDTH, PRONG_WIDTH, PRONG_LENGTH)
	for index in 3:
		var turn := Node3D.new()
		turn.rotation.z = TAU * float(index) / 3.0
		hook.add_child(turn)
		var bent := MeshInstance3D.new()
		bent.name = "Prong%d" % index
		bent.mesh = prong
		bent.material_override = steel
		bent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# From just behind the point, swept back and out.
		bent.rotation_degrees = Vector3(-PRONG_SPREAD_DEG, 0.0, 0.0)
		bent.position = Vector3(0.0, sin(deg_to_rad(PRONG_SPREAD_DEG)) * PRONG_LENGTH * 0.5, PRONG_LENGTH * 0.5 * cos(deg_to_rad(PRONG_SPREAD_DEG)))
		turn.add_child(bent)
	var quad := QuadMesh.new()
	quad.size = Vector2(HOOK_FLARE, HOOK_FLARE)
	_flare_material = REACH_FX.flare_material(Color(REACH_FX.AMBER, HOOK_FLARE_ALPHA))
	var light := MeshInstance3D.new()
	light.name = "Flare"
	light.mesh = quad
	light.material_override = _flare_material
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position = Vector3(0.0, 0.0, -POINT_LENGTH * 0.4)
	hook.add_child(light)
	return hook


static func _part(hook: Node3D, mesh: Mesh, material: Material, at: Vector3, turn_deg: Vector3, part_name: String) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	part.rotation_degrees = turn_deg
	hook.add_child(part)
