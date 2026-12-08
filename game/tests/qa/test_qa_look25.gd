## Acceptance, the author's task 25 sections 9 and 11 with rules 8ya-d.5b and 8ya-d.5g.
## Section 9, the hero's look - variant A (the author: «давай контур только по силуэту»): in a
## fight a thin teal line along his silhouette only (an object's mask, no inner edges: no ink on
## him), the see-through silhouette only where something not his hides him (not his own parts),
## a thin ring with a dark edge and the aim's arrow instead of the soft spot; the enemies as they
## were (their rule after the author agrees). The shelter: test_qa_shelter16. The look's parts by
## their own materials (the shaders' text: the stencil's mark and its tests).
## Section 11 (the cursor sheet:
## «прицел 2 / прицел форма 3 / все средние»): the game's own cursor, in the real game (main.tscn,
## the drum's loop). Headless the game puts none up (Settings: a window only) - attached here as
## Settings does with a window (FightCursor.attach). What it draws is read from `shown` / state_cursor_now()
## ({kind, at, scale, ring, dot, hollow, glow, hot}). The rules:
## - in a fight with the mouse, form 2 (an open ring with ticks in its gaps); the ring always the
##   hero's teal, brighter and glowing once the drum is charged; violet with the cursed one next;
##   the dot in the middle the next chamber's family colour (8ya-d.1: teal «Импульс», «Стриж»,
##   «Помеха», «Сцепка»; amber «Синтез», «Керогаз», «Разрядник», «Панцирь», «Таран-привод»), grey
##   and hollow before a misfire (a passive or an empty chamber);
## - an aim chamber's aim open: form 3, at the white circle's centre (where the throw lands);
## - the shelter, a pause, no hero (a menu): an arrow; on the gamepad none (the arrow at his ring);
## - its size small / medium / large, medium by default;
## - never red (red is the enemies' and danger's alone).
## The code by name (game-developer's 21f93d2): FightCursor (attach, state_now, shown, Kind, SCALES),
## Settings (cursor_size, set_cursor_size, CURSOR_*, DEFAULTS), ChamberMark, Strike.is_aiming,
## ModuleEffects (marker_point).
extends "res://tests/qa/qa_base.gd"

const CURSOR := "class_name FightCursor"
## The look A's marker in the code (game-developer's 21f93d2): his mask's pass.
const LOOK_A := "static func silhouette_passes"
## 8ya-d.7's markers (game-developer's 3ca6768): the jam said by the mark, the story's films.
const JAM_SHOWN := "\"crossed\": true, \"letters\": letters, \"cursed\": false, \"jammed\": true"
const FILMS := "func in_film"
## §8як.13 (1a01a76): the enemies' red line by the silhouette (game-developer's EnemyLine).
const ENEMY_LINE := "class_name EnemyLine"
## «Тонкая» line and ring: the line this many pixels at most, the ring's teal band this wide (m).
const THIN_PX := 3.0
const THIN_RING := 0.1
const COLORS := preload("res://tests/qa/test_qa_colors.gd")
## task-10.cfg's drum (loop10's): the loop, the rewards' drum, the cursed chamber unsealed by two
## modules put in.
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 2.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## test_qa_shelter16's: the run opens in the shelter.
const IN_THE_SHELTER := {&"run/basement": 1.0, &"run/structure": 1.0}

var _centre := Vector3.ZERO
var _size_before := -1
var _cursor: Node = null


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	_size_before = Settings.cursor_size()
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [3.5, 2.5, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	_cursor = FightCursor.attach(tree)
	await physics_frames(2)


func _teardown() -> void:
	if _size_before >= 0:
		Settings.set_cursor_size(_size_before)
		_size_before = -1
	if is_instance_valid(_cursor):
		_cursor.queue_free()
	_cursor = null
	keyboard_device()
	tree.paused = false
	await finish()


## The point nearest the room's centre with `clear` m of floor round it (floor22's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


## A creep to fight (no chase), so the fight is on.
func _a_creep(at: Vector3) -> Enemy:
	var creep := spawn(&"creep", at)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = at
	creep.clear_knockback()
	await physics_frames(1)
	return creep


func _charge() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)


## What the cursor draws now (its own frame: `shown`, else asked).
func _cursor_now() -> Dictionary:
	if _cursor == null or not is_instance_valid(_cursor):
		return {}
	var shown: Dictionary = _cursor.get(&"shown")
	return shown if not shown.is_empty() else _cursor.call(&"state_now")


## Question 44 (e442b7c, the lead's default till the author's answer; game-developer-3's knob
## chamber/mark_colors): the cursor's dot by the chamber's type by default - every active one the
## hero's teal, grey and hollow before a misfire, violet the cursed one; at 1 the families of
## 8ya-d.1. Till the code holds the knob, the families.
const MARK_COLORS := "&\"chamber/mark_colors\":"


## True while the dot goes by the chamber's type (question 44's default), not 8ya-d.1's family.
func _by_type() -> bool:
	return code_holds(MARK_COLORS) and Tuning.f(&"chamber/mark_colors", 0.0) < 0.5


## The dot's colour by the chamber under the hammer: by its type (question 44) or by 8ya-d.1's
## family - teal, amber, violet (the cursed), grey (passive, empty).
func _family(chamber: int) -> StringName:
	var cylinder: Drum = drum.drum
	if chamber == cylinder.black_chamber():
		return &"violet"
	var id := cylinder.module_at(chamber)
	if cylinder.is_passive_chamber(chamber) or cylinder.is_empty_chamber(chamber) or id == ModuleDb.NONE:
		return &"grey"
	if _by_type():
		return &"teal"
	var def := ModuleDb.get_def(id)
	var title := def.title if def != null else String(id)
	for name: String in ["Импульс", "Стриж", "Помеха", "Сцепка"]:
		if title.contains(name):
			return &"teal"
	for name: String in ["Синтез", "Керогаз", "Разрядник", "Панцирь", "Таран"]:
		if title.contains(name):
			return &"amber"
	return &""


## A colour's family by its look: teal (the hero's hue, any brightness), violet, amber, grey.
static func _hue_family(color: Color) -> StringName:
	if color.s < 0.2:
		return &"grey"
	if color.h >= 0.42 and color.h <= 0.56 and color.s >= 0.25:
		return &"teal"
	if color.h >= 0.7 and color.h <= 0.9:
		return &"violet"
	if color.h >= 0.05 and color.h <= 0.11 and color.s >= 0.5:
		return &"amber"
	return &""


## Never red: neither the ring nor the dot of `state`.
func _not_red(state: Dictionary, where: String) -> void:
	for key: String in ["ring", "dot"]:
		var value: Variant = state.get(key)
		if value is Color:
			check(COLORS.signal_of(value) != COLORS.RED, "§8яд.5б the cursor never red: its %s %s (%s)" % [key, value, where])


## Section 11 with 8ya-d.5b, 5g, 7: form 2 in a fight - the ring the hero's teal, bright and glowing
## charged (8ya-d.7, the lead's reading in 3ca6768: as the fist - a misfire ahead never: dim, no
## glow), dim recharging; violet with the cursed one; the dot by the family, grey and hollow
## before a misfire. Round the drum by Q: «Импульс» (teal), «Кинетик» (passive), «Разрядник»
## (amber), the cursed one (unsealed by the two put in, loop10's way).
func test_form_2_in_a_fight_its_ring_and_dot_by_the_drum() -> bool:
	if not awaits_text(CURSOR, "task 25 §11: the game's cursor (FightCursor)"):
		return true
	await _setup(25111)
	var _creep := await _a_creep(_centre + Vector3(6.0, 0.0, 0.0))
	drum.install(1, &"kinetic")
	drum.install(2, &"chain")
	await physics_frames(2)
	var met: Dictionary = {}
	var bright_v := -1.0
	var misfire_v: Array[float] = []
	var resting_v: Array[float] = []
	for k in 8:
		await _charge()
		var chamber: int = drum.drum.shot_chamber(true)
		var family := _family(chamber)
		var state := _cursor_now()
		check_eq(state.get("kind"), FightCursor.Kind.RETICLE, "§8яд.5г in a fight with the mouse: form 2 (chamber %d)" % chamber)
		_not_red(state, "chamber %d charged" % chamber)
		var ring: Color = state.get("ring", Color())
		var dot: Variant = state.get("dot")
		if family == &"violet":
			check_eq(_hue_family(ring), &"violet", "§8яд.5б the cursed one next: the ring violet %s" % ring)
			check(dot is Color and _hue_family(dot) == &"violet", "§8яд.5б the cursed one next: the dot violet %s" % [dot])
			check(bool(state.get("glow", false)), "§8яд.5б charged, the cursed one next: the ring glows")
		elif family == &"grey":
			check_eq(_hue_family(ring), &"teal", "§8яд.5б the ring always teal (chamber %d, a misfire ahead): %s" % [chamber, ring])
			check(not bool(state.get("glow", true)), "§8яд.7 a misfire ahead: no glow, as the fist (chamber %d)" % chamber)
			misfire_v.append(ring.v)
			check(dot is Color and _hue_family(dot) == &"grey" and bool(state.get("hollow", false)), "§8яд.5б a misfire ahead (chamber %d): the dot grey and hollow - %s, hollow %s" % [chamber, dot, state.get("hollow")])
		else:
			check_eq(_hue_family(ring), &"teal", "§8яд.5б the ring always teal (chamber %d, %s): %s" % [chamber, family, ring])
			check(bool(state.get("glow", false)), "§8яд.5б charged: the ring glows (chamber %d)" % chamber)
			bright_v = maxf(bright_v, ring.v)
			check(dot is Color and _hue_family(dot) == family, "§8яд.5б the dot the next chamber's family colour (chamber %d, %s): %s" % [chamber, family, dot])
			check(not bool(state.get("hollow", true)), "§8яд.5б a module next: the dot full")
		met[family] = true
		await tap(&"drum_click")
		await game_seconds(0.5)
		# Recharging (Q's recharge): no glow, still the hero's teal (or violet).
		state = _cursor_now()
		if not drum.is_ready() and _family(drum.drum.shot_chamber(true)) != &"violet":
			var dim: Color = state.get("ring", Color())
			check(not bool(state.get("glow", true)), "§8яд.5б recharging: no glow")
			check_eq(_hue_family(dim), &"teal", "§8яд.5б recharging: the ring teal %s" % dim)
			resting_v.append(dim.v)
			_not_red(state, "recharging")
	check(bright_v > 0.0 and not resting_v.is_empty() and resting_v.max() < bright_v - 0.1, "§8яд.5б recharging the ring dimmer than charged: %s against %.2f" % [resting_v, bright_v])
	check(not misfire_v.is_empty() and misfire_v.max() < bright_v - 0.1, "§8яд.7 a misfire ahead the ring dimmer than charged: %s against %.2f" % [misfire_v, bright_v])
	for family: StringName in ([&"teal", &"grey", &"violet"] if _by_type() else [&"teal", &"grey", &"amber", &"violet"]):
		check(met.has(family), "control: a %s chamber met round the drum: %s" % [family, met.keys()])
	await _teardown()
	return true

## Section 11 with 8ya-d.5g: an aim chamber's aim open - form 3 at the white circle's centre (the
## throw's point, on the screen); LMB closes the aim - form 2 again.
func test_form_3_while_aiming_at_the_circle_s_centre() -> bool:
	if not awaits_text(CURSOR, "task 25 §11: the game's cursor (FightCursor)"):
		return true
	await _setup(25112)
	var _creep := await _a_creep(_centre + Vector3(6.0, 0.0, 0.0))
	drum.install(1, &"arson")
	await physics_frames(2)
	var aimed := false
	for k in 6:
		await _charge()
		if drum.drum.module_at(drum.drum.shot_chamber(true)) == &"arson":
			aimed = true
			break
		await tap(&"drum_click")
		await game_seconds(0.5)
	check(aimed, "control: «Керогаз» under the hammer, charged")
	if aimed:
		var camera := main.get_viewport().get_camera_3d()
		var target := _centre + Vector3(4.0, 0.0, 2.0)
		var at := tree.root.get_final_transform() * camera.unproject_position(target)
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.global_position = at
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
		await physics_frames(2)
		check_eq(_cursor_now().get("kind"), FightCursor.Kind.RETICLE, "§8яд.5г before the aim: form 2")
		await tap(&"grab")
		await physics_frames(3)
		var strike := player.get_node_or_null(FightCursor.STRIKE_PATH) as Strike
		check(strike != null and strike.is_aiming(), "control: the first RMB opened the aim")
		var state := _cursor_now()
		check_eq(state.get("kind"), FightCursor.Kind.AIM, "§8яд.5г the aim open: form 3")
		var effects := tree.get_first_node_in_group(ModuleEffects.GROUP) as ModuleEffects
		if effects != null and effects.is_marker_shown():
			var centre := camera.unproject_position(effects.marker_point())
			var drawn: Vector2 = state.get("at", Vector2.INF)
			check(drawn.distance_to(centre) <= 2.0, "§8яд.5г form 3 at the white circle's centre: %s, the circle's %s" % [drawn, centre])
		else:
			check(false, "control: the white circle shown while aiming")
		var dot: Variant = state.get("dot")
		var want := &"teal" if _by_type() else &"amber"
		check(dot is Color and _hue_family(dot) == want, "§8яд.5б, question 44 «Керогаз» next: the dot %s %s" % [want, dot])
		# Question 44: at chamber/mark_colors 1 its family's amber (8ya-d.1).
		if code_holds(MARK_COLORS):
			knob(&"chamber/mark_colors", 1.0)
			await physics_frames(3)
			var family_dot: Variant = _cursor_now().get("dot")
			check(family_dot is Color and _hue_family(family_dot) == &"amber", "question 44 (chamber/mark_colors 1) «Керогаз» next: the dot amber %s" % [family_dot])
			unknob(&"chamber/mark_colors")
			await physics_frames(2)
		_not_red(state, "aiming")
		await tap(&"punch")
		await physics_frames(3)
		check(strike == null or not strike.is_aiming(), "control: LMB closed the aim")
		check_eq(_cursor_now().get("kind"), FightCursor.Kind.RETICLE, "§8яд.5г the aim closed: form 2 again")
	await _teardown()
	return true


## Section 11: the arrow on a pause, in the shelter, with no hero (a menu); none on the gamepad;
## the size medium by default, small and large smaller and larger, live.
func test_an_arrow_off_the_fight_none_on_the_gamepad_and_its_size() -> bool:
	if not awaits_text(CURSOR, "task 25 §11: the game's cursor (FightCursor)"):
		return true
	check_eq(Settings.DEFAULTS.get(&"access/cursor_size"), Settings.CURSOR_MEDIUM, "§8яд.5г the size medium by default")
	await _setup(25113)
	var _creep := await _a_creep(_centre + Vector3(6.0, 0.0, 0.0))
	check_eq(_cursor_now().get("kind"), FightCursor.Kind.RETICLE, "control: form 2 in the fight")
	# A pause.
	tree.paused = true
	await physics_frames(2)
	check_eq((_cursor.call(&"state_now") as Dictionary).get("kind"), FightCursor.Kind.ARROW, "§11 a pause: the arrow")
	_not_red(_cursor.call(&"state_now"), "a pause")
	tree.paused = false
	await physics_frames(2)
	# The gamepad.
	Settings.last_device = &"gamepad"
	check_eq((_cursor.call(&"state_now") as Dictionary).get("kind"), FightCursor.Kind.NONE, "§11 on the gamepad: no cursor")
	keyboard_device()
	# The sizes: small < medium < large, live.
	var scales: Array[float] = []
	for size: int in [Settings.CURSOR_SMALL, Settings.CURSOR_MEDIUM, Settings.CURSOR_LARGE]:
		Settings.set_cursor_size(size)
		scales.append(float((_cursor.call(&"state_now") as Dictionary).get("scale", 0.0)))
	check(scales[0] < scales[1] and scales[1] < scales[2], "§8яд.5г small, medium, large: %s" % [scales])
	await _teardown()
	# The shelter: the hero calm - the arrow.
	_size_before = Settings.cursor_size()
	await start_main(25114, LOOP.merged(IN_THE_SHELTER, true))
	_cursor = FightCursor.attach(tree)
	await physics_frames(10)
	check(player.calm, "control: the run opens in the shelter, the hero calm")
	check_eq(_cursor_now().get("kind"), FightCursor.Kind.ARROW, "§11 the shelter: the arrow")
	_not_red(_cursor_now(), "the shelter")
	await _teardown()
	# No hero (a menu): the arrow.
	_cursor = FightCursor.attach(tree)
	await physics_frames(2)
	check(tree.get_first_node_in_group(&"player") == null, "control: no hero in the tree")
	check_eq((_cursor.call(&"state_now") as Dictionary).get("kind"), FightCursor.Kind.ARROW, "§11 no hero (a menu): the arrow")
	_cursor.queue_free()
	_cursor = null
	return true


# --- section 9: the hero's look A ------------------------------------------------------------

## The hero's look (HeroLook) under the player; null for none.
func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The stencil of a shader's text: [mode, compare, reference]; [] for none.
static func _stencil(code: String) -> Array:
	var found := RegEx.create_from_string("stencil_mode\\s+(\\w+)\\s*,\\s*(\\w+)\\s*,\\s*(\\d+)").search(code)
	return [found.get_string(1), found.get_string(2), int(found.get_string(3))] if found != null else []


## A mesh's surfaces: [{color, radii: [min, max] of its vertices round the mesh's centre (flat),
## far: its vertex farthest out (local)}].
static func _surfaces(mesh: MeshInstance3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if mesh == null or mesh.mesh == null:
		return out
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface) as BaseMaterial3D
		var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var least := INF
		var most := 0.0
		var far := Vector3.ZERO
		for vertex in vertices:
			var radius := Vector2(vertex.x, vertex.z).length()
			least = minf(least, radius)
			if radius > most:
				most = radius
				far = vertex
		out.append({"color": material.albedo_color if material != null else Color(0, 0, 0, 0), "radii": [least, most], "far": far})
	return out


## Section 9, variant A (8ya-d.5g) in a fight: his toon with no ink (no rim, no inner lines); after
## it his mask (the stencil marked, nothing drawn), then the line - teal, thin, drawn only off his
## mask (never over his own body); the see-through copy only off his mask too (not where his own
## parts hide each other); the ring thin teal with a wider dark edge round it; the arrow at it,
## teal with a dark edge, along his aim; no soft spot. A creep as it was: its spot, no mask.
func test_the_hero_s_look_a_in_a_fight() -> bool:
	if not awaits_text(LOOK_A, "task 25 §9: the hero's look A (HeroLook.silhouette_passes)"):
		return true
	await _setup(25115)
	var creep := await _a_creep(_centre + Vector3(4.0, 0.0, 2.0))
	aim(Vector3.RIGHT)
	await physics_frames(5)
	var look := _look()
	check(look != null and look.has_model(), "control: the hero's model")
	if look == null or not look.has_model():
		await _teardown()
		return true
	var toons: Dictionary = {}
	var masks: Array = []
	var ghosts: Array = []
	for node in player.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin == null or not mesh.is_visible_in_tree():
			continue
		var override := mesh.material_override as ShaderMaterial
		if override != null and override.shader != null and override.shader.code == HeroLook.XRAY_SHADER:
			ghosts.append(_stencil(override.shader.code))
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				toons[toon] = mesh.name
	check(not toons.is_empty(), "control: his toon materials")
	for toon: ShaderMaterial in toons:
		var where: String = toons[toon]
		check(float(COLORS.shader_value(toon, &"ink_rim")) <= 0.0 and float(COLORS.shader_value(toon, &"ink_lines")) <= 0.0, "§8яд.5г no ink on him (no inner edges): %s ink_rim %s ink_lines %s" % [where, COLORS.shader_value(toon, &"ink_rim"), COLORS.shader_value(toon, &"ink_lines")])
		var mask := toon.next_pass as ShaderMaterial
		var marked := _stencil(mask.shader.code) if mask != null and mask.shader != null else []
		check(marked.size() == 3 and marked[0] == "write", "§8яд.5г his mask after his toon (the stencil marked): %s %s" % [where, marked])
		if marked.size() != 3:
			continue
		masks.append(marked[2])
		check(mask.shader.code.contains("ALPHA = 0.0"), "§8яд.5г the mask draws nothing: %s" % where)
		var line := mask.next_pass as ShaderMaterial
		check(line != null and line.shader != null, "§8яд.5г the line after his mask: %s" % where)
		if line == null or line.shader == null:
			continue
		var colour: Variant = COLORS.shader_value(line, &"line_color")
		check(colour is Color and COLORS.signal_of(colour) == COLORS.TEAL, "§8яд.5г the line teal: %s" % [colour])
		var width: Variant = COLORS.shader_value(line, &"width_px")
		check((width is float or width is int) and float(width) > 0.0 and float(width) <= THIN_PX, "§8яд.5г the line thin: %s px" % [width])
		check_eq(_stencil(line.shader.code), ["read", "compare_not_equal", marked[2]], "§8яд.5г the line only off his mask - along the silhouette, never over his body")
	check(not ghosts.is_empty(), "control: his see-through copies")
	for read: Array in ghosts:
		check(masks.size() > 0 and read == ["read", "compare_not_equal", masks[0]], "§8яд.5г the see-through silhouette only off his mask (where something not his hides him): %s" % [read])
	# The ring and the arrow, no spot.
	for node in player.find_children("*", "Decal", true, false):
		check(not (node as Decal).is_visible_in_tree(), "§8яд.5г no soft spot under him: %s" % node.name)
	var ring := look.ring()
	check(ring != null and ring.is_visible_in_tree(), "§8яд.5г his ring underfoot")
	var bands := _surfaces(ring)
	var teal_band: Array = []
	var dark_band: Array = []
	for band: Dictionary in bands:
		var colour: Color = band["color"]
		if COLORS.signal_of(colour) == COLORS.TEAL:
			teal_band = band["radii"]
		elif colour.v < 0.15:
			dark_band = band["radii"]
	check(not teal_band.is_empty() and float(teal_band[1]) - float(teal_band[0]) <= THIN_RING, "§8яд.5г the ring a thin teal band: %s" % [teal_band])
	check(not dark_band.is_empty() and not teal_band.is_empty() and float(dark_band[0]) < float(teal_band[0]) and float(dark_band[1]) > float(teal_band[1]), "§8яд.5г a dark edge round the ring: %s round %s" % [dark_band, teal_band])
	var arrow := player.get_node_or_null(DashVanish.ARROW) as MeshInstance3D
	check(arrow != null and arrow.is_visible_in_tree(), "§8яд.5г the aim's arrow at the ring")
	if arrow != null:
		var tip := Vector3.ZERO
		var dark := false
		for band: Dictionary in _surfaces(arrow):
			var colour: Color = band["color"]
			if COLORS.signal_of(colour) == COLORS.TEAL:
				tip = arrow.global_transform * (band["far"] as Vector3)
			elif colour.v < 0.15:
				dark = true
		var way := Vector3(tip.x - player.global_position.x, 0.0, tip.z - player.global_position.z)
		check(dark and way.length() > 0.3, "control: the arrow teal with a dark edge: tip %s" % [tip])
		check(way.length() > 0.3 and rad_to_deg(way.angle_to(Vector3.RIGHT)) <= 20.0, "§8яд.5г the arrow along his aim (+X): %s" % [way])
	# The enemies: as they were till §8як.13 (the author's «да», 1a01a76) - then their red line by the
	# silhouette like his (game-developer's EnemyLine: a mask after the toon, the line after it, red,
	# his width); their spot underfoot stays.
	var creep_look := creep.find_children("*", "Decal", true, false)
	var creep_mask := false
	var creep_lines: Array[ShaderMaterial] = []
	for node in creep.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("BehindXray"):
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			var next := material.next_pass as ShaderMaterial if material != null else null
			if next != null and next.shader != null and _stencil(next.shader.code).size() == 3:
				creep_mask = true
				if next.next_pass is ShaderMaterial:
					creep_lines.append(next.next_pass as ShaderMaterial)
	if code_holds(ENEMY_LINE):
		if COLORS.has_model(creep):
			check(creep_mask, "§8як.13 the creep's mask after its toon (its line by the silhouette)")
			check(not creep_lines.is_empty(), "§8як.13 the creep's line after its mask")
			for line in creep_lines.slice(0, 1):
				var colour: Variant = COLORS.shader_value(line, &"line_color")
				check(colour is Color and COLORS.signal_of(colour) == COLORS.RED, "§8як.13 the enemy's line red: %s" % [colour])
				check(is_equal_approx(float(COLORS.shader_value(line, &"width_px")), float(HeroLook.OUTLINE_PX)), "§8як.13 the enemy's line his width: %s px against %s" % [COLORS.shader_value(line, &"width_px"), HeroLook.OUTLINE_PX])
	else:
		check(not creep_mask, "§8яд.5г (section 9) the enemies' look unchanged: no mask on the creep")
	if COLORS.has_model(creep):
		check(creep_look.any(func(decal: Node) -> bool: return (decal as Decal).is_visible_in_tree()), "§8яд.5г the creep keeps its spot")
	await _teardown()
	return true


## 8ya-d.7: the fixer's jam said ahead - in his field the cursor takes a misfire's state (as the
## mark and the fist): the ring dim, no glow, the dot grey and hollow, though «Импульс» is next and
## the drum charged; out of the field bright again. The story's films (here the death's noise):
## no cursor, not the system's either.
func test_the_jam_as_a_misfire_and_none_over_a_film() -> bool:
	if not awaits_text(JAM_SHOWN, "rules 8ya-d.7: the jam said ahead (ChamberMark.next_of)"):
		return true
	# run/end_screen 0: a death is the game's own - its noise (a film), not the test harness's end screen.
	await _setup(25116, {&"run/end_screen": 0.0})
	var _creep := await _a_creep(_centre + Vector3(6.0, 0.0, 0.0))
	await _charge()
	var before := _cursor_now()
	check(bool(before.get("glow", false)) and _family(drum.drum.shot_chamber(true)) == &"teal", "control: «Импульс» next, charged - bright: %s" % [before])
	var zone := (FixerZone as Script).call(&"make", _centre) as Node3D
	arena.add_child(zone)
	var until := clock.now + 3.0
	while is_instance_valid(zone) and not bool(zone.call(&"is_field")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	check(bool(drum.call(&"is_jammed")), "control: in the fixer's field the drum is jammed")
	var jammed := _cursor_now()
	var ring: Color = jammed.get("ring", Color())
	var dot: Variant = jammed.get("dot")
	check(not bool(jammed.get("glow", true)), "§8яд.7 in the field: no glow (a misfire ahead)")
	check(_hue_family(ring) == &"teal" and ring.v < (before.get("ring", Color()) as Color).v - 0.1, "§8яд.7 in the field: the ring dim %s (charged %s)" % [ring, before.get("ring")])
	check(dot is Color and _hue_family(dot) == &"grey" and bool(jammed.get("hollow", false)), "§8яд.7 in the field: the dot grey and hollow - %s, hollow %s" % [dot, jammed.get("hollow")])
	_not_red(jammed, "the fixer's field")
	zone.call(&"cancel")
	await physics_frames(5)
	check(not bool(drum.call(&"is_jammed")), "control: the field gone")
	check(bool(_cursor_now().get("glow", false)), "§8яд.7 out of the field: bright again")
	if code_holds(FILMS):
		# A run's end asks for the scene again: caught (story19's way).
		catch_restarts()
		knob(&"player/hurt_invuln", 0.0)
		var hit := HitInfo.new()
		hit.amount = player.health.hp + 1000.0
		player.health.apply_hit(hit)
		var story := tree.get_first_node_in_group(StoryDirector.GROUP) as StoryDirector
		until = clock.now + 1.0
		while story != null and not story.in_film() and clock.now < until:
			await physics_frames(1)
		check(story != null and story.in_film(), "control: the death's noise is a film")
		var film: Dictionary = _cursor.call(&"state_now")
		check_eq(film.get("kind"), FightCursor.Kind.NONE, "§8яд.7 over a film: no cursor")
		check(not bool(film.get("system", true)), "§8яд.7 over a film: not the system's either")
	await _teardown()
	return true
