## Rules §8е.1-2: the Housekeeper's running line - amber LED dots drawn by a shader, the text creeping right
## to left; at psychosis 40+ it breaks up into static; §8н.4: flicker off lights its column steady. `notices` - its own
## lines (the main menu's from the strings table); "[TODO]" reads on it too.
class_name LedBoard
extends Node3D

## A message has passed out at the left edge (the hall's board, §8н.15б).
signal message_passed(text: String)
## The line that waited for the last word (show_after) stands on the board now.
signal after_shown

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
## Rules §8р.1 (the Housekeeper's voice): the notices by place - keys LED_<SET>_<N> of the strings table, N
## from 1 on while the table has it (set_keys()); T1 the house's (no run, tier 1's rooms), the first four
## (NOTICES) first, as they are; MENU the main menu's. A level's sets are its own (TierDef.board_*, its boss's
## BossDef.board).
const T1 := &"T1"
const MENU := &"MENU"
## The most lines a set is looked for.
const SET_MAX := 60
## §8р.2: in room 1 of each tier the intruder's attempt (story/returns + 1).
const INTRUDER_RUN := &"LED_INTRUDER_RUN"
## §8р.2: the reactions to the intruder - keys LED_REACT_<KIND>_<N> (HouseVoice
## says which and when): first in the queue, one a board each `led/react_cooldown`
## seconds, a newer one in the meantime taking the waiting one's place.
const REACTS: Array[StringName] = [&"DAMAGE", &"ELITE", &"UNSTABLE", &"CRITICAL", &"CLEAN", &"LOW"]
## §8р.3: the leaks of the real world and the breakthrough each waits for (no line gives a scene away
## before the player has seen it).
const LEAKS: Dictionary[StringName, int] = {
	&"LED_LEAK_3": 1, &"LED_LEAK_2": 1, &"LED_LEAK_11": 1,
	&"LED_LEAK_9": 2, &"LED_LEAK_1": 2,
	&"LED_LEAK_4": 3, &"LED_LEAK_6": 3, &"LED_LEAK_5": 3, &"LED_LEAK_7": 3,
	&"LED_LEAK_10": 4, &"LED_LEAK_8": 4,
}
## §8р: the knobs' defaults - a reaction's pause a board, a leak's share of the
## notices a breakthrough (1 → 6 %, 4 → 24 %), the reactions on (0: off, the tests).
const TUNING: Dictionary[StringName, float] = {
	&"led/react_cooldown": 8.0,
	&"led/leak_chance": 0.06,
	&"led/reactions": 1.0,
	## §8яю.2: a beaten boss's last word stands at least this long before the line waiting for its end.
	&"led/last_word_sec": 4.0,
	## §8яу.37 «Шум» (the psychosis ladder's): every this-th change of a board's line a line of LED_PSY_*, this long.
	&"ladder/noise_every": 3.0,
	&"ladder/noise_sec": 1.5,
}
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
## On tier 2's workshops' floor (plan_case) the board's case is the plan board's model (art/props/plan_board)
## - PLAN_SCALE times its file, its back on the wall; its dots fill its dark panel (PLAN_PANEL: x, height of
## its file, glTF), the line in its middle, the panel's other rows dark dots (the shader's margin); the
## screen in front of its frame (PLAN_FRONT, PLAN_BACK: its depth). Without its file, the black case.
const PLAN_MODEL := "plan_board"
const PLAN_SCALE := 1.6
const PLAN_PANEL := Rect2(-0.369, -0.058, 0.794, 0.315)
const PLAN_FRONT := 0.154
const PLAN_BACK := -0.145
const OVER_DOOR_LENGTH := 2.4
## Art bible §2: at the hero's glitch the room's screens ripple with static - its line
## breaks up this long.
const HERO_GLITCH_SEC := 0.35
## The second board no nearer the first than this; its wall at least this long.
const APART := 3.0
const SECOND_WALL := 1.8

const STATIC := preload("res://art/static_look.gd")
## Rules §8яу.37: a stutter doubles a word's first syllable, up to its first of these.
const VOWELS := "АЕЁИОУЫЭЮЯAEIOUY"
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
uniform vec4 glitch_tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform vec4 backing : source_color = vec4(0.045, 0.04, 0.038, 1.0);
uniform vec4 led_off : source_color = vec4(0.022, 0.02, 0.019, 1.0);
uniform float glitch = 0.0;
uniform float flicker_col = 17.0;
uniform float flicker = 1.0;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 1.37) * 43758.5453); }
""" + STATIC.GLSL + """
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
		// Task 57: a dot of static - white, dim or dark by the grain (was violet).
		lit = static_hash(vec3(cell, floor(TIME * 26.0)));
		tint = glitch_tint.rgb;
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
	# The hall's line (HallBoard): «ВЫХОДЫ … ЗАКРЫТЫ · ЭВАКУАЦИЯ — …».
	"—": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
	# The strings table's stubs: «[TODO] …» (§8н.13).
	"[": [".###.", ".#...", ".#...", ".#...", ".#...", ".#...", ".###."],
	"]": [".###.", "...#.", "...#.", "...#.", "...#.", "...#.", ".###."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
}

static var _shader: Shader


## Rules §8е.1: a room's 1-2 boards - over its door of the north wall (the run's way on), the second on a
## north wall's piece (layout.mounts) - the corridors' always, the others' by `seed`; with no door there
## both on the north wall. None in the net of ducts and the ventilation chamber (cold and dim), one on the
## technical floor. Placed under `look`: the boards.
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
		# Tier 2's workshops' boards in the plan board's model.
		board.plan_case = layout.surface == RoomLayout.SURFACE_FACTORY
		# §8яр.1: its pool in a neighbour's small room a share, as the centre lamps.
		board.pool_share = EventRoom.light_share(layout)
		look.add_child(board)
		boards.append(board)
	return boards

## Its length (1.5-3 m).
var length: float = 2.4
## §8яр.1: its pool's share of POOL_ENERGY - small in a neighbour's small room (EventRoom.light_share).
var pool_share: float = 1.0
## Tier 2's workshops: its case the plan board's model (PLAN_MODEL).
var plan_case: bool = false
## Its case's scale on the plan board's file (PLAN_SCALE; ShiftBoard its own).
var plan_scale: float = PLAN_SCALE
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
## §8р.1: the set its notices are of (empty: set by hand, `notices`).
var notice_set: StringName = &""
## §8р.3: the breakthroughs its leaks count by (-1: the save's, read as it starts).
var breakthroughs: int = -1
## True while the message running is a leak.
var leaking: bool = false
## §8р.2: the reaction waiting and the seconds before a reaction may run again.
var _reaction: String = ""
var _react_left: float = 0.0
## §8у.13: a still board - its line stands in its middle, no queue (the Brigade's plan); a flash of its light.
var still: bool = false
## A still line wider than the board runs, round and round, the same line (a still one stands only where it
## fits).
var _still_runs: bool = false
var _flash_left: float = 0.0
## §8яю.2: the last word's seconds left; the line after it ("" none) and its flash.
var _word_left: float = 0.0
var _after: String = ""
var _after_flash: float = 0.0
## §8ц.2: the seconds left of a line cut in (show_still).
var _cut_left: float = 0.0
## §8яу.37 «Шум»: its lines changed while the noise is on; the false line's
## seconds left and the true line that comes back after it.
var _noise_changes: int = 0
var _noise_lines: int = 0
var _noise_left: float = 0.0
var _noise_true: String = ""
var _face := Rect2()


func _ready() -> void:
	_rng.seed = seed
	if notices.is_empty():
		notices = notices_text()
	_notice = _rng.randi_range(0, notices.size() - 1)
	if breakthroughs < 0:
		breakthroughs = MetaStore.breakthroughs()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BOARD_CODE
	columns = maxi(int(round(length / PITCH)), GLYPH_COLS * 4)
	var margin := MARGIN_ROWS
	var screen_z := CASE_DEPTH + 0.002
	var plan := _plan_case() if plan_case else null
	if plan != null:
		# Its dots its panel's: as many columns as it is wide, the line in the middle.
		var panel := PLAN_PANEL.size * plan_scale
		columns = maxi(int(floor(panel.x / PITCH)), GLYPH_COLS * 4)
		margin = maxi(int(floor(panel.y / PITCH)) - ROWS, 2 * MARGIN_ROWS) / 2
		screen_z = (PLAN_FRONT - PLAN_BACK) * plan_scale + 0.003
	var rows := ROWS + 2 * margin
	var face := Vector2(columns, rows) * PITCH
	_face = Rect2(-face * 0.5, face)
	if plan != null:
		add_child(plan)
	else:
		_black_case(face)
	var quad := QuadMesh.new()
	quad.size = face
	material = ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"cols", float(columns))
	material.set_shader_parameter(&"rows", float(rows))
	material.set_shader_parameter(&"margin", float(margin))
	material.set_shader_parameter(&"amber", NeonLook.AMBER)
	material.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	material.set_shader_parameter(&"seed", float(seed % 101))
	material.set_shader_parameter(&"flicker_col", float(_rng.randi_range(4, columns - 5)))
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	screen.mesh = quad
	screen.material_override = material
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.position.z = screen_z
	add_child(screen)
	_hang_pool(face)
	add_to_group(GROUP)
	Events.drum_fired.connect(_on_drum_fired)
	_scroll = -START_EMPTY * chars_per_sec * float(GLYPH_COLS + GLYPH_GAP)
	material.set_shader_parameter(&"message_cols", 0.0)


## The amber light it throws on the floor under `face`.
func _hang_pool(face: Vector2) -> void:
	pool = SpotLight3D.new()
	pool.name = "Pool"
	pool.light_color = NeonLook.AMBER
	pool.light_energy = POOL_ENERGY * pool_share
	# From under it out from the wall, near straight down: its pool on the floor.
	pool.spot_range = 5.0
	pool.spot_angle = 55.0
	pool.spot_attenuation = 0.6
	pool.shadow_enabled = false
	pool.light_volumetric_fog_energy = 1.0
	# Its pool is on the floor - no figure in it (as the plain lamps).
	pool.light_cull_mask = RoomKit.PLAIN_LAMP_CULL
	pool.position = Vector3(0.0, -face.y * 0.5 - 0.1, 0.9)
	pool.rotation.x = -deg_to_rad(80.0)
	add_child(pool)


## Its face's corners in the world.
func corners() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for corner: Vector2 in [_face.position, Vector2(_face.end.x, _face.position.y), _face.end, Vector2(_face.position.x, _face.end.y)]:
		out.append(global_transform * Vector3(corner.x, corner.y, CASE_DEPTH))
	return out


## Its black case round `face` (tier 1's; tier 2's workshops' without the model).
func _black_case(face: Vector2) -> void:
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


## The plan board's model as its case (PLAN_MODEL): its panel's middle
## at its middle, its back on the wall; null without its file.
func _plan_case() -> Node3D:
	var scene := PropModels.scene_of(PLAN_MODEL)
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	model.name = "PlanCase"
	model.scale = Vector3.ONE * plan_scale
	model.position = Vector3(-PLAN_PANEL.get_center().x, -PLAN_PANEL.get_center().y, -PLAN_BACK) * plan_scale
	PropLight.lift(model)
	return model


## The hero came into room `room` of floor `floor`: the reaction first (§8е.2);
## §8р.2 `attempt` over 0 (room 1 of a tier): «ПОСТОРОННИЙ · ПОПЫТКА №<attempt>».
func intruder(floor: int, room: int, attempt: int = 0) -> void:
	if attempt > 0:
		queue.push_front(Strings.world(INTRUDER_RUN) % attempt)
	else:
		queue.push_front(Strings.put(Strings.world(INTRUDER), {"floor": floor, "room": room}, Strings.LANGUAGES.SOURCE))


## §8у.13: the board still, `text` standing in its middle (no notices, no queue) until shown again or let
## run (still false). Wider than the board it runs instead, round and round; a line shown again while one
## runs (the plan's per cent, the roof's typed signs) runs on from where it was.
## §8ц.2: with `seconds` it is cut into the notices for so long, then they run on; a board still by itself keeps its line.
func show_still(text: String, seconds: float = 0.0) -> void:
	if still and seconds > 0.0 and _cut_left <= 0.0:
		return
	if text != shown and is_inside_tree():
		Events.sfx.emit(&"board_tick", global_position)  # A new line.
	var running := still and _still_runs
	_cut_left = seconds
	still = true
	shown = text
	if material == null:
		return
	var made := message_image(text)
	_message_cols = made[1]
	material.set_shader_parameter(&"message", ImageTexture.create_from_image(made[0]))
	material.set_shader_parameter(&"message_cols", float(_message_cols))
	_still_runs = not fits(text)
	if not _still_runs:
		_scroll = (float(columns) + float(_message_cols)) * 0.5
	elif not running:
		_scroll = 0.0
	material.set_shader_parameter(&"scroll", _scroll)


func _tick_cut(delta: float) -> void:
	if _cut_left <= 0.0:
		return
	_cut_left -= delta
	if _cut_left <= 0.0:
		still = false
		_next()


## True when `text` stands whole on the board (its signs' dots
## no more than its columns).
func fits(text: String) -> bool:
	return text.length() * (GLYPH_COLS + GLYPH_GAP) <= columns


## True while a still line runs (wider than the board).
func still_runs() -> bool:
	return still and _still_runs


## §8у.13: its light flashes `seconds` (the plan done ahead of time).
func flash(seconds: float) -> void:
	_flash_left = seconds


func is_flashing() -> bool:
	return _flash_left > 0.0


## §8яю.2: a beaten boss's last word - still, its light flashing `flash_sec`; no line of show_after's cuts it before
## it is read: `led/last_word_sec`, one wider than the board till its last sign is in.
func last_word(text: String, flash_sec: float) -> void:
	_stand(text, flash_sec)
	_word_left = tuned(&"led/last_word_sec")
	if not fits(text):
		_word_left = maxf(_word_left, float(text.length()) / maxf(chars_per_sec, 0.01))


## §8яю.2: `text` still on the board from now on, its light flashing `flash_sec` as it comes; with a last word on it -
## after that, whichever of the two was told first.
func show_after(text: String, flash_sec: float) -> void:
	_after = text
	_after_flash = flash_sec
	if _word_left <= 0.0:
		_take_after()


func _take_after() -> void:
	_stand(_after, _after_flash)
	after_shown.emit()


## A still line from its own start: one running now does not lend it its place.
func _stand(text: String, flash_sec: float) -> void:
	still = false
	show_still(text)
	flash(flash_sec)


func _tick_word(delta: float) -> void:
	if _word_left <= 0.0:
		return
	_word_left -= delta
	if _word_left <= 0.0 and not _after.is_empty():
		_take_after()


## §8р.2: a reaction to the intruder - first in its queue once a reaction may run
## again (`led/react_cooldown` after the last), in place of one still waiting.
func react(text: String) -> void:
	_reaction = text


## The reaction waiting to run ("" with none).
func reaction_waiting() -> String:
	return _reaction


## §8р.1: its notices those of `set_name` (set_keys()), from a place of them by its seed.
func use_set(set_name: StringName) -> void:
	var lines := set_text(set_name)
	if lines.is_empty():
		return
	notice_set = set_name
	notices = lines
	_notice = _rng.randi_range(0, notices.size() - 1)


## The Housekeeper's notices (every line of a board is Strings.world: Russian in every language).
static func notices_text() -> Array[String]:
	var out: Array[String] = []
	for key in NOTICES:
		out.append(Strings.world(key))
	return out


## §8р.1: the keys of the set `set_name` - LED_<SET>_1, 2... as long as the strings table has them; T1 the
## first four (NOTICES) first; a level's set its lines after them (TierDef.board_more: tier 2's plan boards').
static func set_keys(set_name: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if set_name == T1:
		out.append_array(NOTICES)
	out.append_array(numbered("LED_%s_%%d" % set_name))
	var more := TierDef.more_of(set_name)
	if not more.is_empty():
		out.append_array(numbered(more))
	return out


## The words of the set `set_name`.
static func set_text(set_name: StringName) -> Array[String]:
	var out: Array[String] = []
	for key in set_keys(set_name):
		out.append(Strings.world(key))
	return out


## §8р.2: the keys of a reaction `kind` (REACTS): LED_REACT_<KIND>_1, 2...
static func react_keys(kind: StringName) -> Array[StringName]:
	return numbered("LED_REACT_%s_%%d" % kind)


## The keys `pattern` % 1, 2... that the strings table has, in order.
static func numbered(pattern: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in range(1, SET_MAX + 1):
		var key := StringName(pattern % n)
		if TranslationServer.translate(key) == String(key):
			break
		out.append(key)
	return out


## §8р.3: the leaks open at `count` breakthroughs (LEAKS), in LEAKS' order.
static func leaks_at(count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in LEAKS:
		if LEAKS[key] <= count:
			out.append(key)
	return out


## A knob of §8р by its default (TUNING).
static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## §8яу.37 «Шум»: the boards' noise is on - the psychosis ladder at its step or past it.
static func noise_on() -> bool:
	return PsychosisLive.ladder_step() >= Psychosis.NOISE


## §8яу.37: `text` stuttering once - a word of it said twice, or its first syllable
## («ВЫ-ВЫХОДЫ»), the same for the same text (no chance).
static func stutter(text: String) -> String:
	var words := text.split(" ", false)
	if words.is_empty():
		return text
	var pick := absi(hash(text)) % words.size()
	for shift: int in words.size():
		if words[(pick + shift) % words.size()].length() >= 3:
			pick = (pick + shift) % words.size()
			break
	var word := words[pick]
	var syllable := _first_syllable(word)
	@warning_ignore("integer_division")
	if (absi(hash(text)) / 7) % 2 == 0 and not syllable.is_empty() and syllable.length() < word.length():
		words[pick] = syllable + "-" + word
	else:
		words[pick] = word + " " + word
	return " ".join(words)


static func _first_syllable(word: String) -> String:
	for index: int in word.length():
		if VOWELS.contains(word.substr(index, 1).to_upper()):
			return word.substr(0, index + 1)
	return ""


## §8яу.37: the `index`-th false line of the boards of the set `board_set` (its level's: TierDef.board_noise;
## else T1's): LED_PSY_<SET>_N in turn.
static func noise_line(board_set: StringName, index: int) -> String:
	var tier := TierDef.noise_of(board_set)
	if tier == &"":
		tier = T1
	var keys := numbered("LED_PSY_%s_%%d" % tier)
	if keys.is_empty():
		keys = numbered("LED_PSY_T1_%d")
	if keys.is_empty():
		return Strings.world(&"LED_PSY_T1_1")
	return Strings.world(keys[posmod(index, keys.size())])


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
	leaking = false
	if not _reaction.is_empty() and _react_left <= 0.0:
		# §8р.2: the reaction first, then a pause before the next.
		shown = _reaction
		_reaction = ""
		_react_left = tuned(&"led/react_cooldown")
	elif not queue.is_empty():
		shown = queue.pop_front()
	else:
		var leak := _leak()
		if not leak.is_empty():
			# §8р.3: a leak in place of a notice, the board glitching as it comes.
			shown = leak
			leaking = true
			_hero_glitch = HERO_GLITCH_SEC
		else:
			shown = notices[_notice]
			_notice = (_notice + 1) % notices.size()
	shown = _noisy(shown)
	var made := message_image(shown)
	_message_cols = made[1]
	material.set_shader_parameter(&"message", ImageTexture.create_from_image(made[0]))
	material.set_shader_parameter(&"message_cols", float(_message_cols))
	_scroll = 0.0


## Rules §8ш.7: a leak now - the line running cut, `text` in its place with the leak's glitch (the stray
## thing touched).
func leak_now(text: String) -> void:
	still = false
	shown = text
	leaking = true
	_hero_glitch = HERO_GLITCH_SEC
	if material == null:
		return
	var made := message_image(shown)
	_message_cols = made[1]
	material.set_shader_parameter(&"message", ImageTexture.create_from_image(made[0]))
	material.set_shader_parameter(&"message_cols", float(_message_cols))
	_scroll = 0.0


## §8р.3: a leak's words in place of the next notice - `led/leak_chance` a
## breakthrough, by its own seed; "" with none.
func _leak() -> String:
	# §8х.6: after «остаться» the house has taken its own - no leaks.
	if breakthroughs <= 0 or MetaStore.ending() == MetaStore.ENDING_STAY:
		return ""
	var open := leaks_at(breakthroughs)
	if open.is_empty() or _rng.randf() >= tuned(&"led/leak_chance") * float(breakthroughs):
		return ""
	return Strings.world(open[_rng.randi_range(0, open.size() - 1)])


## §8яу.37 «Шум» (psychosis 20+, the ladder's): each line stutters once
## (stutter()); every `ladder/noise_every`-th a false line of
## LED_PSY_* stands in for `ladder/noise_sec` s, the true one back after it.
func _noisy(text: String) -> String:
	_noise_left = 0.0
	if not noise_on():
		return text
	_noise_changes += 1
	var true_line := stutter(text)
	if _noise_changes % maxi(roundi(tuned(&"ladder/noise_every")), 1) != 0:
		return true_line
	_noise_true = true_line
	_noise_left = maxf(tuned(&"ladder/noise_sec"), 0.0)
	_noise_lines += 1
	return noise_line(notice_set, _noise_lines - 1)


## §8яу.37: true while a false line stands in.
func is_noise_shown() -> bool:
	return _noise_left > 0.0


func _tick_noise(delta: float) -> void:
	if _noise_left <= 0.0:
		return
	_noise_left -= delta
	if _noise_left > 0.0 or still or material == null:
		return
	# The true line where the false one was, running on from where it is.
	shown = _noise_true
	var made := message_image(shown)
	_message_cols = made[1]
	material.set_shader_parameter(&"message", ImageTexture.create_from_image(made[0]))
	material.set_shader_parameter(&"message_cols", float(_message_cols))


func _process(delta: float) -> void:
	_tick_noise(delta)
	_react_left = maxf(_react_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_tick_word(delta)
	_tick_cut(delta)
	if pool != null:
		pool.light_energy = POOL_ENERGY * pool_share * (3.0 if _flash_left > 0.0 else 1.0)
	if still:
		if _still_runs:
			# Wider than the board - round and round, the same line.
			_scroll += delta * chars_per_sec * float(GLYPH_COLS + GLYPH_GAP)
			if _scroll >= float(_message_cols + columns + EMPTY_RUN):
				_scroll = 0.0
			material.set_shader_parameter(&"scroll", _scroll)
		_hero_glitch = maxf(_hero_glitch - delta, 0.0)
		material.set_shader_parameter(&"glitch", 1.0 if _level() >= 1 or _hero_glitch > 0.0 else 0.0)
		material.set_shader_parameter(&"flicker", 1.0 if flickers() else 0.0)
		return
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


func _on_drum_fired(result: ShotResult) -> void:
	if result.outcome == Drum.OUT_GLITCH:
		_hero_glitch = HERO_GLITCH_SEC


func _level() -> int:
	if level_override >= 0:
		return level_override
	if not is_inside_tree():
		return 0
	return PsychosisLive.glitch_level_in(get_tree())
