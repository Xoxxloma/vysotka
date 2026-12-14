## Rules §8яф.14 (task 56) with task 58 (the author after build task-55: «цепи которая
## связывает врагов не видно вообще», of the rule «по механике ок»): «Сцепка» seen.
## - Links: one between each coupled one and the next (Trophies.coupled(), the oldest
##   first; none for one alone) - MeshInstance3D «Coupling<n>» under the hero's
##   effects, a quad drawn as a chain of links by fx/coupling_chain.gdshader at
##   LINK_HEIGHT, turned to the camera about its own line: grey steel, a cold white
##   sheen down its middle, a dark ink round it - the ink reads on a light floor,
##   the sheen on a dark one; a glint running along it.
## - Cuffs: a ring of the same links on the floor round every coupled one (one alone
##   too: he sees whom his dash caught), drawn over the share of its time left
##   (Trophies.coupled_left / `trophy/coupling/sec`), turning.
## - The share (Trophies.shared): every one that took a part flares white - its cuff
##   and the links at it - for SURGE_SEC, a few white sparks off its body.
## Steel and cold white only: no teal (the hero's), no red (the enemies'), no violet.
## Placed every drawn frame by the bodies' interpolated places (the hero's effects
## step at the physics' rate); the links and cuffs are made and freed by Trophies'
## step (sync()). The materials are two, kept for the game, one shader (warm()).
## No class_name: preload("res://drum/coupling_look.gd").
extends Node

const SHADER := preload("res://drum/fx/coupling_chain.gdshader")
const LINK_PREFIX := "Coupling"
const CUFF_PREFIX := "ChainCuff"
## The links' height over the floor (m): below a body's waist (task 58, the author
## on the sheet: «цепь очень большая - ее уменьшить бы процентов на 25-30»: all of
## the chain about 28 % smaller - 0.9 -> 0.65).
const LINK_HEIGHT := 0.65
## A cuff: its plane just over the floor; its ring this far out of the body (m) -
## the ring's middle 0.72 of what it was round a body of 0.4 (0.72 -> 0.52).
const CUFF_Y := 0.05
const CUFF_OUT := 0.12
## Its colours (set on both materials; the shader's defaults the same): lit grey
## steel, the cold white sheen down its middle, the dark ink round it.
const STEEL := Color(0.66, 0.68, 0.72)
const SHEEN := Color(0.93, 0.95, 1.0)
const INK := Color(0.035, 0.04, 0.055)
## A link's width across, its steel line in it, one link's length (m): thick enough
## to read from the camera (the old box was 0.16 and read near invisible; the
## Brigade's links 0.22); 0.42 / 0.07 / 0.3 made about 28 % smaller by the author's
## word (the dark ink round the steel as it was).
const WIDTH := 0.3
const STROKE := 0.05
const PITCH := 0.22
## The flare of a share (s); its sparks.
const SURGE_SEC := 0.35
const SPARKS := 7
const SPARK_HEIGHT := 1.0

## The coupled ones as Trophies said them last: their instance ids in order, their
## time's share left; the flare per id.
var _ids: Array[int] = []
var _lefts: Dictionary[int, float] = {}
var _surge: Dictionary[int, float] = {}
var _links: Array[MeshInstance3D] = []
var _cuffs: Dictionary[int, MeshInstance3D] = {}
var _holder: Node

static var _link_material: ShaderMaterial
static var _cuff_material: ShaderMaterial
static var _warmed: bool = false


func _ready() -> void:
	name = "ChainLook"


## The links' material (kept for the game: the shader stays compiled).
static func link_material() -> ShaderMaterial:
	if _link_material == null:
		_link_material = _material(false)
	return _link_material


## The cuffs' material (the same shader, ring on).
static func cuff_material() -> ShaderMaterial:
	if _cuff_material == null:
		_cuff_material = _material(true)
	return _cuff_material


static func _material(ring: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"ring", ring)
	material.set_shader_parameter(&"steel", STEEL)
	material.set_shader_parameter(&"sheen", SHEEN)
	material.set_shader_parameter(&"ink_color", INK)
	material.set_shader_parameter(&"width", WIDTH)
	material.set_shader_parameter(&"stroke", STROKE)
	material.set_shader_parameter(&"pitch", PITCH)
	return material


## Trophies' step: `ends` coupled now (the oldest first), `lefts` the share of each
## one's time left (0..1); the links and cuffs made or freed to match, under `holder`.
func sync(ends: Array[Node3D], lefts: Array[float], holder: Node) -> void:
	_holder = holder
	_ids.clear()
	_lefts.clear()
	for index in ends.size():
		var id := ends[index].get_instance_id()
		_ids.append(id)
		_lefts[id] = lefts[index] if index < lefts.size() else 1.0
	var wanted := maxi(ends.size() - 1, 0)
	while _links.size() > wanted:
		var spare: MeshInstance3D = _links.pop_back()
		if is_instance_valid(spare):
			spare.queue_free()
	while _links.size() < wanted and _can_hold():
		_links.append(_link(_links.size() + 1))
	for id: int in _cuffs.keys():
		if not _lefts.has(id):
			if is_instance_valid(_cuffs[id]):
				_cuffs[id].queue_free()
			_cuffs.erase(id)
			_surge.erase(id)
	for index in ends.size():
		if not _cuffs.has(_ids[index]) and _can_hold():
			_cuffs[_ids[index]] = _cuff(ends[index])
	_place()


## A blow was shared onto `to`: each flares.
func flare(to: Array[Node3D]) -> void:
	for enemy in to:
		if not is_instance_valid(enemy):
			continue
		_surge[enemy.get_instance_id()] = SURGE_SEC
		if is_instance_valid(_holder) and enemy.is_inside_tree():
			ChamberFx.sparks_burst(_holder, Enemy.flat(_at(enemy)) + Vector3.UP * SPARK_HEIGHT, SPARKS, 3.2, 0.3)


## Nothing coupled: all gone.
func clear() -> void:
	sync([] as Array[Node3D], [] as Array[float], _holder)


## The links seen now.
func links() -> Array[MeshInstance3D]:
	return _links.filter(func(link: MeshInstance3D) -> bool: return is_instance_valid(link))


## The cuff on `enemy` (null none).
func cuff_of(enemy: Node3D) -> MeshInstance3D:
	var cuff: MeshInstance3D = _cuffs.get(enemy.get_instance_id()) if is_instance_valid(enemy) else null
	return cuff if is_instance_valid(cuff) else null


## 1..0 while `enemy` flares from a share; 0 at rest.
func surge_of(enemy: Node3D) -> float:
	return float(_surge.get(enemy.get_instance_id(), 0.0)) / SURGE_SEC if is_instance_valid(enemy) else 0.0


func _process(delta: float) -> void:
	for id: int in _surge.keys():
		_surge[id] = maxf(float(_surge[id]) - delta, 0.0)
	_place()


func _exit_tree() -> void:
	for link in _links:
		if is_instance_valid(link):
			link.queue_free()
	_links.clear()
	for id: int in _cuffs:
		if is_instance_valid(_cuffs[id]):
			_cuffs[id].queue_free()
	_cuffs.clear()


func _can_hold() -> bool:
	return is_instance_valid(_holder) and _holder.is_inside_tree()


## Where `enemy` is drawn now (its interpolated place).
static func _at(enemy: Node3D) -> Vector3:
	return enemy.get_global_transform_interpolated().origin if enemy.is_inside_tree() else enemy.global_position


func _place() -> void:
	var ends: Array[Node3D] = []
	for id in _ids:
		var enemy := instance_from_id(id) as Node3D
		ends.append(enemy if is_instance_valid(enemy) and enemy.is_inside_tree() else null)
	for index in _links.size():
		var link := _links[index]
		if not is_instance_valid(link) or index + 1 >= ends.size() or ends[index] == null or ends[index + 1] == null:
			continue
		var from := Enemy.flat(_at(ends[index])) + Vector3.UP * LINK_HEIGHT
		var to := Enemy.flat(_at(ends[index + 1])) + Vector3.UP * LINK_HEIGHT
		var length := maxf(from.distance_to(to), 0.05)
		var way := to - from if from.distance_to(to) > 0.05 else Vector3.FORWARD
		link.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(1.0, 1.0, length)), (from + to) * 0.5)
		var flare := maxf(surge_of(ends[index]), surge_of(ends[index + 1]))
		link.set_instance_shader_parameter(&"surge", flare)
	for index in ends.size():
		var enemy := ends[index]
		var cuff: MeshInstance3D = _cuffs.get(_ids[index])
		if enemy == null or not is_instance_valid(cuff):
			continue
		var at := Enemy.flat(_at(enemy))
		cuff.global_position = Vector3(at.x, CUFF_Y, at.z)
		cuff.set_instance_shader_parameter(&"left", float(_lefts.get(_ids[index], 1.0)))
		cuff.set_instance_shader_parameter(&"surge", surge_of(enemy))


## A link: a unit quad (its length the Z scale) the shader turns into links.
func _link(number: int) -> MeshInstance3D:
	var link := MeshInstance3D.new()
	link.name = "%s%d" % [LINK_PREFIX, number]
	link.mesh = _link_mesh()
	link.material_override = link_material()
	link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	link.top_level = true
	link.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Its quad is bent to the camera in the shader: the box it is seen in, wide.
	link.custom_aabb = AABB(Vector3(-1.0, -1.0, -0.6), Vector3(2.0, 2.0, 1.2))
	_holder.add_child(link)
	return link


static func _link_mesh() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	return quad


## A cuff round `enemy`: a plane on the floor, the ring of links `CUFF_OUT` out of its body.
func _cuff(enemy: Node3D) -> MeshInstance3D:
	var body := (enemy as Enemy).body_radius if enemy is Enemy else 0.4
	var cuff := _cuff_mesh(body + CUFF_OUT)
	cuff.name = "%s%d" % [CUFF_PREFIX, enemy.get_instance_id()]
	_holder.add_child(cuff)
	return cuff


static func _cuff_mesh(radius: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var cuff := MeshInstance3D.new()
	cuff.mesh = plane
	cuff.material_override = cuff_material()
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cuff.top_level = true
	cuff.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var span := (radius + 0.3) * 2.0
	cuff.scale = Vector3(span, 1.0, span)
	cuff.set_instance_shader_parameter(&"radius", radius)
	return cuff


## Engineering §7 (task 58): the chain's shader drawn once a game, under the floor
## at `at` under `parent` (a fighting room's build: RunDirector's warm-up) - the
## first dash through an enemy no long frame.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = "ChainWarmup"
	holder.top_level = true
	parent.add_child(holder)
	holder.global_position = at + Vector3(0.0, -4.0, 0.0)
	var link := MeshInstance3D.new()
	link.mesh = _link_mesh()
	link.material_override = link_material()
	link.custom_aabb = AABB(Vector3(-1.0, -1.0, -0.6), Vector3(2.0, 2.0, 1.2))
	holder.add_child(link)
	link.set_instance_shader_parameter(&"surge", 0.0)
	var cuff := _cuff_mesh(0.7)
	holder.add_child(cuff)
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(holder.queue_free)
