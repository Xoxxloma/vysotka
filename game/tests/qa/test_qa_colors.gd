## Acceptance, rules section 10.8 [АВТОР] and the art bible, section 2: the
## signal colours. Red is the enemies and danger only, muted teal the hero only,
## violet the glitch and psychosis only; gold no one wears since task 6 (D-043: the elite is red). The world is cold grey-blue and its
## floor and walls are lighter than the characters; a module's category is a
## letter and a neutral rim; the black chamber differs in shape too.
##
## What is checked is the colour each thing is given on the real scene: the
## albedo and emission of materials, the vertex colours of meshes that paint with
## them (the telegraphs), the colours of labels, lights, panels, style boxes and
## rects, and for the two widgets that draw part of themselves (the drum and the
## psychosis scale) the colours they report. Every colour seen gets an owner by
## where it hangs in the scene. What the eye sees after light, fog and the dark of
## a glitch is not checked: that is for a human.
extends "res://tests/qa/qa_base.gd"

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
## Rules 7 as task 6 changed them (D-043): no gold; the elite and its caption red.
const ALLOWED_TASK_6: Dictionary[StringName, Array] = {
	RED: [&"enemy", &"elite", &"health", &"danger", &"caption:elite"],
	# Task 25 §2 (8ya-d.1, game-developer's 3f95581): the next chamber's mark over the hero - its
	# family's colour: the hero's teal, the technics' amber (no signal), the cursed one's violet.
	TEAL: [&"hero", &"hero_effect", &"drum", &"dash", &"grab", &"caption:module", &"chamber_mark"],
	VIOLET: [&"drum_black", &"psychosis", &"glitch", &"caption:glitch", &"screen", &"chamber_mark"],
	# §8и.6 (the lead, 3529ab5): the warm ochre is the sign of our own - the gold band,
	# the elite's before 1 December, is the three allies' now (all they wear and their
	# lamps; §8к.6, task 16: no outline any more, the warm of their clothes); nobody
	# else's.
	GOLD: [&"ally"],
}
## The groups of the basement's three (§8и: the place and the figure, whichever of
## the two the code has) and of the talk's panel, which speaks for them (its name in
## their ochre, Palette.ALLY).
const ALLY_GROUPS: Array[StringName] = [&"allies", &"basement_allies", &"ally_figures", &"talk_panel"]


## Rules 8як.8 (task 27 §10, the author's hud_B4; game-developer-3's panel): health the hero's teal
## (its arc, its dark back, its number on the plate; red at 25 % and under, the lead's choice); the
## psychosis an arc drawn, not a scale of ColorRects.
const PANEL := "class_name PsychosisArc"


## Who may wear each signal: rules 7 of task 6; the gold band the allies' (§8и.6); with the panel
## (§8як.8) the health teal too.
func allowed() -> Dictionary[StringName, Array]:
	if not code_holds(PANEL):
		return ALLOWED_TASK_6
	var out := ALLOWED_TASK_6.duplicate(true)
	(out[TEAL] as Array).append(&"health")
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


## toon_read() of every toon material on the character's model.
func toon_reads(character: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var look := look_of(character)
	if look == null:
		return out
	for found in look.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon == null or toon.shader != ArtToon.TOON_SHADER:
				continue
			var texture := toon.get_shader_parameter(&"albedo_texture") as Texture2D
			if texture != null:
				var read := toon_read(toon, texture, shader_value(toon, &"albedo_color"))
				if not read.is_empty():
					out.append(read)
	return out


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


## Task 29 (game-developer2's freight lift): art/lift_cut.gdshader - a StandardMaterial3D's look dissolving
## over 2 m: its colour albedo_color (x albedo_texture with use_texture), its glow emission_color x
## emission_energy. False for any other shader.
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


## Rules §8ям.6 and §8ял.9 (game-developer2's CapitalPit, under every pit of tier 2 since game-developer-3's
## 31.9b): art/capital_pit.gdshader - the well under a pit's steel edge, its slab, walls and floor by
## slab_color, wall_color, floor_color, mixed with the grey `grain` (CapitalPit.grain()); no emission. False
## for any other shader.
const CAPITAL_PIT := "res://art/capital_pit.gdshader"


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
		var path := "res://art/aura_look.gd"
		if ResourceLoader.exists(path):
			var consts: Dictionary = (load(path) as Script).get_script_constant_map()
			for pair: Array in [["ring", "RING_SHADER"], ["glow", "GLOW_SHADER"]]:
				if consts.get(pair[1]) is String:
					_aura[pair[0]] = consts[pair[1]]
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


## Rules 8як.8 (the author's hud_B4): the panel's own colours, drawn on its arcs (no node to read -
## by game-developer-3's constants in ui/hud_dial.gd): health the hero's teal, the dashes a cold blue
## #7FA9FF (not the health's), the drum's recharge ring a light #D3F4EF, the armour steel (no signal),
## the psychosis violet; no red in the circle, its edge or the arcs' backs.
func test_the_panel_s_colours_by_8yak8() -> bool:
	if not awaits_text(PANEL, "rules 8як.8: the panel's colours (game-developer-3's HudDial)"):
		return true
	var dial: Dictionary = (load("res://ui/hud_dial.gd") as Script).get_script_constant_map()
	check(dial.has("COLOR_DASH") and (dial["COLOR_DASH"] as Color).is_equal_approx(Color("#7fa9ff")), "§8як.8 the dashes #7FA9FF: %s" % [dial.get("COLOR_DASH")])
	check(dial.has("COLOR_RING") and (dial["COLOR_RING"] as Color).is_equal_approx(Color("#d3f4ef")), "§8як.8 the recharge ring #D3F4EF: %s" % [dial.get("COLOR_RING")])
	check(dial.has("COLOR_HEALTH") and signal_of(dial["COLOR_HEALTH"]) == TEAL, "§8як.8 the health the hero's teal: %s" % [dial.get("COLOR_HEALTH")])
	check(dial.has("COLOR_DASH") and signal_of(dial["COLOR_DASH"]) != TEAL, "§8як.8 the dashes not as the health (no teal): %s" % [dial.get("COLOR_DASH")])
	check(dial.has("COLOR_ARMOR") and signal_of(dial["COLOR_ARMOR"]) == &"", "§8як.8 the armour steel, no signal: %s" % [dial.get("COLOR_ARMOR")])
	for key: String in ["COLOR_DISC", "COLOR_EDGE", "COLOR_HEALTH_BACK", "COLOR_DASH_BACK", "COLOR_PSY_BACK", "COLOR_ARMOR_BACK", "COLOR_RING"]:
		if dial.has(key):
			check(signal_of(dial[key]) != RED, "§8як.8 no red in the panel: %s %s" % [key, dial[key]])
	return true


func test_red_teal_and_violet_are_worn_only_by_their_owners() -> bool:
	await _owners_scene(1.0)
	return true


## Without the models (`art/models` = 0) the capsules wear the colours of their roles.
func test_red_teal_and_violet_are_worn_only_by_their_owners_on_capsules() -> bool:
	await _owners_scene(0.0)
	return true


## Rules 8ya-d.5v (task 25, the author): the chambers' effects on the presets' drum a realistic
## monochrome - white light, grey dust and smoke, dark debris; no hero teal, no amber. This round
## «Импульс» (ChamberFx.impulse) and «Синтез» (its core's blast, 0.5 s in the air + 1.5 s of its
## draw); the rest after the playtest. The old drum keeps its looks (the wave's teal ring, above).
func test_the_presets_chambers_effects_are_monochrome() -> bool:
	if not awaits_text(MONOCHROME_22, "rules 8ya-d.5v: the chambers' monochrome effects"):
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2705, {&"drum/preset": 3.0, &"creep/hp": 100000.0, &"creep/damage": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	var _bag := spawn(&"creep", player.global_position + Vector3(3.0, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(3)
	for row: Array in [[&"wave", 0.0], [&"heartburst", 2.05]]:
		var id: StringName = row[0]
		effects.cast(id)
		await game_seconds(float(row[1]))
		await physics_frames(3)
		var seen := _scan("the presets' %s" % id)
		var colours := _colours(seen, effects, "")
		check(not colours.is_empty(), "control: «%s»'s effects seen" % id)
		check(not colours.any(func(c: Color) -> bool: return signal_of(c) == TEAL), "§8яд.5в «%s»'s effects carry no teal: %s" % [id, colours.filter(func(c: Color) -> bool: return signal_of(c) == TEAL).slice(0, 3)])
		var amber := colours.filter(func(c: Color) -> bool: return _amber(c))
		check(amber.is_empty(), "§8яд.5в «%s»'s effects carry no amber: %s" % [id, amber.slice(0, 3)])
		await game_seconds(1.5)
	_report()
	await finish()
	return true


## Rules 8ya-d.5v, the rest of the chambers (game-developer-3): «Стриж» (8f5e018), «Помеха», «Разрядник», «Панцирь»,
## «Керогаз» (its canister's landing and its fire), «Таран-привод», «Сцепка» - no teal, no amber, no
## red (violet stays the cursed one's alone). The presets' drum, two creeps to chain.
func test_the_rest_of_the_chambers_effects_are_monochrome() -> bool:
	if not awaits_text(MONOCHROME_25, "rules 8ya-d.5v: the rest of the chambers' monochrome effects"):
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2706, {&"drum/preset": 3.0, &"creep/hp": 100000.0, &"creep/damage": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	var _one := spawn(&"creep", player.global_position + Vector3(2.5, 0.0, 0.0))
	var _two := spawn(&"creep", player.global_position + Vector3(3.5, 0.0, 1.0))
	aim(Vector3.RIGHT)
	await game_seconds(0.5)
	var rows: Array = [[&"stun", 0.25], [&"chain", 0.15], [&"casing", 0.3], [&"arson", 1.2], [&"ram_drive", 0.2], [&"coupling", 0.3]]
	# «Стриж»'s trail and landing ring white too (game-developer-3's 8f5e018).
	if code_holds(LUNGE_WHITE):
		rows.push_front([&"lunge", 0.15])
	for row: Array in rows:
		var id: StringName = row[0]
		effects.cast(id)
		await game_seconds(float(row[1]))
		await physics_frames(3)
		var seen := _scan("the presets' %s" % id)
		var colours := _colours(seen, effects, "")
		check(not colours.is_empty(), "control: «%s»'s effects seen" % id)
		for wrong: StringName in [TEAL, RED, VIOLET]:
			var found := colours.filter(func(c: Color) -> bool: return signal_of(c) == wrong)
			check(found.is_empty(), "§8яд.5в «%s»'s effects carry no %s: %s" % [id, wrong, found.slice(0, 3)])
		var amber := colours.filter(func(c: Color) -> bool: return _amber(c))
		check(amber.is_empty(), "§8яд.5в «%s»'s effects carry no amber: %s" % [id, amber.slice(0, 3)])
		await game_seconds(1.5)
	_report()
	await finish()
	return true


func _owners_scene(models: float) -> void:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2701, {
		&"art/models": models,
		&"drum/mode": 1.0, &"loot/module_chance": 1.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"creep/hp": 500.0, &"brute/hp": 2000.0,
		&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0,
		# The brute winds up its circle, not the piston (the piston's strip: test_qa_piston).
		&"brute/piston_range_max": 0.0,
	})
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	# A fight: every role, attacks wound up, an elite, an enemy under its spawn mark.
	var creep := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0), true)
	var brute := spawn(&"brute", HERO + Vector3(0.0, 0.0, -4.0), true)
	var support := spawn(&"support", HERO + Vector3(-5.0, 0.0, 3.0), true)
	var gilded_creep := spawn(&"creep", Vector3(9.0, 0.0, 6.0), false, true)
	var marked := spawn(&"creep", Vector3(-9.0, 0.0, -2.0))
	marked.spawn_in(30.0)
	for i in 120:
		await physics_frames(1)
		if creep.state == Creep.State.WINDUP and brute.state == Brute.State.TELEGRAPH:
			break
	check(creep.state == Creep.State.WINDUP and brute.state == Brute.State.TELEGRAPH, "control: the creep and the brute wind up their attacks")
	var fight := _scan("a fight")
	# Rules 10.8 (f042413): with a model the role is the spot underfoot - dark red
	# under an enemy, teal under the hero; the body is the model's picture, red in an
	# enemy's eyes and iron only, teal in the hero's lenses and drum only. Without a
	# model the capsule wears the colour of the role.
	for character: Node3D in [creep, brute, support, player]:
		var role := "the hero" if character == player else "the %s" % (character as Enemy).role
		var wanted := TEAL if character == player else RED
		var foreign := RED if character == player else TEAL
		var reads := toon_reads(character)
		if has_model(character) and character == player:
			# §8яд.5г (task 25, the hero's look A): his mark underfoot a thin teal ring with a
			# dark edge, not the soft spot; his silhouette's line teal.
			check(_signals(fight, character, "", "spot").is_empty(), "§8яд.5г with a model, the hero has no soft spot underfoot")
			check_eq(_signals(fight, character, HeroLook.RING_NAME), [TEAL] as Array[StringName], "§8яд.5г the hero's ring underfoot teal")
			check_eq(_signals(fight, character, "", "line"), [TEAL] as Array[StringName], "§8яд.5г the hero's line along his silhouette teal")
		elif has_model(character):
			check_eq(_signals(fight, character, "", "spot"), [wanted] as Array[StringName], "§10.8 with a model, %s wears its role as the spot underfoot" % role)
			check(not reads.is_empty(), "control: the toon pictures of %s were read" % role)
			check(not _signals(fight, character, "", "toon signal").has(foreign), "§10.8 the model of %s shows no %s" % [role, foreign])
			if character == player:
				check(_signals(fight, character, "", "toon signal").has(TEAL), "§10.8 the hero's model shows teal (its lenses and drum)")
		else:
			var body := "Body" if character == player else "Visual"
			check(_signals(fight, character, body).has(wanted), "§10.8 the body of %s (a capsule) is %s" % [role, wanted])
			check(_signals(fight, character, "", "spot").is_empty(), "§10.8 a capsule has no spot")
	check(_signals(fight, creep, "Telegraph", "vertex").has(RED), "§10.8 the creep's windup on the floor is red")
	check(_signals(fight, brute, "Telegraph", "vertex").has(RED), "§10.8 the brute's slam circle is red")
	check(_signals(fight, marked, "SpawnMark").has(RED), "§10.8 the spawn mark of an enemy is red")
	# Rules 7 as task 6 changed them (D-043, 0e2d639): no gold; the elite is red, its
	# glow brighter, its spot a bigger, deeper red.
	var marked_elite := false
	for enemy in waves.get_enemies():
		if (enemy as Enemy).is_elite:
			marked_elite = marked_elite or _signals(fight, enemy, "").has(RED)
	check(marked_elite, "§7 (task 6) the elite is red, no gold")
	var stripe := gilded_creep.get_node_or_null(^"Visual/Augmentation") as Node3D
	if has_model(gilded_creep):
		check_eq(_signals(fight, gilded_creep, "", "spot"), [RED] as Array[StringName], "§7 (task 6) the elite on a model wears a red spot")
	else:
		check(stripe != null and stripe.is_visible_in_tree(), "§7/§10.8 the elite capsule has its stripe of augmentation")
	check(_signals(fight, player, "AimPivot").has(TEAL), "§10.8 the hero's aim is teal")
	var widget := overlay.hud.drum_widget
	var loaded := _signals(fight, widget, "Chamber0", "panel bg")
	check_eq(loaded, [TEAL] as Array[StringName], "§10.8 a chamber with a module (1, the wave) is teal")
	check_eq(_signals(fight, widget, "Chamber1", "panel bg"), [] as Array[StringName], "§10.8 an empty chamber wears no signal")
	# (dial_look: game-developer-3's b3dfa23 - absent before, then not a bool: a plain drum.)
	var dial_look: Variant = widget.get(&"dial_look")
	if dial_look is bool and dial_look:
		# §8як.8 (ea2850f): the drum in the panel's circle by the mock-up - no category there: an active
		# chamber the hero's teal, its rim teal, its letters white (replaces §10.1 and §10.8's category).
		check_eq(_signals(fight, widget, "Chamber0/", "font"), [] as Array[StringName], "§8як.8 an active chamber's letters white (no signal)")
		check_eq(_signals(fight, widget, "Chamber0", "panel border"), [TEAL] as Array[StringName], "§8як.8 an active chamber's rim teal")
	else:
		check_eq(_signals(fight, widget, "Chamber0", "panel border") + _signals(fight, widget, "Chamber0/", "font"), [] as Array[StringName],
			"§10.8 the category of a module is a letter and a rim of a neutral colour")
	check_eq(_signals(fight, widget, "Chamber6", "panel bg"), [VIOLET] as Array[StringName], "§10.8 the black chamber is violet")
	check(_corners(widget, 6) != _corners(widget, 0), "§10.8 the black chamber differs from the others in shape too: corners %s against %s" % [_corners(widget, 6), _corners(widget, 0)])
	check_eq(signal_of(widget.black_color()), VIOLET, "§10.8 the black chamber as the widget draws it is violet")
	check_eq(signal_of(DrumWidget.COLOR_RECHARGE), VIOLET, "§10.8 the arc of the black chamber's recharge is violet")
	check(not [RED, VIOLET].has(signal_of(DrumWidget.COLOR_RING)), "§10.8 the cooldown ring of the drum is no red or violet")
	# §8як.8: the psychosis an arc the panel draws (its scale's ColorRects hidden) - the colour it draws in.
	if not code_holds(PANEL):
		check_eq(_signals(fight, overlay.hud.psychosis_bar, "Fill"), [VIOLET] as Array[StringName], "§10.8 the psychosis scale is violet")
	check_eq(signal_of(overlay.hud.psychosis_bar.fill_color()), VIOLET, "§10.8, §8як.8 the psychosis' colour (its arc) violet")
	check(not _signals(fight, overlay.hud.get_health_bar(), "").has(RED), "§10.8 full health is not red")
	# The world: cold grey-blue, floor and walls lighter than every character's body
	# (the body is the tone of a character; the small white visor of a creep is a detail).
	# A model's tone is the mean of its pictures times their tints (toon), a capsule's its albedo.
	var lightest_body := 0.0
	for body: Array in [[creep, "Visual/Mesh"], [brute, "Visual/Mesh"], [support, "Visual/Mesh"], [player, "Body"]]:
		var tones := _colours(fight, body[0], "", "toon") if has_model(body[0]) else _colours(fight, body[0], body[1], "albedo")
		check(not tones.is_empty(), "control: the body of %s was seen" % (body[0] as Node).name)
		for colour in tones:
			lightest_body = maxf(lightest_body, Palette.luminance(colour))
	var lamps := 0
	for sample in fight:
		if sample["source"] == "light":
			lamps += 1
	check(lamps > 0, "control: the lights of the scene were seen (%d)" % lamps)
	# A textured block shows the mean of its picture times the tint (texture_mean).
	for block: String in ["Floor", "WallNorth", "WallWest", "WallEast", "WallSouth"]:
		var colours := _colours(fight, arena, "Geometry/%s" % block, "texture")
		var textured := not colours.is_empty()
		if not textured:
			colours = _colours(fight, arena, "Geometry/%s" % block, "albedo")
		check(not colours.is_empty(), "control: the %s was seen" % block)
		for colour in colours:
			var tone := Palette.luminance(colour)
			check(colour.b > colour.r and colour.s < 0.35, "§10.8 the %s is cold grey-blue: %s" % [block, colour])
			# Q-5, closed in 28bb30a: the textured blocks too.
			check(tone > lightest_body, "§10.8 the %s%s (%.2f) is lighter than the lightest character (%.2f)" % ["textured " if textured else "", block, tone, lightest_body])
	# The hero's effects: every module, and a punch.
	# The old drum (drum/mode 1) keeps its looks: the wave's ring teal. The presets' chambers'
	# monochrome (8ya-d.5v) - test_the_presets_chambers_effects_are_monochrome.
	for id: StringName in [&"wave", &"arson", &"uppercut", &"chain", &"ram", &"heartburst", &"rage", &"casing", &"stim", &"rewind"]:
		effects.cast(id)
		await physics_frames(3)
		var seen := _scan("the module %s" % id)
		if id == &"wave":
			check(_signals(seen, effects, "").has(TEAL), "§10.8 the hero's effects are teal (the wave)")
	await game_seconds(0.5)
	await tap(&"punch")
	await physics_frames(2)
	_scan("a punch")
	# A refused grab, and low health.
	place_player(brute.global_position + Vector3(0.0, 0.0, 1.8))
	aim_at(brute.global_position)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(2)
	await game_seconds(0.7)
	var wound := HitInfo.make(player.health.hp - 15.0, HitInfo.KIND_AREA)
	wound.true_damage = true
	player.health.invulnerable = false
	player.health.apply_hit(wound)
	await frames(2)
	check_near(player.health.hp, 15.0, "control: 15 health")
	var low := _scan("a refused grab, low health")
	check(_signals(low, brute, "Refusal").has(RED), "§10.8 «НЕ ВЗЯТЬ» over the brute is red")
	check(_signals(low, overlay.hud.get_health_bar(), "", "fill bg").has(RED), "§10.8 low health is red")
	player.health.heal(1000.0)
	# The drum's captions and the glitch.
	place_player(HERO)
	drum.advance(20.0)
	drum.drum.hammer = 0
	await tap(&"drum_fire")
	await frames(2)
	_scan("the caption of a module")
	drum.advance(20.0)
	drum.drum.hammer = 1
	await tap(&"drum_fire")
	await frames(2)
	var misfire := _scan("the caption of a misfire")
	check(not _signals(misfire, overlay.hud.shot_caption, "").has(TEAL) and not _signals(misfire, overlay.hud.shot_caption, "").has(RED),
		"§10.8 «ОСЕЧКА» wears no signal of the hero or of danger")
	drum.advance(20.0)
	drum.drum.load_glitch()
	await frames(2)
	_scan("a glitch in the black chamber")
	drum.drum.hammer = Drum.BLACK
	await tap(&"drum_fire")
	await frames(2)
	var glitch := _scan("a glitch fired")
	check(has_caption("СБОЙ", &"glitch"), "control: the glitch was fired")
	check(_signals(glitch, overlay.hud.shot_caption, "").has(VIOLET), "§10.8 the caption «СБОЙ» is violet")
	check(overlay.hud.blind_overlay.visible, "control: the screen is dark (blindness at psychosis 9)")
	var dark := _colours(glitch, overlay.hud.blind_overlay, "", "rect")
	check(not dark.is_empty() and dark[0].h >= 0.68 and dark[0].h <= 0.9 and dark[0].s > 0.35,
		"§10.8 the dark of the glitch is violet (a very dark violet: %s)" % [dark])
	check_eq(signal_of(widget.glow_color()), VIOLET, "§10.8 the chamber that fired a glitch lights up violet")
	# A module lying, the install screen, the pause, the end screen.
	await game_seconds(1.5)
	var elite := spawn(&"brute", player.global_position + Vector3(0.0, 0.0, 1.2), false, true)
	await physics_frames(1)
	kill(elite)
	await physics_frames(2)
	_scan("a module lying")
	place_player(director.get_pickups()[0].global_position + Vector3(0.0, 0.0, 0.8))
	await physics_frames(1)
	await tap(&"interact")
	await frames(3)
	check_eq(director.state, RunDirector.State.INSTALL, "control: the install screen is up")
	_scan("the install screen")
	director.leave()
	await physics_frames(2)
	await press_key(KEY_ESCAPE)
	await frames(2)
	_scan("the pause menu")
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(not PauseOverlay.is_menu_open(tree) and not tree.paused, "control: the pause menu is closed (paused %s)" % tree.paused)
	# The casing fired above still holds charges: the killing blow goes past it.
	var lethal := HitInfo.make(1000.0, HitInfo.KIND_AREA)
	lethal.true_damage = true
	player.health.invulnerable = false
	player.health.apply_hit(lethal)
	await frames(3)
	# Rules 8g.22 (3f7537e): the end screen comes 1.2 s after the death.
	var guard := 0
	while not overlay.end_screen.is_open() and guard < 120:
		await frames(1)
		guard += 1
	check(overlay.end_screen.is_open(), "control: the end screen is up (state %s, hp %.1f)" % [RunDirector.State.find_key(director.state), player.health.hp])
	_scan("the end screen")
	_report()
	await finish()


## Rules 7.2, 10.8 (D-039): the shooter's aim line is red, and so are its
## rivets in the air (danger); the rest of the room wears nothing it must not.
func test_the_shooter_s_aim_line_and_rivets_are_red() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2703, {&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	for i in 300:
		await physics_frames(1)
		if shooter.is_aiming():
			break
	check(shooter.is_aiming(), "control: the shooter aims")
	await game_seconds(0.3)
	var aim := _scan("the shooter aims")
	check(_signals(aim, shooter, "Telegraph", "vertex").has(RED), "§7.2/§10.8 the shooter's aim line is red")
	var rivet: Node = null
	for i in 90:
		await physics_frames(1)
		var flying := main.get_tree().get_nodes_in_group(Rivet.GROUP)
		if not flying.is_empty():
			rivet = flying[0]
			break
	check(rivet != null, "control: a rivet flies")
	if rivet != null:
		# A rivet is danger: it may wear red, nothing else of the signals.
		_scan("a burst in the air")
	_report()
	await finish()
	return true


## Rules 10.8, art bible 2 (28bb30a): the props on the obstacles are the world -
## no red (the enemies' and danger's), no teal (the hero's), no violet. Their
## pictures are drawn as they are (no toon): a point of a picture that reads as
## a signal is that signal; a share up to SPECKS_SHARE is specks of compression.


func test_the_props_wear_no_red_teal_or_violet() -> bool:
	var names := ObstacleLook.available_props()
	check(not names.is_empty(), "control: the props load")
	for name: String in names:
		var scene := load(ObstacleLook.model_path(name)) as PackedScene
		if scene == null:
			check(false, "control: the model of %s loads" % name)
			continue
		var model := scene.instantiate()
		var shares: Dictionary[StringName, float] = {}
		var pictures := 0
		for found in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := found as MeshInstance3D
			if mesh.mesh == null:
				continue
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				pictures += 1
				var read := picture_read(material.albedo_texture, material.albedo_color)
				for signal_name: StringName in [RED, TEAL, VIOLET]:
					shares[signal_name] = maxf(shares.get(signal_name, 0.0), float(read.get(signal_name, 0)) / float(read["total"]))
		model.free()
		check(pictures > 0, "control: the pictures of %s were read" % name)
		for signal_name: StringName in [RED, TEAL, VIOLET]:
			# Q-8, closed in 0688654: the barrel, the fridge and the crate too.
			var share: float = shares.get(signal_name, 0.0)
			check(share <= SPECKS_SHARE, "§10.8 the prop %s wears no %s: %.3f %% (specks up to %.2f %%)" % [name, signal_name, share * 100.0, SPECKS_SHARE * 100.0])
	return true


func test_the_rooms_and_their_doors_wear_no_signal() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2702, {&"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	for room in 2:
		await clear_room()
		_scan("room 1·%d cleared, its door open" % (room + 1))
		await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT)
	await clear_room()
	check_eq(room_label(), "1·3", "control: in 1·3")
	check(door_of(Door.KIND_REST) != null, "control: the rest door is open")
	_scan("the doors «ОТДЫХ» and «БОЙ»")
	check(await walk_through(Door.KIND_REST), "control: into the rest room")
	_scan("the rest room")
	_report()
	await finish()
	return true


## Rules 8yal.9 (task 31.9, game-developer2's 366edd0; question 43, the author: «вариант б хороший, только
## нужны ещё новые двери, более чистые, рабочие»): tier 2's rooms - the classic halls with the double-height
## wall, the trimmed corridors, the gallery, the dormitory; their new doors (steel frame, glazed transom,
## grey-blue painted leaves, the stencil «ЦЕХ № N»); the floor in order, the pits' edges steel with a
## yellow-black stripe. None wears a signal: the grey-blue no teal, the stripe's yellow no ochre of ours,
## nothing red on the world. Tier 2 walked from room 1 (the fight's door first), each room cleared and
## scanned with its doors open, to the Brigade.
func test_the_tier_2_rooms_and_their_doors_wear_no_signal() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	MetaStore.reach_tier(2)
	var seen: Array[String] = []
	var pits := 0
	# Seeds walked till a room with a pit (its edge's stripe) and the lathe hall and the foundry are scanned.
	for run_seed: int in [2711, 2712, 2713, 2714]:
		if pits > 0 and seen.any(func(n: String) -> bool: return n.contains("lathe")) and seen.any(func(n: String) -> bool: return n.contains("foundry")):
			break
		await start_main(run_seed, {
			&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"wave/spawn_telegraph": 0.0,
			&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
		})
		no_hit_stop()
		await physics_frames(5)
		check(await _up_to_tier_room_1(), "control: tier 2's room 1 (seed %d)" % run_seed)
		for step in 9:
			var info: Dictionary = director.room_info()
			if StringName(info.get("type", &"")) in [&"boss", &"rest_boss"]:
				break
			await clear_room()
			await physics_frames(8)
			var name := String(info.get("template", arena.layout.id if arena.layout != null else "?"))
			if not seen.has(name) or (arena.layout != null and arena.layout.shaft.has_area() and pits == 0):
				seen.append(name)
				if arena.layout != null and arena.layout.shaft.has_area():
					pits += 1
				_scan("tier 2 room %d (%s, seed %d) cleared, its doors open" % [int(director.run.room), name, run_seed])
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
				if kind == &"" and door_of(k) != null:
					kind = k
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(seen.size() >= 4, "control: tier 2's rooms walked: %s" % [seen])
	check(pits >= 1, "control: a room with a pit scanned (its edge's yellow-black stripe): %s" % [seen])
	print("NOTE §8ял.9 tier 2's rooms scanned: %s (%d with a pit)" % [seen, pits])
	_report()
	return true


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
func _up_to_tier_room_1() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return int(director.run.room) == 1
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## Rules 8д.15 (R-72) and the author's «да» on the ad in the rooms (5 December): the ad
## hologram stands in a room of the house - its amber is no signal, every material of it
## (the figure's, the slogan's, the beam's shader, the projector) read. holo/chance 1 so
## the rooms have one; till PosterLook puts it there (HOLOGRAM_AD), PENDING.
func test_the_ad_hologram_in_a_room_wears_no_signal() -> bool:
	var map := (load("res://art/poster_look.gd") as GDScript).get_script_constant_map()
	if not bool(map.get("HOLOGRAM_AD", true)):
		pending("§8д.15 the ad hologram in a room - awaits PosterLook.HOLOGRAM_AD on (game-developer)")
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2704, {&"holo/chance": 1.0})
	no_hit_stop()
	await stage()
	var seen := 0
	for id: StringName in [&"kitchen_v2", RoomTemplates.TIER_REST, &"gallery_v2", &"corridor_t"]:
		for dress_seed in 3:
			var layout := RoomTemplates.make(id, false, null, dress_seed)
			layout.dress_seed = hash([2704, dress_seed, id])
			arena.build(layout)
			await physics_frames(2)
			var holograms := arena.find_children("*", "", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion() and node.get_script() != null and (node.get_script() as Script).resource_path == "res://art/hologram.gd")
			if holograms.is_empty():
				continue
			seen += 1
			# Its presenter and, a round later, its glasses.
			_scan("%s (seed %d) with its ad hologram" % [id, dress_seed])
			await game_seconds(6.5)
			_scan("%s (seed %d) with its ad hologram, 6.5 s on" % [id, dress_seed])
			break
	check(seen >= 3, "control: rooms with the ad hologram scanned: %d" % seen)
	_report()
	await finish()
	return true


## Rules 8z.2 (task 15, D-051): the basement - warm from the clinic, green at the
## teacher's desk, the rest a cold dusk; no red at all; the hero's teal his own. Scanned
## as the run opens in it (run/basement 1). Until the code holds `run/basement`, PENDING.
## §8к (task 16): the shelter - each of the three in a warm lamp of his own (the green
## at the desk gone), the cold lamp kept; the drum and the psychosis scale shown in a
## talk with the engineer and the doctor: read by each one and in the talk.
func test_the_basement_wears_no_signal() -> bool:
	if not awaits("run/basement", "rules 8z.2: the basement's colours"):
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2703, {&"run/basement": 1.0, &"run/structure": 1.0})
	await physics_frames(5)
	check(bool(director.call(&"in_basement")), "control: the run opens in the basement")
	_scan("the basement")
	# By each of the three - the hero at his talk point, the scene read again (§8и.6
	# showed an ochre outline there; §8к.6 none - their lamps and hint), and in the talk
	# (its panel; §8к.8 the drum and the psychosis scale with the engineer and the doctor).
	for group: StringName in [&"basement_allies", &"allies"]:
		for place in tree.get_nodes_in_group(group):
			if not main.is_ancestor_of(place) or place.get(&"who") == null or not place.has_method(&"talk_from"):
				continue
			player.teleport(place.call(&"talk_from"))
			await physics_frames(5)
			_scan("the basement, by the %s" % place.get(&"who"))
			# And talking to him: the panel up.
			await tap(&"interact")
			await physics_frames(20)
			if director.has_method(&"talking_ally") and director.call(&"talking_ally") != null:
				_scan("the basement, talking to the %s" % place.get(&"who"))
				await press_key(KEY_ESCAPE)
				await physics_frames(20)
	_report()
	await finish()
	return true


## Rules 8як.14 (1a01a76, the author's choice for telling them apart; game-developer2 builds them in one
## by one) and the art bible §2: the enemies of tier 2 wear red as theirs (the loader's beacon, the
## welder's caps, the visors), no teal, no violet, no ochre of our own; the welder's torch cold white
## and the shock-worker's pack pure yellow are no signal. Each role in a fight, scanned standing and
## chasing; every material read.
const TIER2_ROLES: Array[String] = ["shock", "welder", "loader", "fixer", "fused", "inspector"]


func test_the_enemies_of_tier_2_wear_only_their_red() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2707, {&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	var spawned := 0
	for n in TIER2_ROLES.size():
		var path := "res://enemies/%s.tscn" % TIER2_ROLES[n]
		if not ResourceLoader.exists(path):
			continue
		var enemy := (load(path) as PackedScene).instantiate() as Enemy
		enemy.setup(player, arena.nav)
		var angle := TAU * float(n) / float(TIER2_ROLES.size())
		enemy.position = HERO + Vector3(cos(angle), 0.0, sin(angle)) * 5.0
		waves.add_child(enemy)
		if waves.has_method(&"_track"):
			waves.call(&"_track", enemy)
		spawned += 1
	check_eq(spawned, TIER2_ROLES.size(), "control: the roles of tier 2 spawned")
	await game_seconds(1.5)
	_scan("tier 2's enemies standing up")
	await game_seconds(2.5)
	_scan("tier 2's enemies in a fight")
	_report()
	await finish()
	return true


## The same for the Brigade in its room (task 28 §5, game-developer-3's own models: the workers', the
## brigadier's with his board - its emission map amber, the technics' ~0.085, not our ochre). As
## test_qa_brigade21 reaches it: tier 2's boss room, the Brigade held standing.
func test_the_brigade_wears_only_its_red() -> bool:
	if not awaits_text("class_name BrigadeWorker", "the Brigade's colours (game-developer-3's models)"):
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	MetaStore.reach_tier(2)
	await start_main(2708, {
		&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
		&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
		&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
	})
	no_hit_stop()
	var brigade: Node = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(&"brigades"):
			if main.is_ancestor_of(node):
				brigade = node
	check(brigade != null, "control: the Brigade in its room")
	if brigade != null:
		brigade.set(&"held", true)
		await physics_frames(3)
		_scan("the Brigade standing")
	_report()
	await finish()
	return true


## Task 29 (game-developer2): the freight lift in the shafts - on in the player's game (the lead): room 1
## (its shaft) with lift/on 1 scanned - the cabin, its cables, its panel on lift_cut, its lamp (amber
## 0.075, the technics'), no signal. PENDING till the shader is in the code.
func test_the_lift_wears_no_signal() -> bool:
	if not ResourceLoader.exists(LIFT_CUT):
		pending("task 29: the freight lift's colours - awaits art/lift_cut.gdshader (game-developer2)")
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2710, {&"lift/on": 1.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	await game_seconds(1.0)
	_scan("room 1 with the lift on")
	_report()
	await finish()
	return true


## A workshop's press warning (game-developer-3's db655f6: its one signal a red beacon, lit only while it
## warns - the lead's art bible): the room of tier 2 with presses scanned while one warns - its red the
## danger's, nothing else of it a signal.
func test_a_press_warns_in_its_red_only() -> bool:
	if not awaits_text("class_name MachinePress", "the workshop's press (game-developer2, game-developer-3)"):
		return true
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2709, {&"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	# The run lays the presses in tier 2's rooms; here one stands on open floor away from the hero, on
	# its own timer (a warning every period).
	var open: Vector2 = arena.nav.nearest_open(Vector2(4.0, 3.0))
	var press := (MachinePress.new() as MachinePress).setup(Rect2(open - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), 0.0)
	arena.add_child(press)
	await physics_frames(3)
	_scan("a press at rest")
	var warned := false
	var until := clock.now + MachinePress.period() + 1.0
	while clock.now < until and not warned:
		await physics_frames(1)
		warned = press.is_warning()
	check(warned, "control: the press seen warning")
	if warned:
		await physics_frames(2)
		_scan("a press warning")
	_report()
	await finish()
	return true


# --- what the scene shows ---------------------------------------------------------------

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


## The signals worn by the samples of `under` whose path below it starts with
## `part` (and of `source`, when given), without repeats.
func _signals(found: Array[Dictionary], under: Node, part: String, source: String = "") -> Array[StringName]:
	var out: Array[StringName] = []
	for colour in _colours(found, under, part, source):
		var signal_name := signal_of(colour)
		if signal_name != &"" and not out.has(signal_name):
			out.append(signal_name)
	return out


func _colours(found: Array[Dictionary], under: Node, part: String, source: String = "") -> Array[Color]:
	var out: Array[Color] = []
	for sample in found:
		var node: Node = sample["node"]
		if node == null or not is_instance_valid(under) or not (node == under or under.is_ancestor_of(node)):
			continue
		if not str(under.get_path_to(node)).begins_with(part) and part != "":
			continue
		if source != "" and sample["source"] != source:
			continue
		out.append(sample["color"])
	return out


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
			# The hero seen through the crowd (c910382): a copy of his mesh, one colour
			# in the shader's `color`.
			var xray := material as ShaderMaterial
			if xray != null and xray.shader != null and xray.shader.code == HeroLook.XRAY_SHADER:
				found.append(["xray", xray.get_shader_parameter(&"color")])
				continue
			# §8як.11 (game-developer's SeeThrough): an enemy behind a column - a copy of its mesh in one
			# colour (`color`), the enemy's; a column's mark writes the stencil only (ALPHA 0, nothing drawn).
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
			if xray != null and _lift_cut_colours(xray, found):
				continue
			if xray != null and _capital_pit_colours(xray, found):
				continue
			# §8як.18 (game-developer's AuraLook): the healer's ring (its ring_color) and an enemy's glow in
			# the aura (glow_color, a material_overlay) - red, the enemy's.
			if xray != null and xray.shader != null:
				var aura := _aura_codes()
				if aura.has("ring") and xray.shader.code == String(aura["ring"]):
					found.append(["aura ring", shader_value(xray, &"ring_color")])
					continue
				if aura.has("glow") and xray.shader.code == String(aura["glow"]):
					found.append(["aura glow", shader_value(xray, &"glow_color")])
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


## The shaders of the neon, the posters and the hologram (task 13: NeonKits' screen and
## stripes, NeonLook's poster, Hologram's figure and beam; §8е: LedBoard's board,
## NeonPuddle's puddle; R-77: LightPoster's picture, tube and halo - read when their
## scripts are there) - their code as the scripts
## hold it (the constants ending in _CODE).
var _neon_codes: PackedStringArray = []
## game-developer's group of the LED boards in a room (§8е.3).
const LED_BOARDS := &"led_boards"
## Rules 8ya-b.8 (task 23): the folder of the chambers' shaders, and the group of the effects
## that are the glitch's (the cursed chamber's violet discharges, wherever they hang).
const FX_SHADERS := "res://drum/fx"
const GLITCH_FX := &"glitch_fx"
## Rules 8ya-v.3a (task 24): the group of the controller's marks («БРАК») - a danger.
const DEFECT_MARKS := &"defect_marks"
## Rules 8ya-d.5v (task 25): the marker of the chambers' monochrome effects (ChamberFx's white flash).
const MONOCHROME_22 := "FLASH_WHITE"
## game-developer-3's monochrome of the rest of the chambers: «Разрядник»'s glow (his announced name).
const MONOCHROME_25 := "FxDischargeGlow"
## «Стриж» white (8f5e018): its trail's line.
const LUNGE_WHITE := "_lunge_trace = _strip(from, from, PLAYER_RADIUS * 2.0, ChamberFx.FLASH_WHITE"


## An amber (the technics' orange, §8яб.8 before 8ya-d.5v): a hue of 0.05-0.11, saturated, lit.
static func _amber(color: Color) -> bool:
	return color.a >= 0.15 and color.s >= 0.5 and color.v >= 0.3 and color.h >= 0.05 and color.h <= 0.11


func _neon_shader_codes() -> PackedStringArray:
	if _neon_codes.is_empty():
		for path: String in ["res://art/neon_kits.gd", "res://art/neon_look.gd", "res://art/hologram.gd", "res://art/neon_glow.gd", "res://art/led_board.gd", "res://art/neon_puddle.gd", "res://art/light_poster.gd"]:
			if not ResourceLoader.exists(path):
				continue
			var constants := (load(path) as GDScript).get_script_constant_map()
			for key: String in constants:
				if key.ends_with("_CODE") and constants[key] is String:
					_neon_codes.append(constants[key])
		# Rules 8ya-b.8 (task 23, game-developer2): the chambers' own shaders - every
		# .gdshader in FX_SHADERS (the air's warp of the wave, the canister's fire); their
		# colour parameters read as the neon's.
		if DirAccess.dir_exists_absolute(FX_SHADERS):
			for file in DirAccess.get_files_at(FX_SHADERS):
				if file.ends_with(".gdshader"):
					var shader := load(FX_SHADERS.path_join(file)) as Shader
					if shader != null:
						_neon_codes.append(shader.code)
		if _neon_codes.is_empty():
			_neon_codes.append("")
	return _neon_codes


## The conveyor's belt shader's code (rooms/conveyor.gd RIB_SHADER), "" without it.
func _belt_code() -> String:
	var path := "res://rooms/conveyor.gd"
	if not ResourceLoader.exists(path):
		return ""
	return String((load(path) as Script).get_script_constant_map().get("RIB_SHADER", ""))


## The colours a neon's, a poster's, the hologram's or the LED board's shader is given
## (task 13, §8е): its colour parameters but the glitch's; with its glitch on, the
## glitch's tint. The glitch's switch is a number named `violet` (the neon) or
## `glitch` (the board); its tint a colour named with "glitch" or `violet` (the
## board's). Their own looks are checked by their own suites. False for any other shader.
func _neon_colours(material: Material, found: Array[Array]) -> bool:
	var shader_material := material as ShaderMaterial
	if shader_material == null or shader_material.shader == null or shader_material.shader.code.is_empty():
		return false
	if not _neon_shader_codes().has(shader_material.shader.code):
		return false
	var glitch_on := false
	for key: StringName in [&"violet", &"glitch"]:
		var switch: Variant = shader_value(shader_material, key)
		if (switch is float or switch is int) and float(switch) > 0.5:
			glitch_on = true
	var tint_found := false
	for uniform: Dictionary in shader_material.shader.get_shader_uniform_list():
		var name := String(uniform["name"])
		var value: Variant = shader_value(shader_material, StringName(name))
		if not value is Color:
			continue
		if name.contains("glitch") or name == "violet":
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
	# Its emission map (game-developer-3's 52f42e5: the map x emission_energy added to EMISSION, no tint):
	# a share of a signal's colour on it is the material's signal, its owner's to wear.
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


## §8яд.5г (task 25, the hero's look A): his toon followed by his mask (HeroLook's
## MASK_SHADER - the stencil only, nothing drawn: ALPHA 0) and then his silhouette line
## (OUTLINE_SHADER): the line's colour, as "line". False for any other pass.
## §8як.13 (the author's «да», 1a01a76; game-developer's EnemyLine): an enemy's the same - its mask
## (EnemyLine.MASK_SHADER, the stencil only) and its red line (EnemyLine.LINE_SHADER).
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


## Whether `node` is in the dialogue's window (game-developer2's TalkPanel).
static func _in_talk_panel(node: Node) -> bool:
	var walker := node.get_parent()
	while walker != null:
		if String(walker.name) == "TalkPanel":
			return true
		walker = walker.get_parent()
	return false


## Who a node belongs to.
func owner_of(node: Node) -> StringName:
	var walker := node
	while walker != null and walker != main:
		if walker is Rivet or walker is FireBottle or walker is FirePuddle:
			return &"danger"
		# Rules 8ya-b.3, 8 (task 23): the cursed chamber's discharges are the glitch's violet,
		# even under the hero's effects.
		if walker.is_in_group(GLITCH_FX):
			return &"glitch"
		# Rules 8ya-v.3a (task 24, game-developer's 138238b): the controller's «БРАК» over the
		# hero (Inspector.Mark, his sibling in the room) is a danger's red.
		if walker.is_in_group(DEFECT_MARKS):
			return &"danger"
		# The same mark's chip in the HUD (§8яв.1 with 3а: «a red frame round the health bar and
		# «+25 %» by it while it lasts» - a danger), while the HUD shows it.
		if String(walker.name) == "Defect" and overlay != null and overlay.hud != null and overlay.hud.is_ancestor_of(walker) and overlay.hud.has_method(&"is_defect_shown") and bool(overlay.hud.call(&"is_defect_shown")):
			return &"danger"
		# The fixer's zone of interference (§8яв, п. 3а: its red outline where the hero stood - the
		# fixer's telegraph), beside the enemies in the wave.
		if walker is FixerZone:
			return &"danger"
		# §8як.18: the healer's aura bursting at its death (AuraBurst in the room: its ring and light red)
		# is the healer's, an enemy's.
		if String(walker.name) == "AuraBurst":
			return &"enemy"
		# A workshop's press is a hazard: its beacon red while it warns (the art bible: its one signal -
		# game-developer-3, the lead), the danger's.
		if walker is MachinePress:
			return &"danger"
		# A boss's bar in the HUD is its health («полоса красная, его здоровье», §8х): the enemy's.
		if String(walker.name) == "BossBar" and overlay != null and overlay.hud != null and overlay.hud.is_ancestor_of(walker):
			return &"enemy"
		# Task 25 §2 (3f95581): the next chamber's mark over the hero (his child, top_level).
		if String(walker.name) == "ChamberMark" and walker.get_parent() == player:
			return &"chamber_mark"
		# The jet line of a pipe on the floor (rules 10.8, 27f1ee4): a hazard's
		# telegraph that hurts the hero is danger; the object itself is the world.
		if walker.name == &"JetMark" and walker.get_parent() is EnvTarget:
			return &"danger"
		# A corpse (D-037, 3dd03ba) is the model its character left: an enemy's lies
		# beside the enemies, the hero's beside him.
		if walker.is_in_group(CharacterVisual.CORPSES_GROUP):
			return &"enemy" if walker.get_parent() == waves else &"hero"
		if walker is Enemy:
			return &"elite" if (walker as Enemy).is_elite else &"enemy"
		for group: StringName in ALLY_GROUPS:
			if walker.is_in_group(group):
				return &"ally"
		# The drum on the hero's forearm (rules 3a, 0d5d4fd): its black chamber, the
		# cursed one of the presets («седьмая камора, фиолетовая»), as on the HUD.
		if String(walker.name) == "Chamber%d" % Drum.BLACK and walker.get_parent() != null and walker.get_parent().get_parent() is DrumArm:
			return &"drum_black"
		if walker == player:
			return &"hero"
		# Rules 8н.15 (task 19, a329569): the hero's portrait in the dialogue's window - its
		# teal rim his colour. The allies' frames are warm, no colour: teal there is wrong.
		if String(walker.name) == "HeroFrame" and _in_talk_panel(walker):
			return &"hero"
		# Task 27 §3 (game-developer's 9d81468): the menu by one of the three (AllyMenu: «Поговорить»
		# and his deed) speaks for him as the talk's panel does - his name in their ochre (§8и.6).
		if String(walker.name) == "AllyMenu" and overlay != null and overlay.is_ancestor_of(walker):
			return &"ally"
		if walker == effects:
			return &"hero_effect"
		if overlay != null:
			var hud := overlay.hud
			if walker == hud.drum_widget.chamber_node(Drum.BLACK):
				return &"drum_black"
			if walker == hud.drum_widget:
				return &"drum"
			if walker.get_parent() != null and String(walker.name).begins_with("Chamber") and overlay.install_screen.is_ancestor_of(walker):
				return &"drum"
			if walker == hud.psychosis_bar:
				return &"psychosis"
			if walker == hud.blind_overlay:
				return &"glitch"
			# The flash and warp of the cursed chamber (rules 3a): the glitch's.
			if walker is CursedFlash:
				return &"glitch"
			if walker == hud.shot_caption:
				return StringName("caption:%s" % hud.shot_caption.shown_kind())
			if walker == hud.get_health_bar():
				return &"health"
			# §8як.8: the plate's number of health - the health's: under HealthCell, or (hud_B4's exact
			# plate, game-developer-3) the labels Number and Max on the plate.
			if String(walker.name) == "HealthCell" and hud.is_ancestor_of(walker):
				return &"health"
			if String(walker.name) in ["Number", "Max"] and walker.get_parent() != null and String(walker.get_parent().name) == "Plate" and hud.is_ancestor_of(walker):
				return &"health"
			if walker.name == &"Dash" and hud.is_ancestor_of(walker):
				return &"dash"
			# The line «ЗАХВАТ» (rules 2.9, D-040): the hero's resource, like the dash.
			if walker.name == &"Grab" and hud.is_ancestor_of(walker):
				return &"grab"
			if walker == hud:
				return &"hud"
			if walker == overlay:
				return &"screens"
		# Rules 8g.18-19 (task 12): a red beacon lamp at a hazard (a switchboard, a
		# pipe, a cylinder, a pit) is danger's; one away from every hazard is the
		# world's, and red there is wrong.
		if arena != null and String(walker.name).begins_with("Beacon") and arena.is_ancestor_of(walker) and walker is Node3D and _at_a_hazard(walker as Node3D):
			return &"danger"
		# Task 13: a hazard's neon assembly (its beacon, its stripes) by a hazard is
		# danger's too.
		if arena != null and walker.has_meta(&"neon_id") and StringName(walker.get_meta(&"neon_id")) == &"neon_hazard" and walker is Node3D and _at_a_hazard(walker as Node3D):
			return &"danger"
		# The art bible §2 (§8г.19): the room's screens ripple violet at the hero's
		# glitch and some at psychosis 40+ - the screen's own (its timing:
		# test_qa_neonroom13).
		if walker.is_in_group(NeonGlow.SCREENS_GROUP):
			return &"screen"
		# §8е.3 (D-049): the Housekeeper's LED board is a screen - violet on the
		# hero's glitch and at 40+ (art bible §2), as the screens are.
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


## The hero seen through the crowd (c910382): his silhouette is his own teal.
func test_the_hero_seen_through_the_crowd_is_teal() -> bool:
	await start_main(4950)
	await stage()
	var ghosts: Array[Node] = player.find_children("*Xray", "GeometryInstance3D", true, false)
	check(not ghosts.is_empty(), "control: the hero has his silhouette through the crowd")
	for ghost: Node in ghosts:
		var material := (ghost as GeometryInstance3D).material_override as ShaderMaterial
		var color: Variant = material.get_shader_parameter(&"color") if material != null else null
		check(color is Color and signal_of(color) == TEAL, "§10.8 the silhouette %s is teal, the hero's: %s" % [ghost.name, color])
	await finish()
	return true
