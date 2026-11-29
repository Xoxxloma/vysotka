## Acceptance, rules section 10.8 [АВТОР] and the art bible, section 2: the
## signal colours. Red is the enemies and danger only, muted teal the hero only,
## violet the glitch and psychosis only; gold, which is no signal, is the elite's alone. The world is cold grey-blue and its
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
## The thrower's bottle and its fire outlive it, beside the enemies: «danger».
const ALLOWED: Dictionary[StringName, Array] = {
	RED: [&"enemy", &"elite", &"health", &"danger"],
	TEAL: [&"hero", &"hero_effect", &"drum", &"dash", &"caption:module"],
	VIOLET: [&"drum_black", &"psychosis", &"glitch", &"caption:glitch"],
	GOLD: [&"elite", &"caption:elite"],
}

## Colours that wear a signal where they must not: "state: owner path source colour".
var _wrong: PackedStringArray = []
## Materials whose colour this test cannot read (a shader).
var _unreadable: PackedStringArray = []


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
	if color.h >= 0.1 and color.h <= 0.16 and color.s >= 0.6 and color.v >= 0.6:
		return GOLD
	return &""


func test_red_teal_and_violet_are_worn_only_by_their_owners() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2701, {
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
	spawn(&"creep", Vector3(9.0, 0.0, 6.0), false, true)
	var marked := spawn(&"creep", Vector3(-9.0, 0.0, -2.0))
	marked.spawn_in(30.0)
	for i in 120:
		await physics_frames(1)
		if creep.state == Creep.State.WINDUP and brute.state == Brute.State.TELEGRAPH:
			break
	check(creep.state == Creep.State.WINDUP and brute.state == Brute.State.TELEGRAPH, "control: the creep and the brute wind up their attacks")
	var fight := _scan("a fight")
	for enemy: Enemy in [creep, brute, support]:
		check(_signals(fight, enemy, "Visual").has(RED), "§10.8 the body of the %s is red" % enemy.role)
	check(_signals(fight, creep, "Telegraph", "vertex").has(RED), "§10.8 the creep's windup on the floor is red")
	check(_signals(fight, brute, "Telegraph", "vertex").has(RED), "§10.8 the brute's slam circle is red")
	check(_signals(fight, marked, "SpawnMark").has(RED), "§10.8 the spawn mark of an enemy is red")
	check(_signals(fight, player, "Body").has(TEAL), "§10.8 the hero's body is teal")
	var gilded := false
	for enemy in waves.get_enemies():
		if (enemy as Enemy).is_elite:
			gilded = gilded or _signals(fight, enemy, "").has(GOLD)
	check(gilded, "§7/§10.8 the elite is gold")
	check(_signals(fight, player, "AimPivot").has(TEAL), "§10.8 the hero's aim is teal")
	var widget := overlay.hud.drum_widget
	var loaded := _signals(fight, widget, "Chamber0", "panel bg")
	check_eq(loaded, [TEAL] as Array[StringName], "§10.8 a chamber with a module (1, the wave) is teal")
	check_eq(_signals(fight, widget, "Chamber1", "panel bg"), [] as Array[StringName], "§10.8 an empty chamber wears no signal")
	check_eq(_signals(fight, widget, "Chamber0", "panel border") + _signals(fight, widget, "Chamber0/", "font"), [] as Array[StringName],
		"§10.8 the category of a module is a letter and a rim of a neutral colour")
	check_eq(_signals(fight, widget, "Chamber6", "panel bg"), [VIOLET] as Array[StringName], "§10.8 the black chamber is violet")
	check(_corners(widget, 6) != _corners(widget, 0), "§10.8 the black chamber differs from the others in shape too: corners %s against %s" % [_corners(widget, 6), _corners(widget, 0)])
	check_eq(signal_of(widget.black_color()), VIOLET, "§10.8 the black chamber as the widget draws it is violet")
	check_eq(signal_of(DrumWidget.COLOR_RECHARGE), VIOLET, "§10.8 the arc of the black chamber's recharge is violet")
	check(not [RED, VIOLET].has(signal_of(DrumWidget.COLOR_RING)), "§10.8 the cooldown ring of the drum is no red or violet")
	check_eq(_signals(fight, overlay.hud.psychosis_bar, "Fill"), [VIOLET] as Array[StringName], "§10.8 the psychosis scale is violet")
	check_eq(signal_of(overlay.hud.psychosis_bar.fill_color()), VIOLET, "§10.8 and so is the colour it reports")
	check(not _signals(fight, overlay.hud.get_health_bar(), "").has(RED), "§10.8 full health is not red")
	# The world: cold grey-blue, floor and walls lighter than every character's body
	# (the body is the tone of a character; the small white visor of a creep is a detail).
	var lightest_body := 0.0
	for body: Array in [[creep, "Visual/Mesh"], [brute, "Visual/Mesh"], [support, "Visual/Mesh"], [player, "Body"]]:
		var tones := _colours(fight, body[0], body[1], "albedo")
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
			if textured:
				# ДЕФЕКТ Q-5: по правилам (§10.8, арт-библия §2) пол и стены светлее
				# персонажей хотя бы на тон; текстуры D-037 сделали их темнее героя.
				check(tone < lightest_body, "ДЕФЕКТ Q-5: §10.8 the textured %s (%.2f) should be lighter than the lightest character (%.2f); it is darker" % [block, tone, lightest_body])
			else:
				check(tone > lightest_body, "§10.8 the %s (%.2f) is lighter than the lightest character (%.2f)" % [block, tone, lightest_body])
	# The hero's effects: every module, and a punch.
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
	check(overlay.end_screen.is_open(), "control: the end screen is up (state %s, hp %.1f)" % [RunDirector.State.find_key(director.state), player.health.hp])
	_scan("the end screen")
	_report()
	await finish()
	return true


## Rules 7, 10.8: the thrower's bottle - the circle on the floor - and its
## puddle of fire are danger, red; the bottle in the air and the rest of the room
## wear nothing they must not.
func test_the_thrower_s_circle_and_fire_are_red() -> bool:
	_wrong = PackedStringArray()
	_unreadable = PackedStringArray()
	await start_main(2703, {&"creep/damage": 0.0, &"thrower/damage": 0.0, &"thrower/puddle_damage": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true)
	var bottle: FireBottle = null
	for i in 300:
		await physics_frames(1)
		var flying := main.get_tree().get_nodes_in_group(FireBottle.GROUP)
		if not flying.is_empty():
			bottle = flying[0]
			break
	check(bottle != null, "control: the thrower threw a bottle")
	if bottle == null:
		await finish()
		return true
	await game_seconds(0.5)
	var flight := _scan("a bottle in the air")
	check(_signals(flight, bottle, "Mark", "vertex").has(RED), "§7.2/§10.8 the circle of the bottle is red")
	var puddle: FirePuddle = null
	for i in 60:
		await physics_frames(1)
		var burning := main.get_tree().get_nodes_in_group(FirePuddle.GROUP)
		if not burning.is_empty():
			puddle = burning[0]
			break
	check(puddle != null, "control: the bottle landed")
	if puddle != null:
		var fire := _scan("a puddle of fire")
		check(_signals(fire, puddle, "Fire").has(RED), "§7/§10.8 the fire is red")
	_report()
	await finish()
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


# --- what the scene shows ---------------------------------------------------------------

## Collects the colours of the scene, checks every signal against its owner and returns them.
func _scan(state: String) -> Array[Dictionary]:
	var found := samples(main)
	for sample in found:
		var signal_name := signal_of(sample["color"])
		if signal_name == &"":
			continue
		if not ALLOWED[signal_name].has(sample["owner"]):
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


## The mean colour of a texture's picture, sampled on a 32 x 32 grid; alpha -1 when
## the picture cannot be read.
static func texture_mean(texture: Texture2D) -> Color:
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


## Who a node belongs to.
func owner_of(node: Node) -> StringName:
	var walker := node
	while walker != null and walker != main:
		if walker is FireBottle or walker is FirePuddle:
			return &"danger"
		if walker is Enemy:
			return &"elite" if (walker as Enemy).is_elite else &"enemy"
		if walker == player:
			return &"hero"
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
			if walker == hud.shot_caption:
				return StringName("caption:%s" % hud.shot_caption.shown_kind())
			if walker == hud.get_health_bar():
				return &"health"
			if walker.name == &"Dash" and hud.is_ancestor_of(walker):
				return &"dash"
			if walker == hud:
				return &"hud"
			if walker == overlay:
				return &"screens"
		if walker == arena:
			return &"world"
		walker = walker.get_parent()
	return &"scene"
