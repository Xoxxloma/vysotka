## The card index's pictures: a met card shows its model's concept (CONCEPTS, tools/art/enemy_cards.py; the
## concepts read better than the models), else the enemy rendered from its scene in its own SubViewport, three
## quarters from above, made once a game; none headless. The body never lives (warm-up meta, no processing).
class_name EnemyPortraits
extends RefCounted

const SIZE := Vector2i(288, 288)
## The cards whose scene is not res://enemies/<role>.tscn: the stranger (the hero
## himself), the elite (an elite brute), the phantom (a creep's), the Brigade (its
## foreman: one of the workers on its chain).
const SCENES: Dictionary[StringName, String] = {
	&"hero": "res://player/player.tscn",
	&"elite": "res://enemies/brute.tscn",
	&"phantom": "res://enemies/phantom_creep.tscn",
	&"brigade": "res://enemies/brigade_worker.tscn",
}
const ENEMIES_DIR := "res://enemies/%s.tscn"
const CONCEPTS := "res://art/enemy_cards/%s.png"
## Drawn at another's scale (its camera as far as that one's ended), centred by its own pixels: the elite at
## the brute's, bigger by its own size.
const SCALE_OF: Dictionary[StringName, StringName] = {&"elite": &"brute"}
## Their card's plate rimmed the danger's red (Palette.DANGER): gold is the allies' (art bible §2), the elite
## is more red.
const RED_RIM: Array[StringName] = [&"elite"]
## Not turned round to the camera: the core faces the room from its wall already.
const FACING_CAMERA: Array[StringName] = [&"house_core"]
const ELITE := &"elite"
const YAW_DEG := 32.0
const PITCH_DEG := 28.0
const FOV := 30.0
## The body's box fills this share of the picture's height.
const FILL := 0.84
const POSE_SEC := 0.4
const LIGHT_ROTATION := Vector3(-48.0, 38.0, 0.0)
const LIGHT_ENERGY := 1.25
const AMBIENT := Color(0.42, 0.46, 0.54)
const AMBIENT_ENERGY := 0.55
## Frames for the body's look to build its model and the first draw.
const SETTLE_FRAMES := 3
## The framing's passes: drawn, its drawn pixels' box found, the camera moved to
## fill FILL of the picture with them, centred (a skinned mesh's box is its rest
## pose's, not the pose it stands in).
const FRAME_PASSES := 4
## A pass that finds the figure cut by the picture's edge steps this far back at least.
const CUT_STEP := 0.6
## Not the figure: its words over it (the Trio's), its spot (a decal), the hero's
## aim (his nose and floor arrow) and his ring.
const HIDDEN_CLASSES: Array[String] = ["Label3D", "Decal", "GPUParticles3D", "CPUParticles3D"]
const HIDDEN_NAMES: Array[String] = ["AimPivot", HeroLook.RING_NAME]

static var _cache: Dictionary[StringName, Texture2D] = {}
static var _waiting: Dictionary[StringName, Array] = {}
## The camera's distance each picture ended at (SCALE_OF reads it).
static var _distances: Dictionary[StringName, float] = {}


## The scene a card's picture is made of ("" none).
static func scene_path(role: StringName) -> String:
	var path: String = SCENES.get(role, ENEMIES_DIR % role)
	return path if ResourceLoader.exists(path) else ""


## True: `role`'s card plate rimmed red (RED_RIM).
static func red_rim(role: StringName) -> bool:
	return RED_RIM.has(role)


## The picture made for `role` (null: not yet, or none).
static func cached(role: StringName) -> Texture2D:
	return _cache.get(role)


## The concept a met card of `role` shows (null: none, its render shown).
static func concept(role: StringName) -> Texture2D:
	var path := CONCEPTS % role
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Calls `done` with `role`'s picture - for a card `met`, its concept at once when it
## has one; else its render: at once when it was made, else once it is (rendered
## under `host`), with null when there is none (headless, no scene).
static func request(role: StringName, host: Node, done: Callable, met: bool = false) -> void:
	var drawn := concept(role) if met else null
	if drawn != null:
		done.call(drawn)
		return
	if _cache.has(role):
		done.call(_cache[role])
		return
	if DisplayServer.get_name() == "headless" or host == null or not host.is_inside_tree() or scene_path(role).is_empty():
		done.call(null)
		return
	if _waiting.has(role):
		_waiting[role].append(done)
		return
	_waiting[role] = [done]
	_render(role, host)


static func _render(role: StringName, host: Node) -> void:
	var scale_of: StringName = SCALE_OF.get(role, &"")
	if not await _scale_ready(scale_of, host):
		_finish(role, null)
		return
	var viewport := _stage(role, host)
	var body := _figure(role)
	viewport.add_child(body)
	EnemyWarmup._leave_groups(body)
	var tree := host.get_tree()
	for i in SETTLE_FRAMES:
		await tree.process_frame
		if not is_instance_valid(viewport):
			_finish(role, null)
			return
	_hide_extras(body)
	_pose(body)
	var camera := _aim(viewport, body, scale_of)
	var image: Image = await _shoot(viewport, camera, _distances.has(scale_of))
	if not is_instance_valid(viewport):
		_finish(role, null)
		return
	_distances[role] = _distance(camera)
	var picture: Texture2D = null
	if image != null:
		picture = ImageTexture.create_from_image(image.duplicate() as Image)
	viewport.queue_free()
	_finish(role, picture)


## At another's scale (`scale_of`): that one's picture made first (its camera's distance). False: `host`
## left the tree before.
static func _scale_ready(scale_of: StringName, host: Node) -> bool:
	if scale_of.is_empty() or _distances.has(scale_of):
		return true
	var done := [false]
	request(scale_of, host, func(_picture: Texture2D) -> void: done[0] = true)
	while not done[0]:
		if not is_instance_valid(host) or not host.is_inside_tree():
			return false
		await host.get_tree().process_frame
	return true


## `role`'s picture's own world under `host`: its SubViewport, clear, with its ambient and its key light.
static func _stage(role: StringName, host: Node) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.name = "Portrait_%s" % role
	viewport.size = SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT
	environment.ambient_light_energy = AMBIENT_ENERGY
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = LIGHT_ROTATION
	light.light_energy = LIGHT_ENERGY
	viewport.add_child(light)
	return viewport


## `role`'s body from its scene, never living: an elite as the game makes one (before it enters the
## tree: its size); a figure looks along -Z, turned round to face the camera, lit as in a room.
static func _figure(role: StringName) -> Node3D:
	var body := (load(scene_path(role)) as PackedScene).instantiate() as Node3D
	if body is Actor:
		(body as Actor).warmup = true
	body.process_mode = Node.PROCESS_MODE_DISABLED
	if role == ELITE and body is Enemy:
		(body as Enemy).make_elite()
	if not FACING_CAMERA.has(role):
		body.rotation.y = PI
	return body


## The picture's camera in `viewport` framed on `body`; at `scale_of`'s distance when that one was drawn.
static func _aim(viewport: SubViewport, body: Node3D, scale_of: StringName) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = FOV
	viewport.add_child(camera)
	_frame(camera, _bounds(body))
	if _distances.has(scale_of):
		var back := camera.global_basis.z
		var target := camera.global_position - back * _distance(camera)
		camera.global_position = target + back * _distances[scale_of]
		camera.set_meta(&"distance", _distances[scale_of])
	camera.make_current()
	return camera


## The picture drawn and reframed FRAME_PASSES times (zoomed too without `fixed_scale`), its last
## drawing; null when it drew none or `viewport` went.
static func _shoot(viewport: SubViewport, camera: Camera3D, fixed_scale: bool) -> Image:
	var image: Image = null
	for i in FRAME_PASSES + 1:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_instance_valid(viewport):
			return null
		image = viewport.get_texture().get_image()
		if image == null or i == FRAME_PASSES:
			break
		image = image.duplicate() as Image
		_reframe(camera, image.get_used_rect(), not fixed_scale)
	return image


static func _hide_extras(body: Node3D) -> void:
	for node in body.find_children("*", "", true, false):
		if HIDDEN_NAMES.has(String(node.name)) or HIDDEN_CLASSES.has(node.get_class()):
			if node is Node3D:
				(node as Node3D).visible = false


## Moves the camera in its own plane to centre `drawn` (px) and, with `zoom`,
## along its look to make it FILL of the picture's side.
static func _reframe(camera: Camera3D, drawn: Rect2i, zoom: bool = true) -> void:
	if not drawn.has_area():
		return
	var side := float(SIZE.y)
	var back := camera.global_basis.z
	var target := camera.global_position - back * _distance(camera)
	var distance := _distance(camera)
	var per_px := 2.0 * distance * tan(deg_to_rad(FOV) * 0.5) / side
	var off := Vector2(drawn.get_center()) - Vector2(SIZE) * 0.5
	var shift := camera.global_basis.x * off.x * per_px - camera.global_basis.y * off.y * per_px
	target += shift
	var grow := FILL * side / float(maxi(drawn.size.x, drawn.size.y))
	if drawn.position.x <= 0 or drawn.position.y <= 0 or drawn.end.x >= SIZE.x or drawn.end.y >= SIZE.y:
		grow = minf(grow, CUT_STEP)
	if not zoom:
		grow = 1.0
	camera.global_position = target + back * (distance / grow)
	camera.set_meta(&"distance", distance / grow)


static func _distance(camera: Camera3D) -> float:
	return float(camera.get_meta(&"distance", 1.0))


static func _finish(role: StringName, picture: Texture2D) -> void:
	if picture != null:
		_cache[role] = picture
	var waiting: Array = _waiting.get(role, [])
	_waiting.erase(role)
	for done: Callable in waiting:
		if done.is_valid():
			done.call(picture)


## Its rest: its look's idle clip (CharacterVisual.idle_animation, or an «Idle»),
## else a frame of its walk (as the game holds a figure standing), at POSE_SEC,
## held; its skeletons kept processing (the body's off: a frozen skeleton draws
## no clip and no modifier).
static func _pose(body: Node3D) -> void:
	for node in body.find_children("*", "Skeleton3D", true, false):
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	for node in body.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		var idle := ""
		var walk := ""
		var look := player.get_parent()
		while look != null and look != body.get_parent():
			var visual := look as CharacterVisual
			if idle.is_empty() and visual != null:
				idle = visual.idle_animation
			if walk.is_empty() and visual != null:
				walk = visual.walk_animation
			look = look.get_parent()
		var wanted := ""
		for name: String in [idle, "Idle", "idle", walk]:
			if not name.is_empty() and player.has_animation(name):
				wanted = name
				break
		if wanted.is_empty():
			var names := player.get_animation_list()
			if names.is_empty():
				continue
			wanted = names[0]
		player.speed_scale = 1.0
		player.play(wanted, 0.0)
		player.seek(minf(POSE_SEC, player.current_animation_length * 0.5), true)
		player.pause()


## The box of what it shows (its meshes), in the world.
static func _bounds(body: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.mesh == null or mesh.top_level:
			continue
		var each := mesh.global_transform * mesh.get_aabb()
		box = each if first else box.merge(each)
		first = false
	if first:
		box = AABB(body.global_position - Vector3(0.5, 0.0, 0.5), Vector3(1.0, 1.8, 1.0))
	return box


## Three quarters from above, the box's height FILL of the picture.
static func _frame(camera: Camera3D, box: AABB) -> void:
	var centre := box.get_center()
	var radius := maxf(box.size.length() * 0.5, 0.3)
	# From the game camera's side (+Z, where the toon's key light comes from); the
	# figure turned to face it (_render).
	var direction := Basis(Vector3.UP, deg_to_rad(YAW_DEG)) * Basis(Vector3.RIGHT, -deg_to_rad(PITCH_DEG)) * Vector3.BACK
	var distance := radius / FILL / tan(deg_to_rad(FOV) * 0.5)
	camera.position = centre + direction * distance
	camera.look_at(centre, Vector3.UP)
	camera.set_meta(&"distance", distance)
