## Rules §8яо.3 [АВТОР] (task 38.3, the author's question 7: «T2 — три колючки»):
## the sign of «Колючка»'s answer, the critic's sketch T2. As a striker takes its
## share back, three thorns of the hero's teal shoot from his chest to it and
## through it (the middle one's tip PAST its body's far side - in a fight they
## hit from under a metre, and a tip inside the body was lost in it; the two
## aside SIDE_SHARE as long), grown in GROW_SEC, faded in FADE_SEC; a short teal
## light on the striker.
##
## Engineering §7 (a material made in a fight compiles its shader): nothing is
## made at a blow. SETS sets of three thorns and a light are laid once under the
## hero's effects (lay()); their materials and the thorn's mesh are kept for the
## game, compiled as they are made (get_rid); warm() draws them a few frames,
## clear, as a room starts with the augment in the drum. A blow takes the set
## shown longest ago (shoot()). The hero's effect: his time, x1 under the slow world.
extends Node3D

const NAME := &"ThornsLook"
const SETS := 4
## Each thorn's turn off the line hero - striker (radians), the middle one first.
const TURNS: Array[float] = [0.0, -0.22, 0.22]
## The thorns aside: this share of the middle one's length.
const SIDE_SHARE := 0.8
## A thorn starts this far out of the hero's centre; the middle one's tip this far past the striker's body.
const FROM := 0.3
const PAST := 0.35
const SHORTEST := 0.6
const CHEST := 1.1
## The thorn's base: thick enough to read from the fight's camera (0.05 m was two pixels at 1600x900).
const RADIUS := 0.08
## Grown from START_SCALE of their length in GROW_SEC, then faded out in FADE_SEC.
const START_SCALE := 0.25
const GROW_SEC := 0.06
const FADE_SEC := 0.2
const COLOR := Palette.HERO
const LIGHT_ENERGY := 2.5
const LIGHT_SEC := 0.15
const LIGHT_REACH := 2.5
const LIGHT_HEIGHT := 1.2
## Frames warm() keeps the thorns drawn, clear.
const WARM_FRAMES := 2

## The sets' materials (one a set: each fades on its own) and the thorn's mesh, for the game.
static var _materials: Array[StandardMaterial3D] = []
static var _cone: CylinderMesh

## Per set: its holder (at the hero's chest, turned to the striker), its thorns, its light.
var _holders: Array[Node3D] = []
var _thorns: Array[Array] = []
var _lights: Array[OmniLight3D] = []
## Seconds since each set was shot (INF: idle).
var _ages: Array[float] = []
var _warm_left: int = 0
var _shots: int = 0


## The sign under `parent` (the hero's effects), laid once: the one there if any.
static func lay(parent: Node) -> Node3D:
	var found := parent.get_node_or_null(NodePath(NAME)) as Node3D
	if found != null:
		return found
	var look := (load("res://drum/thorns_look.gd") as GDScript).new() as Node3D
	look.name = NAME
	parent.add_child(look)
	return look


## The sets' materials and the thorn's mesh, made once a game; each shader compiled now.
static func kept() -> Array[StandardMaterial3D]:
	if _materials.is_empty():
		for _set in SETS:
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			# Over the bodies: the thorns go through the striker.
			material.no_depth_test = true
			material.albedo_color = Color(COLOR, 0.0)
			var _shader := material.get_rid()
			_materials.append(material)
		_cone = CylinderMesh.new()
		_cone.top_radius = 0.0
		_cone.bottom_radius = RADIUS
		_cone.height = 1.0
		_cone.radial_segments = 6
		_cone.rings = 1
	return _materials


func _init() -> void:
	top_level = true
	# Shot in place: interpolation would smear a set from where it was last.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var materials := kept()
	for index in SETS:
		var holder := Node3D.new()
		holder.name = "Set%d" % index
		holder.visible = false
		add_child(holder)
		var row: Array[MeshInstance3D] = []
		for turn in TURNS:
			var pivot := Node3D.new()
			pivot.rotation.y = turn
			holder.add_child(pivot)
			var thorn := MeshInstance3D.new()
			thorn.mesh = _cone
			thorn.material_override = materials[index]
			thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The cone's tip (its top) along -Z, out of the hero.
			thorn.rotation_degrees.x = -90.0
			pivot.add_child(thorn)
			row.append(thorn)
		_holders.append(holder)
		_thorns.append(row)
		var light := OmniLight3D.new()
		light.light_color = COLOR
		light.omni_range = LIGHT_REACH
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		_lights.append(light)
		_ages.append(INF)
	set_process(false)


## The sets drawn WARM_FRAMES frames at the hero's chest, clear (their pipelines
## made before the first blow); the lights stay off. A set shot meanwhile shows.
func warm(hero: Node3D) -> void:
	if not is_inside_tree() or not is_instance_valid(hero):
		return
	for index in SETS:
		if _ages[index] < INF:
			continue
		_place(index, hero.global_position, hero.global_position + Vector3.FORWARD, 0.0)
		_materials[index].albedo_color.a = 0.0
		_holders[index].visible = true
	_warm_left = WARM_FRAMES
	set_process(true)


## «Колючка» answered a blow: thorns from the hero at `from` through the striker
## at `to`, its body `through` in radius.
func shoot(from: Vector3, to: Vector3, through: float = 0.0) -> void:
	if not is_inside_tree():
		return
	var index := _oldest()
	_place(index, from, to, through)
	_ages[index] = 0.0
	_shots += 1
	_materials[index].albedo_color.a = 1.0
	_holders[index].scale = Vector3.ONE * START_SCALE
	_holders[index].visible = true
	var light := _lights[index]
	light.global_position = Vector3(to.x, to.y + LIGHT_HEIGHT, to.z)
	light.light_energy = LIGHT_ENERGY
	light.visible = true
	set_process(true)


## What the sign shows now, for tests: per set {shown, alpha, light, ends} (`ends`: the thorns' tips).
func shown() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index in SETS:
		var ends: Array[Vector3] = []
		for thorn: MeshInstance3D in _thorns[index]:
			ends.append(thorn.to_global(Vector3(0.0, 0.5, 0.0)))
		out.append({
			"shown": _holders[index].visible, "alpha": _materials[index].albedo_color.a,
			"light": _lights[index].visible, "ends": ends, "material": _materials[index],
			"color": _materials[index].albedo_color, "from": _holders[index].global_position,
		})
	return out


## Blows answered so far (each took a set).
func shots() -> int:
	return _shots


func _process(delta: float) -> void:
	var busy := false
	for index in SETS:
		if _ages[index] == INF:
			continue
		_ages[index] += delta
		var age := _ages[index]
		var holder := _holders[index]
		holder.scale = Vector3.ONE * lerpf(START_SCALE, 1.0, clampf(age / GROW_SEC, 0.0, 1.0))
		_materials[index].albedo_color.a = 1.0 - clampf((age - GROW_SEC) / FADE_SEC, 0.0, 1.0)
		_lights[index].light_energy = LIGHT_ENERGY * maxf(1.0 - age / LIGHT_SEC, 0.0)
		if age >= LIGHT_SEC:
			_lights[index].visible = false
		if age >= GROW_SEC + FADE_SEC:
			_ages[index] = INF
			holder.visible = false
			_materials[index].albedo_color.a = 0.0
		else:
			busy = true
	if _warm_left > 0:
		_warm_left -= 1
		if _warm_left == 0:
			for index in SETS:
				if _ages[index] == INF:
					_holders[index].visible = false
		busy = true
	set_process(busy)


## Set `index` at the hero's chest, turned to `to`; its thorns long enough to go
## through a body of `through` radius there.
func _place(index: int, from: Vector3, to: Vector3, through: float) -> void:
	var gap := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var holder := _holders[index]
	holder.global_position = Vector3(from.x, from.y + CHEST, from.z)
	holder.rotation = Vector3(0.0, atan2(-gap.x, -gap.z), 0.0)
	holder.scale = Vector3.ONE
	var length := maxf(gap.length() + maxf(through, 0.0) + PAST - FROM, SHORTEST)
	var row: Array = _thorns[index]
	for at in row.size():
		var thorn: MeshInstance3D = row[at]
		var long := length * (1.0 if at == 0 else SIDE_SHARE)
		thorn.scale = Vector3(1.0, long, 1.0)
		thorn.position = Vector3(0.0, 0.0, -(FROM + long * 0.5))


## The set shown longest ago (an idle one first).
func _oldest() -> int:
	var best := 0
	for index in SETS:
		if _ages[index] > _ages[best]:
			best = index
	return best
