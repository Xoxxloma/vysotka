## Task 57 (the author's pick, variant D, put to work with batch 58): the glitch and
## psychosis are running black-and-white static in a steady thin white contour, not
## violet. What is drawn in the static's key turns to static on a canvas that wears
## its material - the psychosis' arc, the overclock's edge and card rim, the
## breakdown's fill and the glitch's stripes; the world's: the mark over the hero, a
## phantom's body, the fists of an overclocked chamber next. Its grain grows with
## psychosis. Its shaders are made at a run's start. «Рассинхрон» (§8яф.18): an
## enemy out of sync wears the static over its body for as long as it is out.
extends TestCase

const STATIC := preload("res://art/static_look.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const DESYNC_LOOK := preload("res://drum/desync_look.gd")
const SOURCE := &"test_static_look58"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

func cleanup() -> void:
	super.cleanup()
	STATIC.set_power(0.0)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	Upgrades.clear()


func test_the_key_is_no_colour_anyone_wears_and_turns_to_static_where_worn() -> bool:
	check(STATIC.KEY.g > 0.99 and STATIC.KEY.r < 0.01 and STATIC.KEY.b < 0.01, "the key: pure green, worn by nothing else")
	var canvas := Control.new()
	add_node(canvas)
	check(not STATIC.wears(canvas), "control: a plain canvas draws its colours as they are")
	STATIC.wear(canvas)
	check(STATIC.wears(canvas) and canvas.material == STATIC.ui_material(), "a canvas that wears it: the one shared material")
	var own := Control.new()
	own.material = CanvasItemMaterial.new()
	add_node(own)
	STATIC.wear(own)
	check(not STATIC.wears(own), "a canvas with a material of its own keeps it")
	var code := (STATIC.ui_material().shader as Shader).code
	check(code.contains("fwidth"), "the contour is the drawing's own anti-aliased edge (no second drawing)")
	check_eq(STATIC.WHITE, Palette.GLITCH, "its white the glitch's")
	check_eq(STATIC.BLACK, Palette.GLITCH_DEEP, "its black the glitch's deep")
	return true


func test_its_grain_grows_with_psychosis() -> bool:
	check_near(STATIC.power_of(0.0), STATIC.POWER_FLOOR, "calm at nought - still running")
	check_near(STATIC.power_of(100.0), 1.0, "harshest at 100")
	check(STATIC.power_of(40.0) < STATIC.power_of(70.0), "harsher at 70 than at 40")
	STATIC.set_power(70.0)
	check_near(float(STATIC.ui_material().get_shader_parameter(&"power")), STATIC.power_of(70.0), "the interface's static at 70's power")
	check_near(float(STATIC.phantom_material().get_shader_parameter(&"power")), STATIC.power_of(70.0), "a phantom's too")
	check_near(float(STATIC.breakdown_material().get_shader_parameter(&"calm")), 1.0, "the breakdown's static is the calm one (the author's sheet)")
	return true


func test_the_psychosis_arc_is_static_in_its_contour_at_every_height() -> bool:
	var arc := PsychosisArc.new()
	add_node(arc)
	await frames(1)
	check(STATIC.wears(arc), "task 57: the arc's canvas wears the static")
	for total: float in [10.0, 45.0, 85.0]:
		Events.psychosis_changed.emit(total, 0.0, total)
		check_eq(arc.fill_color(), STATIC.KEY, "psychosis %.0f: its fill static" % total)
		check_near(STATIC.power(), STATIC.power_of(total), "psychosis %.0f: the static's power by it" % total)
	check_eq(HudDial.COLOR_PSY_WORD, Palette.GLITCH_PALE, "its number and caption a steady cold white")
	check(HudDial.COLOR_PSY_BACK.s < 0.3 and Palette.luminance(HudDial.COLOR_PSY_BACK) < 0.15, "its track dark, colourless: %s" % HudDial.COLOR_PSY_BACK)
	return true


func test_the_overclock_is_static_on_the_card_and_in_the_world() -> bool:
	var button := Button.new()
	add_node(button)
	OVERCLOCK.style_card(button)
	check(STATIC.wears(button), "§8яу.6: the card's canvas wears the static")
	var box := button.get_theme_stylebox(&"normal") as StyleBoxFlat
	check(box != null and box.border_color == STATIC.KEY and box.anti_aliasing, "its border static, anti-aliased (its edges the white line)")
	check(box.border_width_left >= 4, "wide enough for a grain between its two lines: %d" % box.border_width_left)
	check_eq(OVERCLOCK.NOTE_COLOR, Palette.GLITCH_PALE, "its price's line a cold white")
	var picture := load(OVERCLOCK.EDGE_PICTURE) as Texture2D
	var material := STATIC.picture_material(picture)
	check(material != null and material.get_shader_parameter(&"picture") == picture, "the mark over the hero: its toothed ring's shape in the world's static")
	check(material == STATIC.picture_material(picture), "one material a picture")
	check(float(material.get_shader_parameter(&"backing")) > 0.3, "a dark rim round it (it reads on a light tile)")
	return true


func test_the_breakdown_is_calm_static_or_a_steady_white_frame() -> bool:
	var loop := PsychosisLoop.new()
	add_node(loop)
	await frames(1)
	var fill := loop.get_fill()
	check(fill.material == STATIC.breakdown_material(), "the breakdown's fill: the calm static")
	check(Color(fill.color, 1.0) == STATIC.KEY and is_equal_approx(fill.color.a, PsychosisLoop.FILL_ALPHA), "at half (§8в.12): %s" % fill.color)
	var edge := loop.get_frame().get_theme_stylebox(&"panel") as StyleBoxFlat
	check(edge != null and Color(edge.border_color, 1.0).is_equal_approx(Palette.GLITCH), "the glitches off: a steady white frame, no grain")
	loop.burst(2)
	var stripes := loop.find_children("Stripe*", "ColorRect", true, false)
	check(not stripes.is_empty(), "control: its stripes")
	for stripe: ColorRect in stripes:
		if stripe.visible:
			check(stripe.material == STATIC.ui_material() and stripe.color.g > 0.5 and stripe.color.r < 0.05, "a burst's stripe static: %s" % stripe.color)
	return true


func test_a_phantom_and_an_overclocked_fist_wear_the_world_s_static() -> bool:
	var phantom := Phantom.scene(false).instantiate() as Enemy
	phantom.setup(null, null)
	add_node(phantom)
	phantom.set_physics_process(false)
	await frames(Phantom.MODEL_WAIT_FRAMES + 2)
	var ghost := phantom.get_node(^"Phantom") as Phantom
	check(not ghost.rims().is_empty(), "control: its shell")
	for rim in ghost.rims():
		check(rim.material_override == STATIC.phantom_material(), "§8в.12, task 57: %s in the phantom's static" % rim.name)
	check(float(STATIC.phantom_material().get_shader_parameter(&"white_only")) > 0.5, "its white grains only: its red spot and eyes seen through")
	check_eq(DrumLoop.color_of(DrumLoop.Glow.OVERCLOCKED), Palette.GLITCH, "an overclocked chamber next: the fists the glitch's white (their ball static)")
	return true


func test_the_run_s_start_makes_its_shaders() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	var pictures: Array[Texture2D] = [load(OVERCLOCK.EDGE_PICTURE) as Texture2D]
	(load("res://art/static_look.gd") as GDScript).set(&"_warmed", false)
	STATIC.warm(holder, Vector3(0.0, -6.0, 0.0), pictures)
	var warm := holder.get_node_or_null(STATIC.NAME_WARM)
	check(warm != null, "engineering.md §7: the statics drawn once at the start")
	if warm != null:
		var drawn := warm.find_children("*", "", true, false)
		var materials: Array = []
		for node in drawn:
			if node is CanvasItem and (node as CanvasItem).material != null:
				materials.append((node as CanvasItem).material)
			if node is GeometryInstance3D and (node as GeometryInstance3D).material_override != null:
				materials.append((node as GeometryInstance3D).material_override)
		var names := ["the interface's", "the breakdown's", "a body's", "a phantom's", "the desync's", "the mark's picture"]
		var wanted: Array[Material] = [STATIC.ui_material(), STATIC.breakdown_material(), STATIC.body_material(), STATIC.phantom_material(), STATIC.desync_material(), STATIC.picture_material(pictures[0])]
		for i in wanted.size():
			check(materials.has(wanted[i]), "%s static warmed" % names[i])
	await frames(STATIC.WARM_FRAMES + 2)
	check(holder.get_node_or_null(STATIC.NAME_WARM) == null, "then gone")
	STATIC.warm(holder, Vector3.ZERO, pictures)
	check(holder.get_node_or_null(STATIC.NAME_WARM) == null, "once a game")
	return true


func test_desync_an_enemy_out_of_sync_wears_the_static_while_it_is() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var controller: DrumController = rig.drum
	var trophies: Trophies = rig.trophies
	var rng := RandomNumberGenerator.new()
	rng.seed = 58
	controller.setup(rng)
	controller.combat_active = true
	check(controller.take_trophy(&"desync") >= 0, "control: «Рассинхрон» held")
	var near := CREEP_SCENE.instantiate() as Enemy
	near.setup(null, null)
	near.position = Vector3(2.0, 0.0, 0.0)
	add_node(near)
	near.health.max_hp = 5000.0
	near.health.reset()
	near.set_physics_process(false)
	var look := DESYNC_LOOK.attach(holder, controller)
	await physics_frames(3)
	check(controller.drum.overclock(&"wave"), "control: the wave overclocked")
	controller.drum.hammer = 0
	controller.advance(controller.cooldown_left() + 0.01)
	check(controller.spin_shot(), "control: the drum fired")
	check(trophies.desynced().has(near), "control: the one it hit out of sync")
	await frames(3)
	check(look.call(&"marked").has(near), "§8яф.18: the one out of sync wears the glitch's static")
	var shells: Array = look.call(&"shells_of", near)
	check(not shells.is_empty(), "its shell over its body")
	for shell: MeshInstance3D in shells:
		check(shell.material_override == STATIC.desync_material() and shell.visible, "%s in the static's desync" % shell.name)
	trophies.advance(6.0)
	await frames(2)
	check(not look.call(&"marked").has(near), "in sync again: the static gone")
	for shell in shells:
		check(not is_instance_valid(shell) or (shell as Node).is_queued_for_deletion(), "its shell gone")
	return true
