## Task 58 (rules §8яу.39, «Подмена» at psychosis 60+): with a wave's coming the
## ladder says swap_started(room) and the room changes before the eyes - only what
## has no collision:
## - its posters: a burst of the glitch's static over each (task 57's look), and
##   under it another picture - a lit poster another print of the tier,
##   overexposed (its backlight burnt up) or torn; a paper one torn or bleached;
##   over each a strip of paper pasted on with another slogan (the engine writes
##   it: POSTER_PSY_<PICTURE>_<N> of the strings table, the swapped picture's own
##   set; a torn print takes its whole one's);
## - its LED boards: the same burst, then the running line mirrored (the screen
##   turned over: the letters backwards, the line running the wrong way); the
##   Brigade's plan board (ShiftBoard) keeps its plan - a boss's reading;
## - its walls: their hue drawn to a sick yellow-green over WALL_SEC (a shader over
##   them that reads the screen: no new textures), breathing slowly;
## - its lamps: they blink in bursts; with the flicker off (`light/flicker` 0, the
##   settings' «Мерцание») dimmed by half, steady.
## The furniture, everything that collides, stays put. When the ladder goes below
## «Подмена» (an ampoule, a rest, a breakdown) everything comes back, the walls
## over WALL_SEC; a room left takes its swap with it.
## No class_name: preload("res://art/swap_look.gd"). PsychosisArc keeps it.
extends Node

const STATIC := preload("res://art/static_look.gd")
## «Подмена»: the ladder's third step.
const STEP := 3
const LOOK_SEC := 0.5
## The burst of static over each thing swapped; the picture changes under it at SWAP_AT.
const BURST_SEC := 0.5
const SWAP_AT := 0.22
## The burst's quad a hair before the face it covers.
const BURST_OUT := 0.012
## The walls' drift: its time, the hue it goes to (a bile yellow-green: no
## signal's - red, the hero's teal, the three's gold, the ochre of the UI), the
## least saturation it gives them (the grey ones take a hue too) and the most (a
## lamp's warm pool on a wall not turned a loud lime).
const WALL_SEC := 1.2
const WALL_HUE := 0.22
const WALL_SATURATION := 0.24
const WALL_SATURATION_MAX := 0.4
const WALL_PREFIX := "Wall"
const FLAT_WALLS := "FlatWalls"
## A lit poster overexposed: its backlight times this.
const BURNT := 2.3
## A paper one bleached: its wash.
const BLEACH := 0.7
## The lamps: a burst of blinks in each BLINK_EVERY s window for BLINK_SEC of it,
## each blink BLINK_STEP long, its light down to BLINK_LOW; the flicker off -
## DIM, steady.
const BLINK_EVERY := 1.7
const BLINK_SEC := 0.55
const BLINK_STEP := 0.07
const BLINK_LOW := 0.15
const DIM := 0.5
## The slogan's strip: a share of the picture's width and height, its paper and ink.
const STRIP_WIDTH := 0.86
const STRIP_HEIGHT := 0.26
const STRIP_LOW := 0.24
const STRIP_PAPER := Color(0.86, 0.84, 0.77)
const INK := Color(0.07, 0.07, 0.08)
const SLOGAN_KEY := "POSTER_PSY_%s_%d"
const SLOGANS_MAX := 9
const PAPER_NAME := "PaperPoster"
const BURST_NAME := "SwapBurst"
const STRIP_NAME := "SwapSlogan"

const WALL_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amount = 0.0;
uniform float hue = 0.22;
uniform float saturation = 0.24;
uniform float saturation_max = 0.4;
vec3 to_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// A hair nearer than the wall drawn (a reversed depth): its own pixels pass.
	POSITION.z += 0.0003 * POSITION.w;
}
void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	vec3 hsv = to_hsv(seen);
	ALBEDO = to_rgb(vec3(hue, clamp(hsv.y, saturation, saturation_max), hsv.z));
	ALPHA = clamp(amount, 0.0, 1.0) * (0.86 + 0.14 * sin(TIME * 1.3));
}
"""

## A paper poster swapped: its picture torn or bleached.
const PAPER_CODE := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float wash = 0.0;
void fragment() {
	vec3 c = texture(picture, UV).rgb;
	float burn = wash * (1.0 - 0.7 * length(UV - vec2(0.5, 0.42)));
	c = mix(c, vec3(0.95, 0.93, 0.87), clamp(burn, 0.0, 0.92));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	EMISSION = c * 0.2 * wash;
}
"""

static var _wall: ShaderMaterial
static var _paper_shader: Shader
static var _strip: StandardMaterial3D
## The lit posters' pictures, loaded once (no read off the disk in a fight).
static var _lit_pictures: Dictionary[String, Texture2D] = {}
static var _warmed: bool = false

var _ladder: Node
var _look_wait: float = 0.0
var _room: Node
var _swaps: int = 0
## What was swapped: {node, kind, ...what it had}.
var _swapped: Array[Dictionary] = []
var _bursts: Array[MeshInstance3D] = []
var _burst_left: float = 0.0
var _pending: bool = false
var _walls: Array[MeshInstance3D] = []
var _wall_amount: float = 0.0
var _wall_target: float = 0.0
## {light, colour}
var _lamps: Array[Dictionary] = []
var _time: float = 0.0


## The walls' overlay (one for every wall of the room).
static func wall_material() -> ShaderMaterial:
	if _wall == null:
		var shader := Shader.new()
		shader.code = WALL_CODE
		_wall = ShaderMaterial.new()
		_wall.shader = shader
		_wall.set_shader_parameter(&"hue", WALL_HUE)
		_wall.set_shader_parameter(&"saturation", WALL_SATURATION)
		_wall.set_shader_parameter(&"saturation_max", WALL_SATURATION_MAX)
	return _wall


## A paper poster's swapped material (its shader one for all).
static func paper_material(texture: Texture2D, wash: float) -> ShaderMaterial:
	if _paper_shader == null:
		_paper_shader = Shader.new()
		_paper_shader.code = PAPER_CODE
	var made := ShaderMaterial.new()
	made.shader = _paper_shader
	made.set_shader_parameter(&"picture", texture)
	made.set_shader_parameter(&"wash", wash)
	return made


static func _strip_material() -> StandardMaterial3D:
	if _strip == null:
		_strip = StandardMaterial3D.new()
		_strip.albedo_color = STRIP_PAPER
		_strip.roughness = 0.95
	return _strip


## A lit poster's picture `file` (loaded once).
static func lit_picture(file: String) -> Texture2D:
	if not _lit_pictures.has(file):
		_lit_pictures[file] = load(LightPoster.POSTERS_DIR.path_join(file)) as Texture2D
	return _lit_pictures[file]


## The slogans of a poster's picture `file` (its whole print's for a torn one):
## the strings table's texts, their line breaks real.
static func slogans_of(file: String) -> Array[String]:
	var stem := file.get_basename().trim_prefix("poster_").replace("_torn", "")
	stem = stem.left(stem.rfind("_")) if stem.rfind("_") > 0 and stem.get_slice("_", stem.get_slice_count("_") - 1).is_valid_int() else stem
	var out: Array[String] = []
	for n in range(1, SLOGANS_MAX + 1):
		var key := SLOGAN_KEY % [stem.to_upper(), n]
		var text := TranslationServer.translate(key)
		if text == key:
			break
		out.append(String(text).replace("\\n", "\n"))
	return out


## True when the lamps blink (the neon's flicker on).
static func blinks() -> bool:
	return LedBoard.flickers()


## Lamp `index`'s light share at `time` since the swap (1 lit).
static func lamp_share(index: int, time: float, blinking: bool) -> float:
	if not blinking:
		return DIM
	var window := floori((time + float(index) * 0.37) / BLINK_EVERY)
	var into := fposmod(time + float(index) * 0.37, BLINK_EVERY)
	if into > BLINK_SEC or _noise(index, window, 0) < 0.35:
		return 1.0
	return BLINK_LOW if _noise(index, window, floori(into / BLINK_STEP) + 1) < 0.55 else 1.0


static func _noise(a: int, b: int, c: int) -> float:
	return float(hash([a, b, c]) % 1000) / 1000.0


func _ready() -> void:
	name = "SwapLook"


func _exit_tree() -> void:
	restore(true)


func _process(delta: float) -> void:
	_find_ladder(delta)
	if _room != null and not is_instance_valid(_room):
		restore(true)
	_time += delta
	_tick_burst(delta)
	_tick_walls(delta)
	_tick_lamps()


func _find_ladder(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0 and (_ladder == null or is_instance_valid(_ladder)):
		return
	_look_wait = LOOK_SEC
	var found := get_tree().get_first_node_in_group(Groups.PSYCHOSIS_LADDER) if is_inside_tree() else null
	if found == _ladder:
		return
	_ladder = found
	if _ladder == null:
		return
	if _ladder.has_signal(&"swap_started"):
		_ladder.connect(&"swap_started", swap)
	if _ladder.has_signal(&"step_changed"):
		_ladder.connect(&"step_changed", _on_step_changed)
	if not _warmed:
		_warm_by_camera()


func _on_step_changed(step: int, _previous: int) -> void:
	if step < STEP:
		restore()


## True while `room` (or any) is swapped.
func is_swapped() -> bool:
	return _room != null and is_instance_valid(_room)


## The swap of `room` (the ladder's swap_started): a new room's undoes the old one's.
func swap(room: Node) -> void:
	if room == null or not is_instance_valid(room):
		return
	if _room != room:
		restore(true)
	_room = room
	_swaps += 1
	_clear_bursts()
	_burst_left = BURST_SEC
	_pending = true
	for poster in _lit_posters(room):
		_burst_over(_picture_face(poster))
	for paper in _papers(room):
		_burst_over(paper)
	for board in _boards(room):
		_burst_over(board.get_node_or_null(^"Screen") as MeshInstance3D)
	_wall_target = 1.0
	for mesh in _wall_meshes(room):
		if mesh.material_overlay == null:
			mesh.material_overlay = wall_material()
			_walls.append(mesh)
	if _lamps.is_empty():
		for light in _lights(room):
			_lamps.append({"light": light, "colour": light.light_color})
	_time = 0.0


## Everything back as it was; `now` - the walls too at once (a room left).
func restore(now: bool = false) -> void:
	_clear_bursts()
	_pending = false
	for row in _swapped:
		_undo(row)
	_swapped.clear()
	for row in _lamps:
		# Checked before its cast: a room left frees its lamps.
		if is_instance_valid(row["light"]):
			(row["light"] as Light3D).light_color = row["colour"]
	_lamps.clear()
	_room = null
	_wall_target = 0.0
	if now:
		_wall_amount = 0.0
		_tick_walls(0.0)


func _undo(row: Dictionary) -> void:
	if not is_instance_valid(row["node"]):
		return
	var node := row["node"] as Node3D
	var strip := node.get_node_or_null(STRIP_NAME)
	if strip != null:
		strip.queue_free()
		node.remove_child(strip)
	match row["kind"]:
		&"lit":
			var material := (node as MeshInstance3D).material_override as ShaderMaterial
			material.set_shader_parameter(&"picture", row["picture"])
			material.set_shader_parameter(&"backlight", row["backlight"])
		&"paper":
			(node as MeshInstance3D).material_override = row["material"]
		&"board":
			node.scale.x = absf(node.scale.x)


func _tick_burst(delta: float) -> void:
	if _burst_left <= 0.0:
		return
	_burst_left = maxf(_burst_left - delta, 0.0)
	var into := BURST_SEC - _burst_left
	# Its static in bursts: on a while, off a hair.
	var on := fposmod(into, 0.1) < 0.068 and _burst_left > 0.0
	for burst in _bursts:
		if is_instance_valid(burst):
			burst.visible = on
	if _pending and into >= SWAP_AT:
		_pending = false
		_apply()
	if _burst_left <= 0.0:
		_clear_bursts()


func _tick_walls(delta: float) -> void:
	_wall_amount = move_toward(_wall_amount, _wall_target, delta / WALL_SEC) if delta > 0.0 else _wall_target * _wall_amount
	wall_material().set_shader_parameter(&"amount", _wall_amount)
	if _wall_amount <= 0.0 and _wall_target <= 0.0 and not _walls.is_empty():
		for mesh in _walls:
			if is_instance_valid(mesh) and mesh.material_overlay == wall_material():
				mesh.material_overlay = null
		_walls.clear()


func _tick_lamps() -> void:
	if _lamps.is_empty():
		return
	var blinking := blinks()
	for i in _lamps.size():
		if is_instance_valid(_lamps[i]["light"]):
			var light := _lamps[i]["light"] as Light3D
			var share := lamp_share(i, _time, blinking)
			var colour: Color = _lamps[i]["colour"]
			light.light_color = Color(colour.r * share, colour.g * share, colour.b * share, colour.a)


## Under the static's burst: the pictures and the boards swapped.
func _apply() -> void:
	if not is_swapped():
		return
	var room := _room
	var index := _swaps
	for poster in _lit_posters(room):
		index += 1
		_swap_lit(poster, index)
	for paper in _papers(room):
		index += 1
		_swap_paper(paper, index)
	for board in _boards(room):
		var screen := board.get_node_or_null(^"Screen") as MeshInstance3D
		if screen != null and screen.scale.x > 0.0:
			screen.scale.x = -screen.scale.x
			_swapped.append({"node": screen, "kind": &"board"})


func _swap_lit(poster: LightPoster, index: int) -> void:
	var face := _picture_face(poster)
	if face == null or poster.picture == null:
		return
	var row := _row_of(face)
	if row.is_empty():
		row = {"node": face, "kind": &"lit", "picture": poster.picture.get_shader_parameter(&"picture"), "backlight": poster.picture.get_shader_parameter(&"backlight")}
		_swapped.append(row)
	# Another print of the tier: burnt up, or torn.
	var others := PosterLook.LIT.filter(func(file: String) -> bool: return file != poster.poster)
	var burnt := index % 2 == 0
	var file: String = others[index % others.size()]
	if not burnt:
		var torn := PosterLook.TORN.filter(func(name: String) -> bool: return name.replace("_torn", "") != poster.poster)
		if not torn.is_empty():
			file = torn[index % torn.size()]
	var texture := lit_picture(file)
	if texture == null:
		return
	poster.picture.set_shader_parameter(&"picture", texture)
	poster.picture.set_shader_parameter(&"backlight", float(row["backlight"]) * (BURNT if burnt else 1.0))
	_paste(face, file, index)


func _swap_paper(paper: MeshInstance3D, index: int) -> void:
	var row := _row_of(paper)
	if row.is_empty():
		row = {"node": paper, "kind": &"paper", "material": paper.material_override}
		_swapped.append(row)
	# A torn one (as baked: no picture made in a fight), or a whole one bleached.
	var bleach := index % 2 == 1
	var files := PosterLook.PAPER if bleach else PosterLook.TORN
	var file: String = files[index % files.size()]
	var fade := 0.0 if PosterLook.TORN.has(file) else PosterLook.FADES[0]
	if not PosterLook.has_picture(file, fade):
		PosterLook.collect_pictures()
	if not PosterLook.has_picture(file, fade):
		return
	paper.material_override = paper_material(PosterLook.picture(file, fade), BLEACH if bleach else 0.0)
	_paste(paper, file, index)


func _row_of(node: Node) -> Dictionary:
	for row in _swapped:
		if row["node"] == node:
			return row
	return {}


## A strip of paper with a slogan of `file`'s set over the lower part of `face` (a
## quad facing its +Z); none when the set has no words.
func _paste(face: MeshInstance3D, file: String, index: int) -> void:
	var old := face.get_node_or_null(STRIP_NAME)
	if old != null:
		face.remove_child(old)
		old.queue_free()
	var slogans := slogans_of(file)
	var quad := face.mesh as QuadMesh
	if slogans.is_empty() or quad == null:
		return
	var size := quad.size
	var strip := MeshInstance3D.new()
	strip.name = STRIP_NAME
	var sheet := QuadMesh.new()
	sheet.size = Vector2(size.x * STRIP_WIDTH, size.y * STRIP_HEIGHT)
	strip.mesh = sheet
	strip.material_override = _strip_material()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.position = Vector3(0.0, -size.y * STRIP_LOW, 0.006)
	strip.rotation.z = deg_to_rad(-2.5 if index % 2 == 0 else 2.0)
	face.add_child(strip)
	var words := Label3D.new()
	words.name = "Words"
	words.text = slogans[index % slogans.size()]
	words.modulate = INK
	words.outline_size = 0
	words.shaded = false
	words.double_sided = false
	words.font_size = 64
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.position.z = 0.003
	strip.add_child(words)
	# Fitted to the strip: its widest line and its lines' height.
	var font := words.font if words.font != null else ThemeDB.fallback_font
	var lines := words.text.split("\n")
	var widest := 1.0
	for line in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size).x)
	var tall := font.get_height(words.font_size) * float(lines.size())
	words.pixel_size = minf(sheet.size.x * 0.92 / widest, sheet.size.y * 0.84 / tall)


func _burst_over(face: MeshInstance3D) -> void:
	if face == null:
		return
	var quad := face.mesh as QuadMesh
	if quad == null:
		return
	var burst := MeshInstance3D.new()
	burst.name = BURST_NAME
	var sheet := QuadMesh.new()
	sheet.size = quad.size
	burst.mesh = sheet
	burst.material_override = STATIC.body_material()
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.position.z = BURST_OUT
	face.add_child(burst)
	_bursts.append(burst)


func _clear_bursts() -> void:
	for burst in _bursts:
		if is_instance_valid(burst):
			burst.get_parent().remove_child(burst)
			burst.queue_free()
	_bursts.clear()


# --- what a room has --------------------------------------------------------

static func _lit_posters(room: Node) -> Array[LightPoster]:
	var out: Array[LightPoster] = []
	for node in room.find_children("*", "Node3D", true, false):
		if node is LightPoster:
			out.append(node)
	return out


## A lit poster's picture (its material's quad).
static func _picture_face(poster: LightPoster) -> MeshInstance3D:
	for node in poster.find_children("Picture", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).material_override == poster.picture:
			return node
	return null


static func _papers(room: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in room.find_children(PAPER_NAME + "*", "MeshInstance3D", true, false):
		out.append(node)
	return out


static func _boards(room: Node) -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	for node in room.get_tree().get_nodes_in_group(LedBoard.GROUP) if room.is_inside_tree() else []:
		if node is LedBoard and not (node is ShiftBoard) and room.is_ancestor_of(node):
			out.append(node)
	return out


## The room's walls: the meshes of its Wall* blocks and the flats' walls.
static func _wall_meshes(room: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in room.find_children("*", "Node3D", true, false):
		var named := String(node.name)
		if not (named.begins_with(WALL_PREFIX) or named == FLAT_WALLS):
			continue
		if node is MeshInstance3D and not out.has(node):
			out.append(node)
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			if not out.has(mesh):
				out.append(mesh)
	return out


## The room's lamps: its point and spot lights, none of a figure's.
static func _lights(room: Node) -> Array[Light3D]:
	var out: Array[Light3D] = []
	for node in room.find_children("*", "Light3D", true, false):
		if node is DirectionalLight3D or _on_figure(node):
			continue
		out.append(node)
	return out


static func _on_figure(node: Node) -> bool:
	var at := node.get_parent()
	while at != null:
		if at is CharacterBody3D:
			return true
		at = at.get_parent()
	return false


## Once a ladder stands, the swap's materials drawn once before the camera
## (engineering §7: no shader made in a fight).
func _warm_by_camera() -> void:
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera == null:
		return
	_warmed = true
	for file in PosterLook.LIT + PosterLook.TORN:
		lit_picture(file)
	var holder := Node3D.new()
	holder.name = "SwapWarm"
	add_child(holder)
	holder.top_level = true
	holder.global_position = camera.global_position - camera.global_basis.z * 4.0
	var tiny := QuadMesh.new()
	tiny.size = Vector2(0.01, 0.01)
	for made: Material in [wall_material(), paper_material(null, 0.0), _strip_material()]:
		var dot := MeshInstance3D.new()
		dot.mesh = tiny
		dot.material_override = made
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(dot)
	var words := Label3D.new()
	words.text = "."
	words.shaded = false
	words.double_sided = false
	words.pixel_size = 0.0001
	holder.add_child(words)
	var tree := get_tree()
	for i in 2:
		await tree.process_frame
	if is_instance_valid(holder):
		holder.queue_free()
