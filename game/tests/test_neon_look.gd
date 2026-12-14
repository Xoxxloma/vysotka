## Rules §8г.18-19 (task 12), the lead's look at the camera («неона практически
## не видно»): a sign bent of amber tubes with letters SIGN_LETTER high, every
## letter of the four signs in the stroke font, an amber halo round it on the
## wall and a light strong enough to see on it, never the floor; a beacon's lamp
## under its red cap, blinking, no light; at the hero's glitch every sign and
## poster to static at once, the beacons not. (test_neon, game-developer2's, holds
## the rooms' count, the colours and the psychosis ripple.)
extends TestCase


func test_the_letters_of_the_signs_are_tubes() -> bool:
	for text in NeonLook.SIGNS:
		for index in text.length():
			var letter := text.substr(index, 1)
			check(letter == " " or NeonLook.GLYPHS.has(letter), "«%s»: the letter %s in the font" % [text, letter])
		var made := NeonLook.word_mesh(text)
		var mesh := made[0] as ArrayMesh
		check(mesh != null and mesh.get_surface_count() == 1, "«%s»: one mesh of tubes" % text)
		if mesh == null:
			continue
		var box := mesh.get_aabb()
		# Д stands on its feet below the line.
		check(box.size.y >= NeonLook.SIGN_LETTER and box.size.y <= NeonLook.SIGN_LETTER * 1.35, "«%s»: letters %.2f m high (from %.2f)" % [text, box.size.y, NeonLook.SIGN_LETTER])
		check(is_equal_approx(float(made[1]), float(made[1])) and float(made[1]) > NeonLook.SIGN_LETTER * text.length() * 0.5, "«%s»: %.1f m wide" % [text, made[1]])
	return true


func test_a_sign_glows_on_its_wall_not_the_floor() -> bool:
	var sign := NeonLook.sign("КУХНЯ", 3)
	add_node(sign)
	await frames(1)
	var word := sign.get_node(^"Word") as MeshInstance3D
	check(word != null and word.mesh is ArrayMesh, "the tubes")
	var tubes := word.material_override as StandardMaterial3D
	check(tubes.albedo_color.v > 1.5, "bright enough for the glow: %s" % tubes.albedo_color)
	check(absf(tubes.albedo_color.h - NeonLook.AMBER.h) < 0.03, "amber")
	var halo := sign.get_node(^"Halo") as MeshInstance3D
	check(halo != null and (halo.mesh as QuadMesh).size.x > (word.mesh as ArrayMesh).get_aabb().size.x, "a halo on the wall round the word")
	var light := sign.get_node(^"WallLight") as OmniLight3D
	check(light.light_energy >= 2.0, "a light strong enough to see on the wall: %.1f" % light.light_energy)
	check(light.omni_range < light.position.y, "§2.7 never the floor")
	check(not light.shadow_enabled, "no shadow")
	return true


func test_a_beacon_is_a_lamp_under_a_cap() -> bool:
	var beacon := NeonLook.beacon(2.0)
	add_node(beacon)
	await frames(1)
	check(beacon.get_node_or_null(^"Lamp") != null and beacon.get_node_or_null(^"Cap") != null, "a lamp under a cap")
	check(NeonLook.BEACON_RADIUS >= 0.12, "big enough to see from the camera: %.2f m" % NeonLook.BEACON_RADIUS)
	check(beacon.find_children("*", "Light3D", true, false).is_empty(), "§8г.19 no light on the floor")
	var seen := {}
	for i in 90:
		await frames(1)
		seen[snappedf(beacon.lamp.albedo_color.r, 0.01)] = true
	check(seen.size() >= 2, "it blinks: %s" % [seen.keys()])
	return true


## Art bible §2: «во время сбоя у героя мониторы комнаты на мгновение идут
## фиолетовой рябью» - every sign and poster, the beacons not.
func test_the_heros_glitch_turns_them_all_to_static() -> bool:
	var all: Array[NeonGlow] = []
	for seed in 4:
		all.append(NeonLook.sign("ЭТАЖ 3", seed))
	all.append(NeonLook.poster(5))
	var beacon := NeonLook.beacon(2.0)
	for node in all:
		add_node(node)
	add_node(beacon)
	await frames(1)
	Events.drum_fired.emit({"outcome": Drum.OUT_GLITCH, "module": ModuleDb.NONE})
	for node in all:
		check(node.is_glitched(), "%s glitched at the hero's glitch (glitches by psychosis: %s)" % [node.name, node.glitches()])
	check(not beacon.is_glitched(), "a beacon stays red")
	for node in all:
		check(node.is_in_group(NeonGlow.SCREENS_GROUP), "%s among the room's screens" % node.name)
	check(not beacon.is_in_group(NeonGlow.SCREENS_GROUP), "a beacon is no screen")
	var sign := all[0]
	check(sign.tubes.albedo_color.s < 0.1 and sign.tubes.albedo_color.v > 0.2, "task 57: its tubes the glitch's white: %s" % sign.tubes.albedo_color)
	Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"chain"})
	await seconds(NeonGlow.HERO_GLITCH_SEC + 0.2)
	for node in all:
		check(not node.is_glitched(), "%s back after %.2f s" % [node.name, NeonGlow.HERO_GLITCH_SEC])
	check(absf(sign.tubes.albedo_color.h - NeonLook.AMBER.h) < 0.03, "its tubes amber again")
	return true


## The lead: one signal for every screen of a room - a kit's screen with a
## ScreenRipple under it ripples with static at the hero's glitch and comes back.
func test_a_kits_screen_ripples_at_the_heros_glitch() -> bool:
	var thing := Node3D.new()
	var screen := MeshInstance3D.new()
	screen.mesh = QuadMesh.new()
	var own := StandardMaterial3D.new()
	screen.material_overlay = own
	thing.add_child(screen)
	var ripple := ScreenRipple.new()
	thing.add_child(ripple)
	add_node(thing)
	await frames(1)
	check(ripple.is_in_group(NeonGlow.SCREENS_GROUP), "among the room's screens")
	Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"chain"})
	check(not ripple.is_glitched(), "a shot of a module: nothing")
	Events.drum_fired.emit({"outcome": Drum.OUT_GLITCH, "module": ModuleDb.NONE})
	check(ripple.is_glitched(), "the hero's glitch: it ripples")
	var worn := screen.material_overlay as ShaderMaterial
	check(worn != null and worn.get_shader_parameter(&"color") == Palette.GLITCH, "static over its screen (the glitch's white grain)")
	await seconds(NeonGlow.HERO_GLITCH_SEC + 0.2)
	check(not ripple.is_glitched(), "back after %.2f s" % NeonGlow.HERO_GLITCH_SEC)
	check(screen.material_overlay == own, "its own look again")
	return true
