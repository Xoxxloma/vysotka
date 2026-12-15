## Rules §8г.18-19 (task 12, the author: «главное на стенах, какого-то неона
## добавить»): the rooms' glowing things built in Godot, no new models.
## - A neon sign: its word bent of amber tubes on a wall («КУХНЯ», «ПРАЧЕЧНАЯ»,
##   «ЭТАЖ 3», «ВЫХОДА НЕТ» - never over a way out), letters SIGN_LETTER high
##   so they read from the camera over the room, an amber halo on the wall
##   round them and a short light on it.
## - A hologram of the old power's poster: cold white (the only cold white of
##   the world's tech, the echo of the party's AGI, art bible §2.7) - an
##   emblem of rings and rays (no real symbol), a profile's bust, its slogan;
##   scan lines, a flicker, now and then a torn row.
## - A red beacon by a hazard (a board, a pipe, a gas cylinder, a hole): a lamp
##   under a red glass cap on a bracket glows and blinks, no light on the floor
##   (red on the floor is an enemy's telegraph).
## Each sign and poster lights the wall about it with a short light, no
## shadow, too short to reach the floor (amber lives on the walls, art bible
## §2.7). On psychosis 40+ half of them (by their place) break into static
## ripples now and then; at the hero's glitch all of them at once (NeonGlow).
##
## The first look was game-developer2's (4194d5f); the tubes, the halo, the
## sizes and the cap after the lead's look at the camera (task 12): «неона
## практически не видно».
class_name NeonLook
extends RefCounted

## The world's tech: dim amber (the Housekeeper's eye's).
const AMBER := Color(1.0, 0.62, 0.25)
## The old power's echo only.
const COLD := Color(0.82, 0.9, 1.0)
const BEACON := Palette.DANGER
const SIGNS: Array[String] = ["КУХНЯ", "ПРАЧЕЧНАЯ", "ЭТАЖ 3", "ВЫХОДА НЕТ"]
const NO_WAY_OUT := "ВЫХОДА НЕТ"
## The sign: where its letters' middle hangs on the wall, how high a letter is,
## the gap between letters, the tube's radius, how bright the tube is (over 1:
## the glow of the environment takes it), how far off the wall.
const SIGN_HEIGHT := 2.3
const SIGN_LETTER := 0.42
const SIGN_GAP := 0.13
const SIGN_SPACE := 0.3
const TUBE_RADIUS := 0.024
const TUBE_SIDES := 8
const TUBE_GLOW := 3.2
const TUBE_OUT := 0.05
## The halo on the wall round the word: this much wider and taller, this bright.
const HALO_MARGIN := Vector2(1.1, 0.9)
const HALO_GLOW := 0.55
## Cold white reads far brighter than amber: its tubes and halo at this share.
const COLD_GLOW_SHARE := 0.5
const POSTER_SIZE := Vector2(1.6, 2.2)
const POSTER_HEIGHT := 1.75
const POSTER_GLOW := 2.0
## Two lines: as wide as the poster, its letters a third larger than in one.
const SLOGAN := "ТРУД · ПОРЯДОК\n· ДОМ ·"
## The slogan under the poster: this far under its edge, at most this share of its width.
const SLOGAN_GAP := 0.04
const SLOGAN_WIDTH_SHARE := 1.1
## The light on the wall: this far out of it, this short (it never reaches
## the floor from where it hangs), this strong.
const LIGHT_OUT := 0.3
const LIGHT_RANGE := 2.0
const POSTER_LIGHT_RANGE := 1.6
const LIGHT_ENERGY := 2.2
const BEACON_HEIGHT := 2.4
const BEACON_RADIUS := 0.15
const BEACON_GLOW := 4.0
## A hazard's beacon on the wall over it; a gas cylinder's on its top; a
## hole's on a post at its corner.
const GAS_BEACON_HEIGHT := 1.75
## The beacons standing on a thing that can go (a gas cylinder), and how near the
## thing's place (flat, m) such a beacon is its own.
const ON_THING := &"beacons_on_things"
const ON_THING_REACH := 0.5
const POST_HEIGHT := 0.9
## The letters, a stroke font in a box 1 wide (Ж, Ы, Д wider) and 1.4 high:
## each letter its polylines.
const GLYPH_HEIGHT := 1.4
const GLYPHS: Dictionary = {
	"К": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(1, 1.4), Vector2(0, 0.7), Vector2(1, 0)]],
	"У": [[Vector2(0, 1.4), Vector2(0.5, 0.6)], [Vector2(1, 1.4), Vector2(0.25, 0)]],
	"Х": [[Vector2(0, 1.4), Vector2(1, 0)], [Vector2(1, 1.4), Vector2(0, 0)]],
	"Н": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(1, 0), Vector2(1, 1.4)], [Vector2(0, 0.7), Vector2(1, 0.7)]],
	"Я": [[Vector2(1, 0), Vector2(1, 1.4), Vector2(0.25, 1.4), Vector2(0, 1.2), Vector2(0, 0.9), Vector2(0.25, 0.7), Vector2(1, 0.7)], [Vector2(0.45, 0.7), Vector2(0, 0)]],
	"П": [[Vector2(0, 0), Vector2(0, 1.4), Vector2(1, 1.4), Vector2(1, 0)]],
	"Р": [[Vector2(0, 0), Vector2(0, 1.4), Vector2(0.75, 1.4), Vector2(1, 1.2), Vector2(1, 0.9), Vector2(0.75, 0.7), Vector2(0, 0.7)]],
	"А": [[Vector2(0, 0), Vector2(0.5, 1.4), Vector2(1, 0)], [Vector2(0.2, 0.55), Vector2(0.8, 0.55)]],
	"Ч": [[Vector2(0, 1.4), Vector2(0, 0.95), Vector2(0.25, 0.7), Vector2(1, 0.7)], [Vector2(1, 1.4), Vector2(1, 0)]],
	"Е": [[Vector2(1, 1.4), Vector2(0, 1.4), Vector2(0, 0), Vector2(1, 0)], [Vector2(0, 0.7), Vector2(0.8, 0.7)]],
	"Э": [[Vector2(0, 1.4), Vector2(0.75, 1.4), Vector2(1, 1.15), Vector2(1, 0.25), Vector2(0.75, 0), Vector2(0, 0)], [Vector2(0.3, 0.7), Vector2(1, 0.7)]],
	"Т": [[Vector2(0, 1.4), Vector2(1, 1.4)], [Vector2(0.5, 1.4), Vector2(0.5, 0)]],
	"Ж": [[Vector2(0.65, 0), Vector2(0.65, 1.4)], [Vector2(0, 1.4), Vector2(0.65, 0.7), Vector2(1.3, 1.4)], [Vector2(0, 0), Vector2(0.65, 0.7), Vector2(1.3, 0)]],
	"3": [[Vector2(0, 1.4), Vector2(1, 1.4), Vector2(0.45, 0.8), Vector2(0.75, 0.8), Vector2(1, 0.55), Vector2(1, 0.25), Vector2(0.75, 0), Vector2(0, 0)]],
	"В": [[Vector2(0, 0), Vector2(0, 1.4), Vector2(0.7, 1.4), Vector2(0.92, 1.22), Vector2(0.92, 0.88), Vector2(0.7, 0.72), Vector2(0, 0.72)], [Vector2(0.7, 0.72), Vector2(1, 0.5), Vector2(1, 0.22), Vector2(0.75, 0), Vector2(0, 0)]],
	"Ы": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(0, 0.8), Vector2(0.5, 0.8), Vector2(0.72, 0.6), Vector2(0.72, 0.2), Vector2(0.5, 0), Vector2(0, 0)], [Vector2(1.15, 0), Vector2(1.15, 1.4)]],
	"О": [[Vector2(0.5, 1.4), Vector2(0.25, 1.4), Vector2(0, 1.15), Vector2(0, 0.25), Vector2(0.25, 0), Vector2(0.75, 0), Vector2(1, 0.25), Vector2(1, 1.15), Vector2(0.75, 1.4), Vector2(0.25, 1.4)]],
	"Д": [[Vector2(0, -0.22), Vector2(0, 0.15), Vector2(1.1, 0.15), Vector2(1.1, -0.22)], [Vector2(0.15, 0.15), Vector2(0.3, 1.4), Vector2(0.92, 1.4), Vector2(0.92, 0.15)]],
	# Task 13 (§8д.11): the letters of «КРАСНЫЙ УГОЛОК», «ЖИЛЬЦЫ ПОД ЗАЩИТОЙ»,
	# «СОБЛЮДАЙТЕ ГРАФИК».
	"Б": [[Vector2(1, 1.4), Vector2(0, 1.4), Vector2(0, 0), Vector2(0.75, 0), Vector2(1, 0.22), Vector2(1, 0.56), Vector2(0.75, 0.78), Vector2(0, 0.78)]],
	"Г": [[Vector2(1, 1.4), Vector2(0, 1.4), Vector2(0, 0)]],
	"З": [[Vector2(0, 1.15), Vector2(0.25, 1.4), Vector2(0.75, 1.4), Vector2(1, 1.15), Vector2(1, 0.95), Vector2(0.7, 0.72), Vector2(0.3, 0.72)], [Vector2(0.7, 0.72), Vector2(1, 0.5), Vector2(1, 0.25), Vector2(0.75, 0), Vector2(0.25, 0), Vector2(0, 0.25)]],
	"И": [[Vector2(0, 1.4), Vector2(0, 0), Vector2(1, 1.4), Vector2(1, 0)]],
	"Й": [[Vector2(0, 1.4), Vector2(0, 0), Vector2(1, 1.4), Vector2(1, 0)], [Vector2(0.28, 1.68), Vector2(0.5, 1.56), Vector2(0.72, 1.68)]],
	"Л": [[Vector2(0, 0), Vector2(0.5, 1.4), Vector2(1, 1.4), Vector2(1, 0)]],
	"С": [[Vector2(1, 1.15), Vector2(0.75, 1.4), Vector2(0.25, 1.4), Vector2(0, 1.15), Vector2(0, 0.25), Vector2(0.25, 0), Vector2(0.75, 0), Vector2(1, 0.25)]],
	"Ф": [[Vector2(0.6, -0.1), Vector2(0.6, 1.5)], [Vector2(0.6, 1.2), Vector2(0.2, 1.2), Vector2(0, 1.0), Vector2(0, 0.5), Vector2(0.2, 0.3), Vector2(1.0, 0.3), Vector2(1.2, 0.5), Vector2(1.2, 1.0), Vector2(1.0, 1.2), Vector2(0.6, 1.2)]],
	"Ц": [[Vector2(0, 1.4), Vector2(0, 0.15), Vector2(1, 0.15), Vector2(1, 1.4)], [Vector2(1, 0.15), Vector2(1.14, 0.15), Vector2(1.14, -0.22)]],
	"Щ": [[Vector2(0, 1.4), Vector2(0, 0.15), Vector2(1.2, 0.15), Vector2(1.2, 1.4)], [Vector2(0.6, 1.4), Vector2(0.6, 0.15)], [Vector2(1.2, 0.15), Vector2(1.34, 0.15), Vector2(1.34, -0.22)]],
	"Ь": [[Vector2(0, 1.4), Vector2(0, 0), Vector2(0.75, 0), Vector2(1, 0.22), Vector2(1, 0.56), Vector2(0.75, 0.78), Vector2(0, 0.78)]],
	"Ю": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(0, 0.7), Vector2(0.38, 0.7)], [Vector2(0.62, 0.25), Vector2(0.62, 1.15), Vector2(0.84, 1.4), Vector2(1.08, 1.4), Vector2(1.3, 1.15), Vector2(1.3, 0.25), Vector2(1.08, 0), Vector2(0.84, 0), Vector2(0.62, 0.25)]],
}
## Two lines of a sign (a "\n" in its text): the second this far under the first.
const SIGN_LINE := 0.8
const STATIC := preload("res://art/static_look.gd")
const POSTER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float glitched = 0.0;
uniform float seed = 0.0;
uniform float glow = 2.0;
float ring(vec2 p, float r, float w) { return smoothstep(w, 0.0, abs(length(p) - r)); }
float hash(float n) { return fract(sin(n) * 43758.5453); }
""" + STATIC.GLSL + """
void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 7.0;
	float torn = step(0.93, hash(floor(t * 3.0) + seed)) * step(0.6, hash(floor(uv.y * 24.0) + floor(t * 20.0)));
	uv.x += torn * 0.05 + glitched * 0.03 * sin(uv.y * 80.0 + t * 30.0);
	vec2 e = (uv - vec2(0.5, 0.3)) * vec2(1.0, 1.36);
	float angle = atan(e.y, e.x);
	float rays = smoothstep(0.82, 1.0, cos(angle * 12.0)) * step(0.11, length(e)) * step(length(e), 0.19);
	float emblem = ring(e, 0.2, 0.012) + ring(e, 0.25, 0.006) + smoothstep(0.075, 0.06, length(e)) + rays;
	vec2 h = (uv - vec2(0.5, 0.64)) * vec2(1.0, 1.36);
	float head = smoothstep(0.1, 0.09, length(h * vec2(1.0, 0.85)));
	float bust = smoothstep(0.25, 0.24, length((uv - vec2(0.5, 0.96)) * vec2(0.9, 1.6))) * step(uv.y, 0.93);
	float picture = clamp(emblem + head + bust, 0.0, 1.0);
	float frame = 1.0 - step(0.02, uv.x) * step(uv.x, 0.98) * step(0.02, uv.y) * step(uv.y, 0.98);
	float scan = 0.72 + 0.28 * sin(uv.y * 240.0 - t * 6.0);
	float flicker = 0.82 + 0.18 * step(0.4, hash(floor(t * 13.0) + seed));
	// Task 57: the glitch is static (black-and-white grain), not violet.
	float grain = static_world(static_grain(FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y) / 2.0, TIME, 1.0), 1.0);
	vec3 colour = mix(tint.rgb, glitch_tint.rgb * grain, glitched);
	ALBEDO = colour * (picture * 0.9 + frame * 0.6 + 0.06) * scan * flicker * glow;
}
"""

static var _poster_shader: Shader
static var _halo_texture: GradientTexture2D
## A word's tubes, made once a process: text -> [ArrayMesh, its width].
static var _words: Dictionary = {}


## A neon sign of `text` on a wall, its face out along +Z, of `colour` (amber:
## the Housekeeper's; cold white: the old house's, task 13 §8д.11); a "\n" in it
## puts its rest on a second line under the first, both centred.
static func sign(text: String, seed: int, colour: Color = AMBER) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "NeonSign"
	holder.seed = seed
	var made := word_mesh(text)
	var width: float = made[1]
	var lines := text.count("\n") + 1
	var tall := SIGN_LETTER + SIGN_LINE * (lines - 1)
	var share := COLD_GLOW_SHARE if colour.is_equal_approx(COLD) else 1.0
	var tubes := _glow_material(colour * TUBE_GLOW * share, null)
	var word := MeshInstance3D.new()
	word.name = "Word"
	word.mesh = made[0]
	word.material_override = tubes
	word.position = Vector3(-width * 0.5, SIGN_HEIGHT - SIGN_LETTER * 0.5 + SIGN_LINE * (lines - 1) * 0.5, TUBE_OUT)
	word.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(word)
	var halo_material := _glow_material(colour * HALO_GLOW * share, _halo())
	var quad := QuadMesh.new()
	quad.size = Vector2(width, tall) + HALO_MARGIN
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	halo.mesh = quad
	halo.material_override = halo_material
	halo.position = Vector3(0.0, SIGN_HEIGHT, 0.012)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)
	holder.tubes = tubes
	holder.halo = halo_material
	holder.shaking = word
	holder.add_child(_wall_light(colour, SIGN_HEIGHT, LIGHT_RANGE))
	return holder


## The tubes of `text` (its letters of GLYPHS, unknown ones skipped), from its
## left at x 0, its letters' foot at y 0, and its width: [ArrayMesh, float]. A
## "\n" starts a second line SIGN_LINE under the first; each line is centred on
## the widest.
static func word_mesh(text: String) -> Array:
	if _words.has(text):
		return _words[text]
	var scale := SIGN_LETTER / GLYPH_HEIGHT
	var lines := text.split("\n")
	var widths: Array[float] = []
	for line in lines:
		widths.append(_line_width(line, scale))
	var widest: float = widths.max()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in lines.size():
		var x := (widest - widths[row]) * 0.5
		var y := -SIGN_LINE * row
		for index in lines[row].length():
			var letter := lines[row].substr(index, 1)
			if letter == " " or not GLYPHS.has(letter):
				x += SIGN_SPACE
				continue
			for stroke: Array in GLYPHS[letter]:
				for i in stroke.size() - 1:
					var a: Vector2 = stroke[i]
					var b: Vector2 = stroke[i + 1]
					_tube(tool, Vector3(x + a.x * scale, y + a.y * scale, 0.0), Vector3(x + b.x * scale, y + b.y * scale, 0.0))
			x += _glyph_width(letter) * scale + SIGN_GAP
	tool.generate_normals()
	var made := [tool.commit(), widest]
	_words[text] = made
	return made


static func _line_width(line: String, scale: float) -> float:
	var x := 0.0
	for index in line.length():
		var letter := line.substr(index, 1)
		x += (SIGN_SPACE if letter == " " or not GLYPHS.has(letter) else _glyph_width(letter) * scale + SIGN_GAP)
	return maxf(x - SIGN_GAP, 0.0)


static func _glyph_width(letter: String) -> float:
	var widest := 0.0
	for stroke: Array in GLYPHS[letter]:
		for point: Vector2 in stroke:
			widest = maxf(widest, point.x)
	return widest


## A tube from `a` to `b`, a little longer at both ends so the joints close.
static func _tube(tool: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var along := b - a
	if along.length() < 0.001:
		return
	var way := along.normalized()
	a -= way * TUBE_RADIUS * 0.8
	b += way * TUBE_RADIUS * 0.8
	var side := way.cross(Vector3.BACK)
	if side.length() < 0.01:
		side = way.cross(Vector3.UP)
	side = side.normalized()
	var up := way.cross(side).normalized()
	for k in TUBE_SIDES:
		var t0 := TAU * k / TUBE_SIDES
		var t1 := TAU * (k + 1) / TUBE_SIDES
		var o0 := (side * cos(t0) + up * sin(t0)) * TUBE_RADIUS
		var o1 := (side * cos(t1) + up * sin(t1)) * TUBE_RADIUS
		tool.add_vertex(a + o0)
		tool.add_vertex(b + o0)
		tool.add_vertex(b + o1)
		tool.add_vertex(a + o0)
		tool.add_vertex(b + o1)
		tool.add_vertex(a + o1)


## The old power's hologram poster on a wall, its face out along +Z.
static func poster(seed: int) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "NeonPoster"
	holder.seed = seed
	var material := ShaderMaterial.new()
	material.shader = _shader()
	material.set_shader_parameter(&"tint", COLD)
	material.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	material.set_shader_parameter(&"seed", float(seed % 97))
	material.set_shader_parameter(&"glow", POSTER_GLOW)
	var quad := QuadMesh.new()
	quad.size = POSTER_SIZE
	quad.material = material
	var plane := MeshInstance3D.new()
	plane.name = "Picture"
	plane.mesh = quad
	plane.position = Vector3(0.0, POSTER_HEIGHT, 0.05)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(plane)
	var slogan := Label3D.new()
	slogan.name = "Slogan"
	slogan.text = SLOGAN
	slogan.font_size = 64
	slogan.pixel_size = 0.0065
	slogan.modulate = Color(COLD.r * 2.0, COLD.g * 2.0, COLD.b * 2.0)
	slogan.shaded = false
	slogan.double_sided = false
	slogan.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# Task 13 (the lead's look at the sheet): on the wall right under the poster,
	# no wider than it - it hung lower and off to the side, over the floor.
	# Measured by the font itself: the label has no shape before it is in a tree.
	var font: Font = slogan.font if slogan.font != null else ThemeDB.fallback_font
	var wide := 0.0
	for line in SLOGAN.split("\n"):
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, slogan.font_size).x * slogan.pixel_size)
	if wide > POSTER_SIZE.x * SLOGAN_WIDTH_SHARE:
		slogan.pixel_size *= POSTER_SIZE.x * SLOGAN_WIDTH_SHARE / wide
	slogan.position = Vector3(0.0, POSTER_HEIGHT - POSTER_SIZE.y * 0.5 - SLOGAN_GAP, 0.05)
	holder.add_child(slogan)
	holder.picture = material
	holder.word = slogan
	holder.shaking = plane
	holder.add_child(_wall_light(COLD, POSTER_HEIGHT, POSTER_LIGHT_RANGE))
	return holder


## A red beacon: a bracket, a dark base, its lamp under a red glass cap at
## `height`, blinking; no light.
static func beacon(height: float) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "Beacon"
	holder.blink = true
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.21, 0.23)
	var bracket := BoxMesh.new()
	bracket.size = Vector3(0.08, 0.08, 0.24)
	bracket.material = steel
	var arm := MeshInstance3D.new()
	arm.name = "Bracket"
	arm.mesh = bracket
	arm.position = Vector3(0.0, height, 0.12)
	holder.add_child(arm)
	var disc := CylinderMesh.new()
	disc.top_radius = BEACON_RADIUS * 1.25
	disc.bottom_radius = BEACON_RADIUS * 1.35
	disc.height = 0.05
	disc.material = steel
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = disc
	base.position = Vector3(0.0, height + 0.06, 0.24)
	holder.add_child(base)
	var lamp := SphereMesh.new()
	lamp.radius = BEACON_RADIUS * 0.7
	lamp.height = BEACON_RADIUS * 1.4
	var glow := _glow_material(BEACON * BEACON_GLOW, null)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	lamp.material = glow
	var bulb := MeshInstance3D.new()
	bulb.name = "Lamp"
	bulb.mesh = lamp
	bulb.position = Vector3(0.0, height + 0.13, 0.24)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(bulb)
	var cap := SphereMesh.new()
	cap.radius = BEACON_RADIUS
	cap.height = BEACON_RADIUS * 2.0
	cap.is_hemisphere = true
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(BEACON, 0.35)
	cap.material = glass
	var dome := MeshInstance3D.new()
	dome.name = "Cap"
	dome.mesh = cap
	dome.position = Vector3(0.0, height + 0.085, 0.24)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(dome)
	holder.lamp = glow
	return holder


## The red beacons of `layout`'s hazards under `look`: over each board and pipe
## on its wall, on each gas cylinder, on a post at each hole's corner.
static func beacons(layout: RoomLayout, look: Node3D) -> int:
	var placed := 0
	for at: Vector2 in Array(layout.panels) + Array(layout.pipes):
		var inward := layout.inward_normal(at)
		placed += _put(look, beacon(BEACON_HEIGHT), at, inward)
	for at in layout.gas:
		var on_gas := beacon(GAS_BEACON_HEIGHT)
		# It stands on the cylinder: gone with it (drop_beacons).
		on_gas.add_to_group(ON_THING)
		placed += _put(look, on_gas, at, Vector2(0.0, 1.0))
	for rect in layout.hatches:
		placed += _put(look, beacon(POST_HEIGHT), rect.position, Vector2(0.0, 1.0))
	return placed


## Task 51.6 (the author on build task-50: «после взрыва красная точка над ним
## остаётся»): the thing at `at` (world) is gone - a blown gas cylinder - and the
## beacons that stood on it (ON_THING, within ON_THING_REACH of it, flat) go with
## it. `node`: any node of the scene. Returns how many went.
static func drop_beacons(node: Node, at: Vector3) -> int:
	if node == null or not node.is_inside_tree():
		return 0
	var gone := 0
	for found in node.get_tree().get_nodes_in_group(ON_THING):
		var lamp := found as Node3D
		if lamp == null or lamp.is_queued_for_deletion() or not lamp.is_inside_tree():
			continue
		if Vector2(lamp.global_position.x - at.x, lamp.global_position.z - at.z).length() <= ON_THING_REACH:
			lamp.visible = false
			lamp.queue_free()
			gone += 1
	return gone


static func _put(look: Node3D, node: Node3D, at: Vector2, inward: Vector2) -> int:
	node.name = "Beacon%d" % look.get_child_count()
	node.position = Vector3(at.x, 0.0, at.y)
	if inward != Vector2.ZERO:
		node.rotation.y = atan2(inward.x, inward.y)
	look.add_child(node)
	return 1


## A short light by the wall over a sign or a poster: no shadow, never the floor.
static func _wall_light(colour: Color, height: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "WallLight"
	light.light_color = colour
	light.light_energy = LIGHT_ENERGY
	light.omni_range = minf(reach, height - 0.1)
	light.shadow_enabled = false
	light.light_specular = 0.1
	light.position = Vector3(0.0, height, LIGHT_OUT)
	return light


## An unshaded additive glow of `colour` (over 1: the environment's glow takes
## it), with `texture` for its shape.
static func _glow_material(colour: Color, texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(colour.r, colour.g, colour.b, 1.0)
	if texture != null:
		material.albedo_texture = texture
	return material


## A soft round spot, bright in the middle, nothing at its edge.
static func _halo() -> GradientTexture2D:
	if _halo_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.4, Color(1.0, 1.0, 1.0, 0.45))
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = gradient
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(1.0, 0.5)
		_halo_texture.width = 64
		_halo_texture.height = 64
	return _halo_texture


static func _shader() -> Shader:
	if _poster_shader == null:
		_poster_shader = Shader.new()
		_poster_shader.code = POSTER_CODE
	return _poster_shader
