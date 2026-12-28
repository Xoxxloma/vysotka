## Acceptance helper, rules §10.8 and the art bible §2: the colours of the live scene - read off the
## materials, shaders, textures and pictures, each with its owner (enemy, hero, the three, the world) - and
## the signal each is (red, teal, static, ochre, violet); the signals worn by the wrong owner. test_qa_colors*.
extends "res://tests/qa/qa_base.gd"

const HOLO_FACE := preload("res://art/holo_face.gd")
const HERO := Vector3(-3.0, 0.0, 2.0)
const RED := &"red"
const TEAL := &"teal"
const VIOLET := &"violet"
## Not a signal of the three, but the elite's alone (rules 7, 10.8: «золото, которого нет больше нигде»).
const GOLD := &"gold"
const SIGNALS: Array[StringName] = [RED, TEAL, VIOLET, GOLD]
## Who may wear each signal colour (rules 10.8). The dash charges and the caption
## naming a module the hero fired are his own; the caption «СБОЙ» is the glitch.
## The shooter's rivets outlive it, beside the enemies: «danger».
## Rules 7 (D-043): no gold; the elite and its caption red.
const ALLOWED_TASK_6: Dictionary[StringName, Array] = {
	RED: [&"enemy", &"elite", &"health", &"danger", &"caption:elite"],
	# §8ya-d.1: the next chamber's mark over the hero - its family's colour: the hero's teal, the technics'
	# amber (no signal); an overclocked one's edge the glitch's static (§8яу.6).
	TEAL: [&"hero", &"hero_effect", &"drum", &"drum_overclock", &"dash", &"grab", &"caption:module", &"chamber_mark"],
	VIOLET: [],  # The glitch is static, no hue; violet nobody's.
	# §8и.6: the warm ochre is the sign of our own - the three allies' (all they wear and their lamps; §8к.6:
	# no outline, the warm of their clothes); nobody else's.
	GOLD: [&"ally"],
}
## The groups of the basement's three (§8и: the place and the figure, whichever of
## the two the code has) and of the talk's panel, which speaks for them (its name in
## their ochre, Palette.ALLY).
const ALLY_GROUPS: Array[StringName] = [&"allies", &"basement_allies", &"ally_figures", &"talk_panel"]


## Rules §8як.8: health the hero's teal (its arc, its dark back, its number on the plate; red at 25 % and
## under); the psychosis an arc drawn, not a scale of ColorRects.
const PANEL := "class_name PsychosisArc"


## Who may wear each signal: rules 7; the gold band the allies' (§8и.6); with the panel (§8як.8) the health
## teal too.
func allowed() -> Dictionary[StringName, Array]:
	var out := ALLOWED_TASK_6.duplicate(true)
	(out[TEAL] as Array).append(&"health")
	# §8б.7: the augmentation's container glows teal - into his drum.
	(out[TEAL] as Array).append(&"find")
	# The cassette's model keeps its own picture, its core a sand gold; the game closes its window with dark glass
	# (FindLook.GLASS_NAME), so that gold is never seen - read only while the glass is on it (owner_of).
	(out[GOLD] as Array).append(&"find_glazed")
	return out

## The look of a character (D-037), or null.
static func look_of(character: Node) -> CharacterVisual:
	if not is_instance_valid(character):
		return null
	for found in character.find_children("Look", "", true, false):
		if found is CharacterVisual:
			return found
	return null


## True when the character wears its model (not the capsule).
static func has_model(character: Node) -> bool:
	var look := look_of(character)
	return look != null and look.has_model()


## The share of a picture's points that may read as a signal and still be no
## signal: a few specks of the compression (measured: see the report).
const SPECKS_SHARE := 0.0005
const SIGNAL_PROBES: Dictionary[StringName, Color] = {
	RED: Color(0.8, 0.1, 0.1), TEAL: Color(0.1, 0.6, 0.6), VIOLET: Color(0.55, 0.2, 0.8), GOLD: Color(0.85, 0.7, 0.15),
}

## A sample standing for the pixels the toon shader shows as a red or a teal signal.
const TOON_RED := Color(0.8, 0.1, 0.1)
const TOON_TEAL := Color(0.1, 0.6, 0.6)

## Colours that wear a signal where they must not: "state: owner path source colour".
var _wrong: PackedStringArray = []
## Materials whose colour this test cannot read (a shader).
var _unreadable: PackedStringArray = []
## §8як.11: SeeThrough's shaders' code by its script's constants (read once; its class may not be in
## the code yet - then none).
var _see_through_codes: Dictionary = {}


## The freight lift's art/lift_cut.gdshader - a StandardMaterial3D's look dissolving over 2 m: its colour
## albedo_color (x albedo_texture with use_texture), its glow emission_color x emission_energy. False for any other
## shader.
const LIFT_CUT := "res://art/lift_cut.gdshader"


func _lift_cut_colours(material: ShaderMaterial, found: Array[Array]) -> bool:
	if material.shader == null or material.shader.resource_path != LIFT_CUT:
		return false
	var tint: Variant = shader_value(material, &"albedo_color")
	var colour: Color = tint if tint is Color else Color.WHITE
	var texture := material.get_shader_parameter(&"albedo_texture") as Texture2D
	if bool(shader_value(material, &"use_texture")) and texture != null:
		var mean := texture_mean(texture)
		found.append(["lift", mean * colour if mean.a >= 0.0 else colour])
		var read := picture_read(texture, colour)
		for signal_name: StringName in SIGNALS:
			if float(read.get(signal_name, 0)) / float(read["total"]) > SPECKS_SHARE:
				found.append(["lift picture signal", SIGNAL_PROBES[signal_name]])
	else:
		found.append(["lift", colour])
	var glow: Variant = shader_value(material, &"emission_color")
	if glow is Color and float(shader_value(material, &"emission_energy")) > 0.0:
		found.append(["lift emission", glow])
	return true


## Rules §8ям.6 and §8ял.9 (CapitalPit, under every pit of tier 2): art/capital_pit.gdshader - the well under a
## pit's steel edge, its slab, walls and floor by slab_color, wall_color, floor_color, mixed with the grey `grain`
## (CapitalPit.grain()); no emission. False for any other shader.
const CAPITAL_PIT := "res://art/capital_pit.gdshader"


## A find's hologram (FindLook's find_holo: its picture's brightness in one colour) and a kit's TV face
## (HoloFace, its shader by its code): their tint.
func _find_holo_colours(material: ShaderMaterial, found: Array[Array]) -> bool:
	if material.shader == null or (material.shader.resource_path != "res://pickups/find_holo.gdshader" and material.shader.code != HOLO_FACE.SHADER):
		return false
	found.append(["holo", shader_value(material, &"tint")])
	return true


## A scene's scan begins: nothing found wrong or unreadable yet.
func _fresh_scan() -> void:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()


func _capital_pit_colours(material: ShaderMaterial, found: Array[Array]) -> bool:
	if material.shader == null or material.shader.resource_path != CAPITAL_PIT:
		return false
	for key: StringName in [&"slab_color", &"wall_color", &"floor_color"]:
		var value: Variant = shader_value(material, key)
		if value is Vector3:
			value = Color((value as Vector3).x, (value as Vector3).y, (value as Vector3).z)
		found.append(["pit well %s" % key, value if value is Color else Color.WHITE])
	var grain := material.get_shader_parameter(&"grain") as Texture2D
	if grain != null:
		var read := picture_read(grain, Color.WHITE)
		for signal_name: StringName in SIGNALS:
			if float(read.get(signal_name, 0)) / float(maxi(int(read.get("total", 1)), 1)) > SPECKS_SHARE:
				found.append(["pit well grain signal", SIGNAL_PROBES[signal_name]])
	return true


## §8як.18: AuraLook's shaders' code - {"ring", "glow"}; {} before its class.
var _aura: Dictionary = {}
var _aura_read := false


func _aura_codes() -> Dictionary:
	if not _aura_read:
		_aura_read = true
		# The aura's pluses inside the ring (aura_pluses.gd), by their `color`.
		for row: Array in [["ring", "aura_look", "RING_SHADER"], ["glow", "aura_look", "GLOW_SHADER"], ["pluses", "aura_pluses", "SHADER"]]:
			var path := "res://art/%s.gd" % row[1]
			var code: Variant = (load(path) as Script).get_script_constant_map().get(row[2]) if ResourceLoader.exists(path) else null
			if code is String:
				_aura[row[0]] = code
	return _aura


## §8як.13: EnemyLine's shaders' code by its script's constants - {"mask", "line"}; {} before its class.
var _enemy_line: Dictionary = {}
var _enemy_line_read := false


func _enemy_line_codes() -> Dictionary:
	if not _enemy_line_read:
		_enemy_line_read = true
		var path := "res://art/enemy_line.gd"
		if ResourceLoader.exists(path):
			var consts: Dictionary = (load(path) as Script).get_script_constant_map()
			if consts.get("MASK_SHADER") is String and consts.get("LINE_SHADER") is String:
				_enemy_line = {"mask": consts["MASK_SHADER"], "line": consts["LINE_SHADER"]}
	return _enemy_line


## "body" (an enemy seen through a column), "mask" (a column's mark), "zone" (a telegraph's pass) or "".
func _see_through(code: String) -> String:
	if _see_through_codes.is_empty():
		_see_through_codes[&"_read"] = true
		var path := "res://art/see_through.gd"
		if ResourceLoader.exists(path):
			var consts: Dictionary = (load(path) as Script).get_script_constant_map()
			for pair: Array in [["body", "BODY_SHADER"], ["mask", "COLUMN_MASK_SHADER"], ["zone", "ZONE_SHADER"]]:
				if consts.get(pair[1]) is String:
					_see_through_codes[pair[0]] = consts[pair[1]]
	for kind: Variant in _see_through_codes:
		if kind is String and String(_see_through_codes[kind]) == code:
			return String(kind)
	return ""
## toon_read() per picture and tint: the pictures are large, the scans many.
var _toon_cache: Dictionary[String, Dictionary] = {}


## The signal a colour is, or &"" for a neutral one. The bands are wide on
## purpose; a colour too grey, too dark or too clear to read as a colour is neutral.
static func signal_of(color: Color) -> StringName:
	if color.a < 0.15 or color.s < 0.35 or color.v < 0.12:
		return &""
	if color.h < 0.04 or color.h > 0.96:
		return RED
	if color.h >= 0.42 and color.h <= 0.56:
		return TEAL
	if color.h >= 0.68 and color.h <= 0.9:
		return VIOLET
	# The ochre of our own 0.10-0.145 (rules 8як.14, the art bible §2 after 1a01a76: the pure yellow of
	# the stripes and the shock-worker's pack, 0.15-0.17, is no signal).
	if color.h >= 0.1 and color.h <= 0.145 and color.s >= 0.6 and color.v >= 0.6:
		return GOLD
	return &""


## The least difference of a picture's point's channels (saturation by value) the eye reads as a hue.
const PICTURE_CHROMA := 0.15


## The signal a point of a model's picture shows: signal_of, but &"" for a point next to black or grey - the pictures
## lie compressed (engineering.md §11.5), a point off by up to 0.04 a channel: a near-black brown's hue turns red or
## teal with no eye to see it.
static func signal_in_picture(color: Color) -> StringName:
	return signal_of(color) if color.s * color.v >= PICTURE_CHROMA else &""


## Collects the colours of the scene, checks every signal against its owner and returns them.
func _scan(state: String) -> Array[Dictionary]:
	var found := samples(main)
	for sample in found:
		var signal_name := signal_of(sample["color"])
		if signal_name == &"":
			continue
		if not allowed()[signal_name].has(sample["owner"]):
			var line := "%s: %s %s on %s (%s %s)" % [state, signal_name, sample["source"], sample["path"], sample["owner"], sample["color"]]
			if not _wrong.has(line):
				_wrong.append(line)
	return found


func _report() -> void:
	for line in _wrong.slice(0, 12):
		failures.append("§10.8 a signal colour where it does not belong: " + line)
	check(_wrong.is_empty(), "§10.8 red, teal and violet are worn only by their owners (%d wrong)" % _wrong.size())
	for line in _unreadable.slice(0, 6):
		failures.append("§10.8 a colour this test cannot read: " + line)
	check(_unreadable.is_empty(), "§10.8 every material of the scene has a colour this test can read (a shader would need a check of its own)")


## The corner radii of a chamber of the drum widget, as it is drawn.
static func _corners(widget: DrumWidget, chamber: int) -> Array[int]:
	var box := widget.chamber_node(chamber).get_theme_stylebox(&"panel") as StyleBoxFlat
	if box == null:
		return []
	return [box.corner_radius_top_left, box.corner_radius_top_right, box.corner_radius_bottom_right, box.corner_radius_bottom_left]


## Every colour a visible node of `root` is given: {node, path, owner, source, color}.
func samples(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "", true, false))
	for node in nodes:
		if node is Node3D and not (node as Node3D).is_visible_in_tree():
			continue
		if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
			continue
		var found: Array[Array] = []
		if node is GeometryInstance3D:
			_material_colours(node as GeometryInstance3D, found)
		if node is Decal:
			_decal_colours(node as Decal, found)
		if node is Label3D:
			found.append(["label3d", (node as Label3D).modulate])
			if (node as Label3D).outline_size > 0:
				found.append(["label3d outline", (node as Label3D).outline_modulate])
		if node is SpriteBase3D:
			found.append(["sprite", (node as SpriteBase3D).modulate])
		if node is Light3D and (node as Light3D).light_energy > 0.0:
			found.append(["light", (node as Light3D).light_color])
		if node is Label:
			found.append(["font", (node as Label).get_theme_color(&"font_color")])
		if node is Button:
			found.append(["font", (node as Button).get_theme_color(&"font_color")])
		if node is ColorRect:
			found.append(["rect", (node as ColorRect).color])
		if node is Control:
			for box_name: StringName in [&"panel", &"fill", &"background", &"normal"]:
				if not (node as Control).has_theme_stylebox(box_name):
					continue
				var box := (node as Control).get_theme_stylebox(box_name) as StyleBoxFlat
				if box == null:
					continue
				found.append(["%s bg" % box_name, box.bg_color])
				if box.border_width_left + box.border_width_top + box.border_width_right + box.border_width_bottom > 0:
					found.append(["%s border" % box_name, box.border_color])
		if node is CanvasItem and (node as CanvasItem).self_modulate != Color.WHITE:
			found.append(["self_modulate", (node as CanvasItem).self_modulate])
		if node is CanvasItem and (node as CanvasItem).modulate != Color.WHITE:
			found.append(["modulate", (node as CanvasItem).modulate])
		if node is WorldEnvironment and (node as WorldEnvironment).environment != null:
			var environment := (node as WorldEnvironment).environment
			found.append(["background", environment.background_color])
			found.append(["ambient", environment.ambient_light_color])
		for entry in found:
			out.append({"node": node, "path": str(root.get_path_to(node)), "owner": owner_of(node), "source": entry[0], "color": entry[1]})
	return out


## The colours of what a mesh shows: its override, or else its surfaces; with the
## vertex colours when the material paints with them.
func _material_colours(geometry: GeometryInstance3D, found: Array[Array]) -> void:
	var materials: Array[Material] = []
	var mesh: Mesh = (geometry as MeshInstance3D).mesh if geometry is MeshInstance3D else null
	if geometry.material_override != null:
		materials.append(geometry.material_override)
	elif mesh != null:
		for surface in mesh.get_surface_count():
			var surface_material: Material = (geometry as MeshInstance3D).get_surface_override_material(surface)
			materials.append(surface_material if surface_material != null else mesh.surface_get_material(surface))
	if geometry.material_overlay != null:
		materials.append(geometry.material_overlay)
	for material in materials:
		if material == null:
			continue
		var base := material as BaseMaterial3D
		if base == null:
			# The hero seen through the crowd: a copy of his mesh, one colour in the shader's `color`.
			var xray := material as ShaderMaterial
			if xray != null and xray.shader != null and xray.shader.code == HeroLook.XRAY_SHADER:
				found.append(["xray", xray.get_shader_parameter(&"color")])
				continue
			# §8як.11 (SeeThrough): an enemy behind a column - a copy of its mesh in one colour (`color`), the
			# enemy's; a column's mark writes the stencil only (ALPHA 0, nothing drawn).
			if xray != null and xray.shader != null:
				var through := _see_through(xray.shader.code)
				if through == "body":
					found.append(["through a column", xray.get_shader_parameter(&"color")])
					continue
				if through == "mask":
					continue
			# An outline laid over a mesh (material_overlay with the toon's ink shader -
			# §8и.6's ochre of the allies, which §8к.6 took away): its ink colour.
			if xray != null and xray.shader == ArtToon.INK_SHADER:
				found.append(["ink overlay", shader_value(xray, &"ink_color")])
				continue
			if _neon_colours(material, found):
				continue
			if xray != null and (_lift_cut_colours(xray, found) or _capital_pit_colours(xray, found) or _find_holo_colours(xray, found)):
				continue
			# §8як.18 (AuraLook): the healer's ring (its ring_color) and an enemy's glow in the aura
			# (glow_color, a material_overlay) - red, the enemy's.
			if xray != null and xray.shader != null:
				var part: Variant = _aura_codes().find_key(xray.shader.code)
				if part != null:
					found.append(["aura %s" % part, shader_value(xray, {"ring": &"ring_color", "glow": &"glow_color", "pluses": &"color"}[part])])
					continue
				# Tier 2's conveyors (Conveyor.RIB_SHADER): the belt and its ribs by their colours.
				if xray.shader.code == _belt_code():
					found.append(["belt", shader_value(xray, &"belt_color")])
					found.append(["belt rib", shader_value(xray, &"rib_color")])
					continue
			if not _toon_colours(geometry, material, found):
				_unreadable.append("%s (%s)" % [main.get_path_to(geometry), material.get_class()])
			continue
		if base.albedo_texture != null:
			# A textured material: albedo_color only tints the picture. The tone is the
			# mean of the picture times the tint.
			var mean := texture_mean(base.albedo_texture)
			if mean.a < 0.0:
				_unreadable.append("%s (the picture of its texture cannot be read)" % main.get_path_to(geometry))
			else:
				found.append(["texture", mean * base.albedo_color])
				# The picture is drawn as it is: a signal in its points is worn by its owner.
				# The props on the obstacles have a test of their own (test_the_props_...).
				if str(main.get_path_to(geometry)).contains("/Look/Obstacle"):
					continue
				var read := picture_read(base.albedo_texture, base.albedo_color)
				for signal_name: StringName in SIGNALS:
					if float(read.get(signal_name, 0)) / float(read["total"]) > SPECKS_SHARE:
						found.append(["picture signal", SIGNAL_PROBES[signal_name]])
		elif base.vertex_color_use_as_albedo and mesh != null:
			var tints: Dictionary[Color, bool] = {}
			for surface in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(surface)
				if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
					for tint: Color in arrays[Mesh.ARRAY_COLOR]:
						tints[Color(snappedf(tint.r, 0.01), snappedf(tint.g, 0.01), snappedf(tint.b, 0.01), snappedf(tint.a, 0.01))] = true
			for tint: Color in tints:
				found.append(["vertex", tint * base.albedo_color])
		else:
			found.append(["albedo", base.albedo_color])
		if base.emission_enabled:
			found.append(["emission", base.emission])


## The spot under a character's feet (D-037, rules 10.8): a Decal whose picture is
## a radial gradient; its colour is the gradient's at the centre, times modulate.
func _decal_colours(decal: Decal, found: Array[Array]) -> void:
	for entry: Array in [["spot", decal.texture_albedo], ["spot emission", decal.texture_emission]]:
		var texture := entry[1] as Texture2D
		if texture == null:
			continue
		var gradient := texture as GradientTexture2D
		if gradient != null and gradient.gradient != null:
			found.append([entry[0], gradient.gradient.sample(0.0) * decal.modulate])
		else:
			var mean := texture_mean(texture)
			if mean.a < 0.0:
				_unreadable.append("%s (the picture of the decal cannot be read)" % main.get_path_to(decal))
			else:
				found.append([entry[0], mean * decal.modulate])


## The shaders of the neon, the posters and the hologram (NeonKits' screen and stripes, NeonLook's poster,
## Hologram's figure and beam; §8е: LedBoard's board, NeonPuddle's puddle; LightPoster's picture, tube and halo -
## read when their scripts are there) - their code as the scripts hold it (the constants ending in _CODE).
var _neon_codes: PackedStringArray = []
## The group of the LED boards in a room (§8е.3).
const LED_BOARDS := &"led_boards"
## Rules §8ya-b.8: the folder of the chambers' shaders, and the group of the effects that are the glitch's (the
## discharges, wherever they hang).
const FX_SHADERS := "res://drum/fx"
const GLITCH_FX := &"glitch_fx"
## Rules §8ya-v.3a: the group of the controller's marks («БРАК») - a danger.
const DEFECT_MARKS := &"defect_marks"


func _neon_shader_codes() -> PackedStringArray:
	if _neon_codes.is_empty():
		for path: String in ["res://art/neon_kits.gd", "res://art/neon_look.gd", "res://art/hologram.gd", "res://art/neon_glow.gd", "res://art/led_board.gd", "res://art/neon_puddle.gd", "res://art/light_poster.gd"]:
			if not ResourceLoader.exists(path):
				continue
			var constants := (load(path) as GDScript).get_script_constant_map()
			for key: String in constants:
				if key.ends_with("_CODE") and constants[key] is String:
					_neon_codes.append(constants[key])
		# Rules §8ya-b.8: the chambers' own shaders - every .gdshader in FX_SHADERS (the air's warp of the
		# wave, the canister's fire); their colour parameters read as the neon's.
		if DirAccess.dir_exists_absolute(FX_SHADERS):
			for file in DirAccess.get_files_at(FX_SHADERS):
				if file.ends_with(".gdshader"):
					var shader := load(FX_SHADERS.path_join(file)) as Shader
					if shader != null:
						_neon_codes.append(shader.code)
		# Rules §8яяг: the standing tongues of «Керогаз»'s pool (drum/fire_pool_look.gd), the enemies' fire's shader.
		_neon_codes.append((load("res://enemies/fx/flame_tongue.gdshader") as Shader).code)
		if _neon_codes.is_empty():
			_neon_codes.append("")
	return _neon_codes


## The conveyor's belt shader's code (rooms/conveyor.gd RIB_SHADER), "" without it.
func _belt_code() -> String:
	var path := "res://rooms/conveyor.gd"
	if not ResourceLoader.exists(path):
		return ""
	return String((load(path) as Script).get_script_constant_map().get("RIB_SHADER", ""))


## The colours a neon's, a poster's, the hologram's or the LED board's shader is given (§8е): its colour
## parameters but the glitch's; with its glitch on, the glitch's tint. The glitch's switch is a number named
## `violet` (the neon) or `glitch` (the board); its tint a colour named with "glitch" or `violet` (the board's).
## Their own looks are checked by their own suites. False for any other shader.
func _neon_colours(material: Material, found: Array[Array]) -> bool:
	var shader_material := material as ShaderMaterial
	if shader_material == null or shader_material.shader == null or shader_material.shader.code.is_empty():
		return false
	if not _neon_shader_codes().has(shader_material.shader.code):
		return false
	var glitch_on := false
	for key: StringName in [&"glitched", &"glitch"]:
		var switch: Variant = shader_value(shader_material, key)
		if (switch is float or switch is int) and float(switch) > 0.5:
			glitch_on = true
	var tint_found := false
	for uniform: Dictionary in shader_material.shader.get_shader_uniform_list():
		var name := String(uniform["name"])
		var value: Variant = shader_value(shader_material, StringName(name))
		if not value is Color:
			continue
		if name.contains("glitch"):
			if glitch_on:
				found.append(["shader glitch", value])
				tint_found = true
		else:
			found.append(["shader", value])
	if glitch_on and not tint_found:
		found.append(["shader glitch", Palette.GLITCH])
	return true


## A character's toon material (D-037, art/toon.gd): its colour is read by its
## parameters. The tone: the mean of albedo_texture times albedo_color. The
## signals: the pixels the shader keeps as they are and lights from within - a hue
## within hue_width of red_hue or teal_hue, saturation over signal_saturation and
## value over signal_value (toon.gdshader) - one sample of each kind found. The ink
## of the outline (next_pass) too. False for any other shader.
func _toon_colours(geometry: GeometryInstance3D, material: Material, found: Array[Array]) -> bool:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return false
	var tint: Color = shader_value(toon, &"albedo_color")
	var texture := toon.get_shader_parameter(&"albedo_texture") as Texture2D
	if not bool(shader_value(toon, &"use_texture")) or texture == null:
		found.append(["toon", tint])
	else:
		var read := toon_read(toon, texture, tint)
		if read.is_empty():
			_unreadable.append("%s (the picture of its toon material cannot be read)" % main.get_path_to(geometry))
		else:
			found.append(["toon", read["mean"]])
			if int(read["red"]) > 0:
				found.append(["toon signal", TOON_RED])
			if int(read["teal"]) > 0:
				found.append(["toon signal", TOON_TEAL])
	# Its emission map (the map x emission_energy added to EMISSION, no tint): a share of a signal's colour on
	# it is the material's signal, its owner's to wear.
	var map := toon.get_shader_parameter(&"emission_map") as Texture2D
	if map != null and bool(shader_value(toon, &"use_emission_map")) and float(shader_value(toon, &"emission_energy")) > 0.0:
		var glow := picture_read(map, Color.WHITE)
		if glow.is_empty() or map.get_image() == null:
			_unreadable.append("%s (the picture of its emission map cannot be read)" % main.get_path_to(geometry))
		else:
			for signal_name: StringName in SIGNALS:
				if float(glow.get(signal_name, 0)) / float(glow["total"]) > SPECKS_SHARE:
					found.append(["toon emission", SIGNAL_PROBES[signal_name]])
	var ink := toon.next_pass as ShaderMaterial
	if ink != null:
		if ink.shader == ArtToon.INK_SHADER:
			found.append(["ink", shader_value(ink, &"ink_color")])
		elif not _silhouette_line(geometry, ink, found):
			_unreadable.append("%s (%s after the toon)" % [main.get_path_to(geometry), ink.get_class()])
	return true


## §8яд.5г: the hero's toon followed by his mask (HeroLook's MASK_SHADER - the stencil only, nothing drawn:
## ALPHA 0) and then his silhouette line (OUTLINE_SHADER): the line's colour, as "line". False for any other pass.
## §8як.13 (EnemyLine): an enemy's the same - its mask (EnemyLine.MASK_SHADER) and its red line (LINE_SHADER).
func _silhouette_line(geometry: GeometryInstance3D, mask: ShaderMaterial, found: Array[Array]) -> bool:
	if mask.shader == null:
		return false
	var enemy := _enemy_line_codes()
	var line_code := ""
	if mask.shader.code == HeroLook.MASK_SHADER:
		line_code = HeroLook.OUTLINE_SHADER
	elif enemy.has("mask") and mask.shader.code == String(enemy["mask"]):
		line_code = String(enemy.get("line", ""))
	else:
		return false
	var line := mask.next_pass as ShaderMaterial
	if line == null:
		return true
	if line.shader == null or line.shader.code != line_code:
		_unreadable.append("%s (%s after its mask)" % [main.get_path_to(geometry), line.get_class()])
		return true
	found.append(["line", shader_value(line, &"line_color")])
	return true


## toon.gdshader's hue_window(): 1 at `centre`, 0 beyond `width`, on the circle of hues.
static func hue_window(hue: float, centre: float, width: float) -> float:
	var distance := absf(fposmod(hue - centre + 0.5, 1.0) - 0.5)
	return 1.0 - smoothstep(width * 0.6, width, distance)


## A parameter of a shader material, or else the default its shader's source
## gives it (`uniform <type> <name> ... = <value>;`: the headless renderer keeps
## no defaults). Null when neither says.
static func shader_value(material: ShaderMaterial, key: StringName) -> Variant:
	var value: Variant = material.get_shader_parameter(key)
	if value != null:
		return value
	var pattern := RegEx.create_from_string(r"uniform\s+(\w+)\s+%s\s*(?::[^=;]*)?=\s*([^;]+);" % key)
	var found := pattern.search(material.shader.code)
	if found == null:
		return null
	var text := found.get_string(2).strip_edges()
	match found.get_string(1):
		"float":
			return text.to_float()
		"int":
			return text.to_int()
		"bool":
			return text == "true"
		"vec3", "vec4":
			var numbers := text.substr(text.find("(") + 1).trim_suffix(")").split(",")
			var parts: Array[float] = []
			for number in numbers:
				parts.append(number.strip_edges().to_float())
			if parts.size() == 1:
				parts = [parts[0], parts[0], parts[0], parts[0]]
			return Color(parts[0], parts[1], parts[2], parts[3] if parts.size() > 3 else 1.0)
	return null


## What the toon shader makes of a picture (cached per picture and tint):
## {mean, red, teal, total} - the mean colour and how many of `total` samples
## (a 128 x 128 grid) it shows more as a red or a teal signal than as grey (the
## shader's weight at least 0.5). Empty when unreadable. The tint multiplies the
## picture as it is stored (sRGB); the shader multiplies in linear light - the
## same for the white tint the models have.
func toon_read(toon: ShaderMaterial, texture: Texture2D, tint: Color) -> Dictionary:
	var key := "%d %s" % [texture.get_instance_id(), tint]
	if _toon_cache.has(key):
		return _toon_cache[key]
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {}
	if image.is_compressed():
		image.decompress()
	var red_hue: float = shader_value(toon, &"red_hue")
	var teal_hue: float = shader_value(toon, &"teal_hue")
	var width: float = shader_value(toon, &"hue_width")
	var saturation: float = shader_value(toon, &"signal_saturation")
	var value: float = shader_value(toon, &"signal_value")
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	var counts := {"red": 0, "teal": 0, "total": 0}
	var step_x := maxi(image.get_width() / 128, 1)
	var step_y := maxi(image.get_height() / 128, 1)
	for y in range(0, image.get_height(), step_y):
		for x in range(0, image.get_width(), step_x):
			var pixel := image.get_pixel(x, y) * tint
			sum += pixel
			counts["total"] += 1
			# The shader's weight of a signal (toon.gdshader, fragment): how much of the
			# pixel it shows as it is, lit from within, instead of the grey of the patch.
			var strength := smoothstep(saturation - 0.1, saturation + 0.1, pixel.s) * smoothstep(value - 0.08, value + 0.08, pixel.v)
			if strength * hue_window(pixel.h, red_hue, width) >= 0.5:
				counts["red"] += 1
			elif strength * hue_window(pixel.h, teal_hue, width) >= 0.5:
				counts["teal"] += 1
	var read := {"mean": sum / float(counts["total"]), "red": counts["red"], "teal": counts["teal"], "total": counts["total"]}
	_toon_cache[key] = read
	return read


## How many points of a picture (a 128 x 128 grid, times the tint) read as each
## signal (signal_of), of `total`; cached per picture and tint.
func picture_read(texture: Texture2D, tint: Color) -> Dictionary:
	var key := "picture %d %s" % [texture.get_instance_id(), tint]
	if _toon_cache.has(key):
		return _toon_cache[key]
	var read := {"total": 0}
	var image := texture.get_image()
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		var step_x := maxi(image.get_width() / 128, 1)
		var step_y := maxi(image.get_height() / 128, 1)
		for y in range(0, image.get_height(), step_y):
			for x in range(0, image.get_width(), step_x):
				read["total"] += 1
				var signal_name := signal_of(image.get_pixel(x, y) * tint)
				if signal_name != &"":
					read[signal_name] = int(read.get(signal_name, 0)) + 1
	read["total"] = maxi(int(read["total"]), 1)
	_toon_cache[key] = read
	return read


## The mean colour of a texture's picture, sampled on a 32 x 32 grid; alpha -1 when
## the picture cannot be read.
static func texture_mean(texture: Texture2D) -> Color:
	# A gradient's picture (the soft contact shadow under a kit or an assembly, Kit's
	# Contact) is drawn by the renderer: read its colours themselves, 16 along it.
	var gradient: Gradient = null
	if texture is GradientTexture2D:
		gradient = (texture as GradientTexture2D).gradient
	elif texture is GradientTexture1D:
		gradient = (texture as GradientTexture1D).gradient
	if gradient != null:
		var sum := Color(0.0, 0.0, 0.0, 0.0)
		for i in 16:
			sum += gradient.sample(float(i) / 15.0)
		return sum / 16.0
	var image := texture.get_image()
	if image == null or image.is_empty():
		return Color(0.0, 0.0, 0.0, -1.0)
	if image.is_compressed():
		image.decompress()
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	var count := 0
	var step_x := maxi(image.get_width() / 32, 1)
	var step_y := maxi(image.get_height() / 32, 1)
	for y in range(0, image.get_height(), step_y):
		for x in range(0, image.get_width(), step_x):
			sum += image.get_pixel(x, y)
			count += 1
	return sum / float(count)


## Whether `node` is in the dialogue's window (TalkPanel).
static func _in_talk_panel(node: Node) -> bool:
	var walker := node.get_parent()
	while walker != null:
		if String(walker.name) == "TalkPanel":
			return true
		walker = walker.get_parent()
	return false


## True for a find's model under its window's glass (FindLook.model): its picture, not the glass or the core's band.
static func _under_find_glass(walker: Node) -> bool:
	var holder := walker.get_parent()
	return holder != null and holder.has_meta(&"find") and holder.has_node(NodePath(FindLook.GLASS_NAME)) \
			and walker.name != FindLook.GLASS_NAME and walker.name != &"Core"


## Who a node belongs to.
func owner_of(node: Node) -> StringName:
	var walker := node
	while walker != null and walker != main:
		if walker is Rivet or walker is FireBottle or walker is FirePuddle:
			return &"danger"
		# Rules §8ya-b.3, 8: the discharges are the glitch's, even under the hero's effects.
		if walker.is_in_group(GLITCH_FX):
			return &"glitch"
		# Rules §8ya-v.3a: the controller's «БРАК» over the hero (Inspector.Mark, his sibling in the room) is a
		# danger's red.
		if walker.is_in_group(DEFECT_MARKS):
			return &"danger"
		# The same mark's chip in the HUD (§8яв.1 with 3а: «a red frame round the health bar and
		# «+25 %» by it while it lasts» - a danger), while the HUD shows it.
		if String(walker.name) == "Defect" and overlay != null and overlay.hud != null and overlay.hud.is_ancestor_of(walker) and overlay.hud.is_defect_shown():
			return &"danger"
		# The fixer's zone of interference (§8яв, п. 3а: its red outline where the hero stood - the
		# fixer's telegraph), beside the enemies in the wave.
		# A4 (§8): an opening lit before an enemy comes out of it (EntryPoint's glow, the spawn mark's red) too.
		if walker is FixerZone or walker is EntryPoint:
			return &"danger"
		# §8як.18: the healer's aura bursting at its death (AuraBurst in the room: its ring and light red)
		# is the healer's, an enemy's.
		if String(walker.name) == "AuraBurst":
			return &"enemy"
		# A workshop's press is a hazard: its beacon red while it warns (the art bible: its one signal), the
		# danger's.
		if walker is MachinePress:
			return &"danger"
		# A boss's bar in the HUD is its health («полоса красная, его здоровье», §8х): the enemy's.
		if String(walker.name) == "BossBar" and overlay != null and overlay.hud != null and overlay.hud.is_ancestor_of(walker):
			return &"enemy"
		# §8ya-d.1: the next chamber's mark over the hero (his child, top_level).
		if String(walker.name) == "ChamberMark" and walker.get_parent() == player:
			return &"chamber_mark"
		# The jet line of a pipe on the floor (rules 10.8): a hazard's telegraph that hurts the hero is danger;
		# the object itself is the world.
		if walker.name == &"JetMark" and walker.get_parent() is EnvTarget:
			return &"danger"
		# A corpse (D-037) is the model its character left: an enemy's lies beside the enemies, the hero's
		# beside him.
		if walker.is_in_group(CharacterVisual.CORPSES_GROUP):
			return &"enemy" if walker.get_parent() == waves else &"hero"
		if walker is Enemy:
			return &"elite" if (walker as Enemy).is_elite else &"enemy"
		if _under_find_glass(walker):
			return &"find_glazed"
		# §8б.7: a find on the floor (an augmentation's container, an upgrade's ration) is the hero's reward.
		if walker is AugmentPickup or walker is UpgradePickup:
			return &"find"
		for group: StringName in ALLY_GROUPS:
			if walker.is_in_group(group):
				return &"ally"
		if walker == player:
			return &"hero"
		# Rules §8н.15: the hero's portrait in the dialogue's window - its teal rim his colour. The allies'
		# frames are warm, no colour: teal there is wrong.
		if String(walker.name) == "HeroFrame" and _in_talk_panel(walker):
			return &"hero"
		# The menu by one of the three (AllyMenu: «Поговорить» and his deed) speaks for him as the talk's panel
		# does - his name in their ochre (§8и.6).
		if String(walker.name) == "AllyMenu" and overlay != null and overlay.is_ancestor_of(walker):
			return &"ally"
		if walker == effects:
			return &"hero_effect"
		if overlay != null:
			var hud := overlay.hud
			# §8яу.6: an overclocked chamber of the widget - its module's teal and the overclock's edge.
			if is_instance_valid(drum):
				for chamber in drum.drum.chamber_count():
					if walker == hud.drum_widget.chamber_node(chamber) and hud.drum_widget.is_overclocked(chamber):
						return &"drum_overclock"
			if walker == hud.drum_widget:
				return &"drum"
			if walker == hud.psychosis_bar:
				return &"psychosis"
			# The flash and warp of a discharge (CursedFlash): the glitch's.
			if walker.get_script() != null and (walker.get_script() as Script).get_global_name() == &"CursedFlash":
				return &"glitch"
			if walker == hud.shot_caption:
				return StringName("caption:%s" % hud.shot_caption.shown_kind())
			if walker == hud.get_health_bar():
				return &"health"
			# §8як.8: the plate's number of health - the health's: under HealthCell, or the labels Number and
			# Max on the plate.
			if String(walker.name) == "HealthCell" and hud.is_ancestor_of(walker):
				return &"health"
			if String(walker.name) in ["Number", "Max"] and walker.get_parent() != null and String(walker.get_parent().name) == "Plate" and hud.is_ancestor_of(walker):
				return &"health"
			if walker.name == &"Dash" and hud.is_ancestor_of(walker):
				return &"dash"
			if walker == hud:
				return &"hud"
			if walker == overlay:
				return &"screens"
		# Rules §8g.18-19: a red beacon lamp at a hazard (a switchboard, a pipe, a cylinder, a pit) is
		# danger's; one away from every hazard is the world's, and red there is wrong.
		if arena != null and String(walker.name).begins_with("Beacon") and arena.is_ancestor_of(walker) and walker is Node3D and _at_a_hazard(walker as Node3D):
			return &"danger"
		# A hazard's neon assembly (its beacon, its stripes) by a hazard is danger's too.
		if arena != null and walker.has_meta(&"neon_id") and StringName(walker.get_meta(&"neon_id")) == &"neon_hazard" and walker is Node3D and _at_a_hazard(walker as Node3D):
			return &"danger"
		# The art bible §2 (§8г.19): the room's screens ripple with the glitch at the hero's glitch and some at
		# psychosis 40+ - the screen's own.
		if walker.is_in_group(NeonGlow.SCREENS_GROUP):
			return &"screen"
		# §8е.3 (D-049): the Housekeeper's LED board is a screen - glitching on the hero's glitch and at 40+
		# (art bible §2), as the screens are.
		if walker.is_in_group(LED_BOARDS):
			return &"screen"
		if walker == arena:
			return &"world"
		walker = walker.get_parent()
	return &"scene"


## `node` stands within 2 m of a hazard of the room: an EnvTarget, a drop or a hatch.
func _at_a_hazard(node: Node3D) -> bool:
	var at := Vector2(node.global_position.x, node.global_position.z)
	for target in arena.find_children("*", "", true, false):
		if target is EnvTarget and not target.is_queued_for_deletion():
			var there := (target as Node3D).global_position
			if at.distance_to(Vector2(there.x, there.z)) <= 2.0:
				return true
	if arena.layout != null:
		var local := arena.to_local(node.global_position)
		var point := Vector2(local.x, local.z)
		for key: String in ["drops", "hatches"]:
			var rects: Variant = arena.layout.get(key)
			if rects is Array:
				for rect: Rect2 in rects:
					if rect.grow(2.0).has_point(point):
						return true
	return false
