## Acceptance, rules §10.8 and the art bible §2: the signal colours on the real scene - red the enemies and danger
## only, teal the hero only, the glitch's static (no hue), the ochre our own three's, no violet (§8яу.1, 6); the world
## grey-blue and lighter than the characters. The colours given (materials, vertex, UI), not what the eye sees.
extends "res://tests/qa/qa_colors.gd"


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


## Rules §8як.8: the panel's own colours, drawn on its arcs (no node to read - by the constants in
## ui/hud_dial.gd): health the hero's teal, the dashes a cold blue #7FA9FF (not the health's), the drum's recharge
## ring a light #D3F4EF, the armour steel (no signal), the psychosis static; no red in the circle, its edge or the
## arcs' backs.
func test_the_panel_s_colours_by_8yak8() -> bool:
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


## Rules §8ya-d.5v: the chambers' effects on the presets' drum a realistic monochrome - white light, grey dust
## and smoke, dark debris; no hero teal, no amber. «Импульс» (ChamberFx.impulse) and «Синтез» (its core's blast,
## 0.5 s in the air + 1.5 s of its draw).
func test_the_presets_chambers_effects_are_monochrome() -> bool:
	_fresh_scan()
	await start_main(2705, {&"creep/hp": 100000.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0})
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
		var colours := REACH.effect_colours(seen, effects)
		check(not colours.is_empty(), "control: «%s»'s effects seen" % id)
		check(not colours.any(func(c: Color) -> bool: return signal_of(c) == TEAL), "§8яд.5в «%s»'s effects carry no teal: %s" % [id, colours.filter(func(c: Color) -> bool: return signal_of(c) == TEAL).slice(0, 3)])
		var amber := colours.filter(func(c: Color) -> bool: return _amber(c))
		check(amber.is_empty(), "§8яд.5в «%s»'s effects carry no amber: %s" % [id, amber.slice(0, 3)])
		await game_seconds(1.5)
	_report()
	await finish()
	return true


## Rules §8ya-d.5v, the rest of the chambers: «Стриж», «Помеха», «Разрядник», «Панцирь», «Керогаз» (its canister's
## landing and its fire), «Таран-привод», «Сцепка» - no teal, no amber, no red, no violet (an overclock's and a
## discharge's, §8яу.6, 18-19). The presets' drum, two creeps to chain. «Рельса» and «Гарпун» are amber by §8яу.32 -
## left out of the scan (REACH_AMBER).
func test_the_rest_of_the_chambers_effects_are_monochrome() -> bool:
	_fresh_scan()
	await start_main(2706, {&"creep/hp": 100000.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	var _one := spawn(&"creep", player.global_position + Vector3(2.5, 0.0, 0.0))
	var _two := spawn(&"creep", player.global_position + Vector3(3.5, 0.0, 1.0))
	aim(Vector3.RIGHT)
	await game_seconds(0.5)
	# Rules §8яф.4: «Таран-привод» and «Сцепка» are passive trophies - no cast of theirs (the sweep's and the
	# chain's colours: test_chambers23).
	var rows: Array = [[&"stun", 0.25], [&"chain", 0.15], [&"casing", 0.3], [&"arson", 1.2]]
	# «Стриж»'s trail and landing ring white too.
	rows.push_front([&"lunge", 0.15])
	for row: Array in rows:
		var id: StringName = row[0]
		effects.cast(id)
		await game_seconds(float(row[1]))
		await physics_frames(3)
		var seen := _scan("the presets' %s" % id)
		var colours := REACH.effect_colours(seen, effects)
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


## §8яу.32: «Гиперболоид» and «Гарпун» amber by the rule - left out of the monochrome (qa_reach.gd).
const REACH := preload("res://tests/qa/qa_reach.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")


func _owners_scene(models: float) -> void:
	_fresh_scan()
	await start_main(2701, {
		&"art/models": models,
		&"loot/module_chance": 1.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"creep/hp": 500.0, &"brute/hp": 2000.0,
		# §7 «Громила задания 60.9» p. 1: its circle only with the hero at its back (head on it grabs); it stands, «Наскок» off, the circle held 5 s for the creep's windup.
		&"brute/leap_from": 99.0, &"brute/speed": 0.0, &"brute/telegraph": 5.0,
	})
	no_hit_stop()
	await stage()
	# The loop's drum (§8б.2): the wave in 1, the chain in 3, a passive in 5, the rest empty.
	LoopDrum.lay(drum, [&"wave", LoopDrum.EMPTY, &"chain", LoopDrum.EMPTY, &"kinetic"])
	place_player(HERO)
	aim(Vector3.RIGHT)
	# A fight: every role, attacks wound up, an elite, an enemy under its spawn mark.
	var creep := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0), true)
	var brute := spawn(&"brute", HERO + Vector3(0.0, 0.0, -2.5), true)
	brute.face(Vector3.FORWARD)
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
	# Rules 10.8: with a model the role is the spot underfoot - dark red under an enemy, teal under the hero;
	# the body is the model's picture, red in an enemy's eyes and iron only, teal in the hero's lenses and drum
	# only. Without a model the capsule wears the colour of the role.
	for character: Node3D in [creep, brute, support, player]:
		var role := "the hero" if character == player else "the %s" % (character as Enemy).role
		var wanted := TEAL if character == player else RED
		var foreign := RED if character == player else TEAL
		var reads := toon_reads(character)
		if has_model(character) and character == player:
			# §8яд.5г: his mark underfoot a thin teal ring with a dark edge, not the soft spot; his
			# silhouette's line teal.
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
	# Rules 7 (D-043): no gold; the elite is red, its glow brighter, its spot a bigger, deeper red.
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
	# (dial_look absent or not a bool: a plain drum.)
	var dial_look: Variant = widget.get(&"dial_look")
	if dial_look is bool and dial_look:
		# §8як.8: the drum in the panel's circle - no category there: an active chamber the hero's teal, its
		# rim teal, its letters white (replaces §10.1 and §10.8's category).
		check_eq(_signals(fight, widget, "Chamber0/", "font"), [] as Array[StringName], "§8як.8 an active chamber's letters white (no signal)")
		check_eq(_signals(fight, widget, "Chamber0", "panel border"), [TEAL] as Array[StringName], "§8як.8 an active chamber's rim teal")
	else:
		check_eq(_signals(fight, widget, "Chamber0", "panel border") + _signals(fight, widget, "Chamber0/", "font"), [] as Array[StringName],
			"§10.8 the category of a module is a letter and a rim of a neutral colour")
	# §8яу.1: no black chamber - six chambers, none with the overclock's edge while none is overclocked.
	check_eq(drum.drum.chamber_count(), 6, "§8яу.1 the drum's six chambers")
	for chamber in drum.drum.chamber_count():
		check(not _signals(fight, widget, "Chamber%d" % chamber, "panel bg").has(VIOLET), "§8яу.1 chamber %d is no violet (no cursed one)" % (chamber + 1))
	check(not [RED, VIOLET].has(signal_of(DrumWidget.COLOR_RING)), "§10.8 the cooldown ring of the drum is no red or violet")
	# §8як.8: the psychosis an arc the panel draws (its scale's ColorRects hidden) - the colour it draws in.
	check(overlay.hud.psychosis_bar.fill_color() == preload("res://art/static_look.gd").KEY and preload("res://art/static_look.gd").wears(overlay.hud.psychosis_bar), "§10.8, §8як.8, task 57: the psychosis' arc static")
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
			# Q-5 (fixed): the textured blocks too.
			check(tone > lightest_body, "§10.8 the %s%s (%.2f) is lighter than the lightest character (%.2f)" % ["textured " if textured else "", block, tone, lightest_body])
	# The hero's effects: every module, and a punch. The chambers' monochrome (8ya-d.5v) -
	# test_the_presets_chambers_effects_are_monochrome.
	for id: StringName in [&"wave", &"arson", &"uppercut", &"chain", &"ram", &"heartburst", &"rage", &"casing", &"stim", &"rewind"]:
		effects.cast(id)
		await physics_frames(3)
		_scan("the module %s" % id)
	await game_seconds(0.5)
	await tap(&"punch")
	await physics_frames(2)
	_scan("a punch")
	# A strong strike at the brute, and low health.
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
	var low := _scan("a strong strike at the brute, low health")
	check(_signals(low, overlay.hud.get_health_bar(), "", "fill bg").has(RED), "§10.8 low health is red")
	player.health.heal(1000.0)
	# The drum's captions and the glitch.
	place_player(HERO)
	drum.advance(20.0)
	drum.drum.hammer = 0
	await tap(&"drum_fire")
	await frames(2)
	_scan("the caption of a module")
	# A misfire's caption as the drum says it (a passive one fires only in a drum with no firing chamber, §8яу.51).
	Events.caption_requested.emit(DrumController.shot_caption(Contracts.shot({"outcome": Drum.OUT_MISFIRE, "module": &"kinetic", "chamber": 4, "misfire_reason": Drum.REASON_PASSIVE})), Drum.OUT_MISFIRE)
	await frames(2)
	var misfire := _scan("the caption of a misfire")
	check(not _signals(misfire, overlay.hud.shot_caption, "").has(TEAL) and not _signals(misfire, overlay.hud.shot_caption, "").has(RED),
		"§10.8 «ОСЕЧКА» wears no signal of the hero or of danger")
	# §8яу.6: an overclocked chamber marked on the widget (its edge drawn by the widget itself).
	check(drum.drum.overclock(&"chain"), "control: «Разрядник» overclocked")
	await frames(2)
	check(widget.is_overclocked(2), "§8яу.6 the widget marks the overclocked chamber (3)")
	_scan("an overclocked chamber")
	drum.advance(20.0)
	drum.drum.hammer = 2
	await tap(&"drum_fire")
	# The wheel holds the hammer on the overclocked one (§8яу.50): the mark over him wears its static edge, a shader
	# this scan cannot read - the hammer on to the plain wave, as the old loop turned it.
	drum.drum.hammer = 0
	await frames(2)
	_scan("an overclocked shot")
	check(not has_caption("СБОЙ", &"glitch"), "§8яу.1 an overclocked shot is no glitch: no «СБОЙ»")
	# The pause (no module lies in the loop's rooms: the elites' modules went with the old drum, §8д.21).
	await game_seconds(1.5)
	await press_key(KEY_ESCAPE)
	await frames(2)
	_scan("the pause menu")
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(not PauseOverlay.is_menu_open(tree) and not tree.paused, "control: the pause menu is closed (paused %s)" % tree.paused)
	# The old end screen went with §8н (the death leads to the basement's summary, its colours the
	# basement's and the summary's suites').
	_report()
	await finish()


## Rules 7.2, 10.8 (D-039): the shooter's aim line is red, and so are its rivets in the air (danger); the rest
## of the room wears nothing it must not.
func test_the_shooter_s_aim_line_and_rivets_are_red() -> bool:
	_fresh_scan()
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


## Rules 10.8, art bible 2: the props on the obstacles are the world - no red (the enemies' and danger's), no
## teal (the hero's), no violet. Their pictures are drawn as they are (no toon): a point of a picture that reads as
## a signal is that signal; a share up to SPECKS_SHARE is specks of compression.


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


## An amber (the technics' orange, §8яб.8 before 8ya-d.5v): a hue of 0.05-0.11, saturated, lit.
static func _amber(color: Color) -> bool:
	return color.a >= 0.15 and color.s >= 0.5 and color.v >= 0.3 and color.h >= 0.05 and color.h <= 0.11


## The hero seen through the crowd: his silhouette is his own teal.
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
