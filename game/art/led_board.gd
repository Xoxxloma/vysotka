## Rules §8е.1-2 (task 13б): the Housekeeper's running line - an LED board as at
## stations and works: one line of amber dots, the text creeping right to left.
##
## Drawn by a shader over a grid of round LEDs: each dot seen, an LED out a little
## darker than the backing, a lit one with a halo; a couple of dead pixels and one
## flickering column. The line 7 dots (PITCH apart: 17.5 cm), the board 1.5-3 m
## long in a black case with a rim; read by its motion, not its size. CHARS_PER_SEC
## (2-3 a second), an empty run between messages. The Housekeeper's notices; the
## reaction to the hero first in the queue when he comes in (intruder()). At
## psychosis 40+ the line breaks up: its signs scatter, violet dots flash. Its
## light: an amber pool on the floor before it. Built facing +Z, its middle at its
## origin.
##
## Rules §8н.4 (task 19): the neon's flicker off (the knob `light/flicker` 0, the
## settings' modifier) - its flickering column lit steady. `notices` - its own
## lines (the main menu's from the strings table); "[TODO]" reads on it too.
class_name LedBoard
extends Node3D

## A message has passed out at the left edge (the hall's board, §8н.15б).
signal message_passed(text: String)

## The distance between two LEDs; the line's rows and a margin row above and below.
const PITCH := 0.025
const ROWS := 7
const MARGIN_ROWS := 1
## A sign's columns and the gap after it.
const GLYPH_COLS := 5
const GLYPH_GAP := 1
const CHARS_PER_SEC := 2.5
## Empty columns run between two messages.
const EMPTY_RUN := 24
const CASE_RIM := 0.04
const CASE_DEPTH := 0.07
const POOL_ENERGY := 5.0
## The Housekeeper's notices (§8е.2): keys of the strings table (§8н.13);
## notices_text() the words.
const NOTICES: Array[StringName] = [&"LED_NOTICE_1", &"LED_NOTICE_2", &"LED_NOTICE_3", &"LED_NOTICE_4"]
const INTRUDER := &"LED_INTRUDER"
## A room's boards (run_director tells them the hero came in).
const GROUP := &"led_boards"
## Rules §8н.4: 1 the neon flickers, 0 steady (the settings' «Мерцание неона»).
const FLICKER_KEY := &"light/flicker"
## Its first message after this empty while (the hero's reaction, told on his
## coming in, is then the first in its queue, §8е.2).
const START_EMPTY := 0.5
## Over a door of the room's north wall: its middle this high, this far out (the
## door's frame stands out of the wall); on a wall: this high.
const OVER_DOOR_HEIGHT := 2.83
const OVER_DOOR_OUT := 0.18
const WALL_HEIGHT := 2.45
const WALL_OUT := 0.02
## Its length: 1.5-3 m (§8е.1); over a door the door's width and more.
const LENGTH := Vector2(1.5, 3.0)
const OVER_DOOR_LENGTH := 2.4
## Art bible §2: at the hero's glitch the room's screens ripple violet - its line
## breaks up this long.
const HERO_GLITCH_SEC := 0.35
## The second board no nearer the first than this; its wall at least this long.
const APART := 3.0
const SECOND_WALL := 1.8

const BOARD_CODE := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D message : filter_nearest;
uniform float message_cols = 1.0;
uniform float scroll = 0.0;
uniform float cols = 96.0;
uniform float rows = 9.0;
uniform float margin = 1.0;
uniform vec4 amber : source_color = vec4(1.0, 0.62, 0.25, 1.0);
uniform vec4 violet : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform vec4 backing : source_color = vec4(0.045, 0.04, 0.038, 1.0);
uniform vec4 led_off : source_color = vec4(0.022, 0.02, 0.019, 1.0);
uniform float glitch = 0.0;
uniform float flicker_col = 17.0;
uniform float flicker = 1.0;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 1.37) * 43758.5453); }
void fragment() {
	vec2 grid = vec2(cols, rows);
	vec2 cell = floor(UV * grid);
	vec2 local = fract(UV * grid) - 0.5;
	float d = length(local);
	float row = cell.y - margin;
	float lit = 0.0;
	if (row >= 0.0 && row < rows - 2.0 * margin) {
		float col = cell.x - cols + floor(scroll);
		// 40+: its signs scatter - rows slip aside now and then.
		if (glitch > 0.0) {
			float jolt = hash(vec2(cell.y, floor(TIME * 10.0)));
			col += floor((jolt - 0.5) * 7.0 * glitch * step(0.55, jolt));
		}
		if (col >= 0.0 && col < message_cols) {
			lit = texelFetch(message, ivec2(int(col), int(row)), 0).r;
		}
	}
	// A couple of dead pixels; one column flickering.
	if (hash(cell + vec2(3.1, 7.7)) < 0.004) {
		lit = 0.0;
	}
	if (flicker > 0.5 && abs(cell.x - flicker_col) < 0.5) {
		lit *= step(0.4, hash(vec2(floor(TIME * 11.0), cell.x)));
	}
	vec3 tint = amber.rgb;
	if (glitch > 0.0 && hash(cell + vec2(floor(TIME * 14.0), 0.0)) < 0.025 * glitch) {
		lit = 1.0;
		tint = violet.rgb;
	}
	float disc = 1.0 - smoothstep(0.3, 0.37, d);
	float halo = exp(-d * d * 12.0);
	vec3 colour = mix(backing.rgb, led_off.rgb, disc);
	colour += tint * lit * (disc * 3.2 + halo * 0.7);
	ALBEDO = colour;
}
"""

## 5x7 dot signs (rows top to bottom, "#" lit).
const DOTS: Dictionary[String, Array] = {
	"А": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"Б": ["#####", "#....", "#....", "####.", "#...#", "#...#", "####."],
	"В": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"Г": ["#####", "#....", "#....", "#....", "#....", "#....", "#...."],
	"Д": ["..##.", ".#.#.", ".#.#.", ".#.#.", ".#.#.", "#####", "#...#"],
	"Е": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"Ё": [".#.#.", "#####", "#....", "####.", "#....", "#....", "#####"],
	"Ж": ["#.#.#", "#.#.#", ".###.", "..#..", ".###.", "#.#.#", "#.#.#"],
	"З": [".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###."],
	"И": ["#...#", "#...#", "#..##", "#.#.#", "##..#", "#...#", "#...#"],
	"Й": [".#.#.", "#...#", "#..##", "#.#.#", "##..#", "#...#", "#...#"],
	"К": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"Л": ["..###", ".#..#", ".#..#", ".#..#", ".#..#", ".#..#", "#...#"],
	"М": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"Н": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"О": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"П": ["#####", "#...#", "#...#", "#...#", "#...#", "#...#", "#...#"],
	"Р": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"С": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"Т": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"У": ["#...#", "#...#", "#...#", ".####", "....#", "#...#", ".###."],
	"Ф": ["..#..", ".###.", "#.#.#", "#.#.#", "#.#.#", ".###.", "..#.."],
	"Х": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Ц": ["#..#.", "#..#.", "#..#.", "#..#.", "#..#.", "#####", "....#"],
	"Ч": ["#...#", "#...#", "#...#", ".####", "....#", "....#", "....#"],
	"Ш": ["#.#.#", "#.#.#", "#.#.#", "#.#.#", "#.#.#", "#.#.#", "#####"],
	"Щ": ["#.#.#", "#.#.#", "#.#.#", "#.#.#", "#.#.#", "#####", "....#"],
	"Ъ": ["##...", ".#...", ".#...", ".###.", ".#..#", ".#..#", ".###."],
	"Ы": ["#...#", "#...#", "#...#", "###.#", "#.#.#", "#.#.#", "###.#"],
	"Ь": ["#....", "#....", "#....", "####.", "#...#", "#...#", "####."],
	"Э": [".###.", "#...#", "....#", "..###", "....#", "#...#", ".###."],
	"Ю": ["#..#.", "#.#.#", "#.#.#", "###.#", "#.#.#", "#.#.#", "#..#."],
	"Я": [".####", "#...#", "#...#", ".####", "..#.#", ".#..#", "#...#"],
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
	"·": [".....", ".....", ".....", "..#..", ".....", ".....", "....."],
	":": [".....", "..#..", "..#..", ".....", "..#..", "..#..", "....."],
	"-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
	"!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
	"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
	".": [".....", ".....", ".....", ".....", ".....", ".....", "..#.."],
	",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
	"%": ["##..#", "##.#.", "..#..", ".#...", "#.##.", "...##", "....."],
	"№": ["#..#.", "##.#.", "#.##.", "#..#.", "#..##", ".....", "....#"],
	# The hall's line (game-developer's HallBoard): «ВЫХОДЫ … ЗАКРЫТЫ · ЭВАКУАЦИЯ — …».
	"—": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
	# The strings table's stubs: «[TODO] …» (§8н.13).
	"[": [".###.", ".#...", ".#...", ".#...", ".#...", ".#...", ".###."],
	"]": [".###.", "...#.", "...#.", "...#.", "...#.", "...#.", ".###."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
}

static var _shader: Shader


## Rules §8е.1: a room's 1-2 boards - over its door of the north wall (the run's
## way on), the second on a north wall's piece (layout.mounts) - the corridors'
## always, the others' by `seed`; with no door there both on the north wall.
## R-76: none in the net of ducts and the ventilation chamber (R-58: cold and
## dim), one on the technical floor. Placed under `look`: the boards.
static func dress(layout: RoomLayout, look: Node3D, seed: int) -> Array[LedBoard]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var boards: Array[LedBoard] = []
	if layout.themes.has(&"vent"):
		return boards
	var spots: Array[Dictionary] = []
	# Over the door of the north wall nearest the middle.
	var door := Vector2.INF
	for at in layout.doors:
		if layout.inward_normal(at).is_equal_approx(Vector2(0.0, 1.0)) and (door == Vector2.INF or absf(at.x) < absf(door.x)):
			door = at
	if door != Vector2.INF:
		spots.append({"at": Vector3(door.x, OVER_DOOR_HEIGHT, door.y + OVER_DOOR_OUT), "length": OVER_DOOR_LENGTH})
	var corridor := String(layout.id).begins_with("corridor")
	var want := 2 if corridor or rng.randf() < 0.5 else 1
	if layout.themes.has(&"tech"):
		want = 1
	var walls: Array[Dictionary] = []
	for mount in layout.mounts:
		if StringName(mount.get("side", &"")) == RoomMounts.NORTH and float(mount.get("width", 0.0)) >= SECOND_WALL and float(mount.get("top", 0.0)) >= WALL_HEIGHT + 0.2 and int(mount.get("yields", -1)) < 0:
			walls.append(mount)
	walls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["width"]) > float(b["width"]))
	for mount in walls:
		if spots.size() >= want:
			break
		var at: Vector2 = mount["at"]
		var far := true
		for spot in spots:
			far = far and Vector2((spot["at"] as Vector3).x, (spot["at"] as Vector3).z).distance_to(at) >= APART
		if not far:
			continue
		var height := maxf(WALL_HEIGHT, float(mount.get("above", 0.0)) + 0.35)
		spots.append({"at": Vector3(at.x, height, at.y + WALL_OUT), "length": clampf(float(mount["width"]) - 0.3, LENGTH.x, LENGTH.y)})
	for index in spots.size():
		var board := LedBoard.new()
		board.name = "LedBoard%d" % index
		board.length = float(spots[index]["length"])
		board.seed = rng.randi()
		board.position = spots[index]["at"]
		look.add_child(board)
		boards.append(board)
	return boards

## Its length (1.5-3 m).
var length: float = 2.4
var seed: int = 0
## Its queue of messages; the notices come round again when it is empty.
var queue: Array[String] = []
## Its notices (the Housekeeper's by default); set before it enters the tree.
var notices: Array[String] = notices_text()
## Its pace, signs a second (the hall's own by its knob, §8н.15б).
var chars_per_sec: float = CHARS_PER_SEC
## A test's psychosis level (0, 1 at 40+, 2 at 70+); -1: the run's own.
var level_override: int = -1
var material: ShaderMaterial
var pool: SpotLight3D
var columns: int = 96
## The message running now and how far it has come in from the right (columns).
var shown: String = ""
var _scroll: float = 0.0
var _message_cols: int = 0
var _notice: int = 0
var _rng := RandomNumberGenerator.new()
var _hero_glitch: float = 0.0


func _ready() -> void:
	_rng.seed = seed
	if notices.is_empty():
		notices = notices_text()
	_notice = _rng.randi_range(0, notices.size() - 1)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BOARD_CODE
	columns = maxi(int(round(length / PITCH)), GLYPH_COLS * 4)
	var rows := ROWS + 2 * MARGIN_ROWS
	var face := Vector2(columns, rows) * PITCH
	var case_box := BoxMesh.new()
	case_box.size = Vector3(face.x + CASE_RIM * 2.0, face.y + CASE_RIM * 2.0, CASE_DEPTH)
	var case_material := StandardMaterial3D.new()
	case_material.albedo_color = Color(0.02, 0.02, 0.022)
	case_material.metallic = 0.5
	case_material.roughness = 0.4
	var shell := MeshInstance3D.new()
	shell.name = "Case"
	shell.mesh = case_box
	shell.material_override = case_material
	shell.position.z = CASE_DEPTH * 0.5
	add_child(shell)
	var quad := QuadMesh.new()
	quad.size = face
	material = ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"cols", float(columns))
	material.set_shader_parameter(&"rows", float(rows))
	material.set_shader_parameter(&"margin", float(MARGIN_ROWS))
	material.set_shader_parameter(&"amber", NeonLook.AMBER)
	material.set_shader_parameter(&"violet", Palette.GLITCH)
	material.set_shader_parameter(&"seed", float(seed % 101))
	material.set_shader_parameter(&"flicker_col", float(_rng.randi_range(4, columns - 5)))
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	screen.mesh = quad
	screen.material_override = material
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.position.z = CASE_DEPTH + 0.002
	add_child(screen)
	pool = SpotLight3D.new()
	pool.name = "Pool"
	pool.light_color = NeonLook.AMBER
	pool.light_energy = POOL_ENERGY
	# From under it out from the wall, near straight down: its pool on the floor.
	pool.spot_range = 5.0
	pool.spot_angle = 55.0
	pool.spot_attenuation = 0.6
	pool.shadow_enabled = false
	pool.light_volumetric_fog_energy = 1.0
	# Q-34: its pool is on the floor - no figure in it (as the plain lamps).
	pool.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	pool.position = Vector3(0.0, -face.y * 0.5 - 0.1, 0.9)
	pool.rotation.x = -deg_to_rad(80.0)
	add_child(pool)
	add_to_group(GROUP)
	Events.drum_fired.connect(_on_drum_fired)
	_scroll = -START_EMPTY * chars_per_sec * float(GLYPH_COLS + GLYPH_GAP)
	material.set_shader_parameter(&"message_cols", 0.0)


## The hero came into room `room` of floor `floor`: the reaction first (§8е.2).
func intruder(floor: int, room: int) -> void:
	queue.push_front(Strings.of(INTRUDER) % [floor, room])


## The Housekeeper's notices in the language now.
static func notices_text() -> Array[String]:
	var out: Array[String] = []
	for key in NOTICES:
		out.append(Strings.of(key))
	return out


## `text` as a row-major mask of lit dots: [Image (columns x ROWS, R8), columns].
static func message_image(text: String) -> Array:
	var count := text.length()
	var width := maxi(count * (GLYPH_COLS + GLYPH_GAP), 1)
	var image := Image.create(width, ROWS, false, Image.FORMAT_R8)
	for index in count:
		var dots: Array = DOTS.get(text.substr(index, 1).to_upper(), DOTS[" "])
		for row in ROWS:
			var line: String = dots[row]
			for col in GLYPH_COLS:
				if line.substr(col, 1) == "#":
					image.set_pixel(index * (GLYPH_COLS + GLYPH_GAP) + col, row, Color(1, 0, 0))
	return [image, width]


func _next() -> void:
	if queue.is_empty():
		shown = notices[_notice]
		_notice = (_notice + 1) % notices.size()
	else:
		shown = queue.pop_front()
	var made := message_image(shown)
	_message_cols = made[1]
	material.set_shader_parameter(&"message", ImageTexture.create_from_image(made[0]))
	material.set_shader_parameter(&"message_cols", float(_message_cols))
	_scroll = 0.0


func _process(delta: float) -> void:
	_scroll += delta * chars_per_sec * float(GLYPH_COLS + GLYPH_GAP)
	# Its first message after a short empty while; each passed out at the left,
	# then an empty run.
	if shown.is_empty() and _scroll >= 0.0:
		_next()
	elif _scroll >= float(_message_cols + columns + EMPTY_RUN):
		message_passed.emit(shown)
		_next()
	material.set_shader_parameter(&"scroll", _scroll)
	_hero_glitch = maxf(_hero_glitch - delta, 0.0)
	material.set_shader_parameter(&"glitch", 1.0 if _level() >= 1 or _hero_glitch > 0.0 else 0.0)
	material.set_shader_parameter(&"flicker", 1.0 if flickers() else 0.0)


## Rules §8н.4: its column flickers unless the neon's flicker is off.
static func flickers() -> bool:
	return Tuning.f(FLICKER_KEY, 1.0) > 0.5


## True while its line breaks up (psychosis 40+ or the hero's glitch).
func is_glitching() -> bool:
	return float(material.get_shader_parameter(&"glitch")) > 0.5 if material != null else false


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == Drum.OUT_GLITCH:
		_hero_glitch = HERO_GLITCH_SEC


func _level() -> int:
	if level_override >= 0:
		return level_override
	if not is_inside_tree():
		return 0
	var loop := PsychosisLoop.of(get_tree())
	return loop.glitch_level() if loop != null else 0
