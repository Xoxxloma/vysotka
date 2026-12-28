## The finds on the floor - «Паёк», «Кассета», «Ящик»: each its model, a soft ring of light under it, a hologram
## card over it facing the camera, never edge-on; the cassette's core its card's colour. Their materials kept
## from the fighting room's warm-up (engineering §11).
extends TestCase

const FindHolo := preload("res://pickups/find_holo.gd")
const CAMERA_AT := Vector3(0.0, 13.0, 9.0)


func _camera() -> Camera3D:
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_position = CAMERA_AT
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.make_current()
	return camera


func _hue_near(color: Color, other: Color) -> bool:
	return absf(color.h - other.h) < 0.03 and absf(color.s - other.s) < 0.1


## The card's face turned from the camera at most this (cos), over its sway.
func _faces(holo: Node3D) -> float:
	var to := (CAMERA_AT - holo.global_position).normalized()
	return holo.global_basis.z.normalized().dot(to)


func test_the_ration_of_an_upgrade() -> bool:
	_camera()
	var holder := add_node(Node3D.new()) as Node3D
	var pickup := UpgradePickup.new()
	pickup.poster_ids = Upgrades.candidates({})
	holder.add_child(pickup)
	await physics_frames(2)
	check(pickup.is_in_group(Groups.UPGRADE_PICKUPS), "control: an upgrade as before")
	var title := pickup.find_child("Title", true, false) as Label3D
	check(title != null and title.text == Strings.of(UpgradePickup.TITLE), "its title as before")
	var model := pickup.find_child("Model", true, false) as Node3D
	check(model != null and model.get_meta(&"find", "") == "pickup_ration", "35.8 «Паёк»: its parcel")
	check(model != null and not model.find_children("*", "MeshInstance3D", true, false).is_empty(), "control: its model drawn")
	var light := pickup.find_child("FloorLight", true, false) as OmniLight3D
	check(light != null and light.light_color == FindLook.AMBER, "35.8 an amber light on the floor under it")
	var ring := pickup.find_child("FloorRing", true, false) as MeshInstance3D
	check(ring != null and _hue_near((ring.material_override as StandardMaterial3D).albedo_color, FindLook.AMBER), "and its soft amber ring")
	var holo := pickup.find_child("Holo", true, false) as FindHolo
	check(holo != null, "35.8 its hologram over it")
	if holo == null:
		return true
	var shows: Array[String] = holo.shows
	check(not shows.is_empty() and shows.all(func(path: String) -> bool: return path.begins_with(CardKind.POSTER_DIR)), "its cards the upgrades' posters: %d" % shows.size())
	var worst := 1.0
	var seen: Dictionary = {}
	for i in 60:
		await seconds(0.25)
		worst = minf(worst, _faces(holo))
		seen[holo.shown()] = true
	check(worst > 0.75, "facing the camera, never edge-on: its worst turn cos %.2f" % worst)
	seen.erase(-1)
	check(seen.size() >= 2, "it goes through them: %d seen" % seen.size())
	check(holo.shown_texture() != null, "control: a poster shown")
	return true


## A find gone with pictures asked of the loader's threads takes them: none left asked (left, they leak at
## the game's end). The threads forced (headless asks none): one picture, gone the same frame - the main
## thread waits in the taking, makes no texture while the thread loads.
func test_its_pictures_taken_when_gone() -> bool:
	var holder := add_node(Node3D.new()) as Node3D
	var holo: FindHolo = FindLook.HOLO.new()
	var shows: Array[String] = []
	var tints: Array[Color] = []
	FindLook.upgrade_shows(Upgrades.candidates({}), shows, tints)
	var unloaded := shows.filter(func(path: String) -> bool: return not ResourceLoader.has_cached(path))
	check(not unloaded.is_empty(), "control: a picture not loaded yet: %d of %d" % [unloaded.size(), shows.size()])
	if unloaded.is_empty():
		return true
	holo.shows = [unloaded[0]] as Array[String]
	holo.tints = [tints[0]] as Array[Color]
	# Its static `threaded` through the script as a resource (the class's own set() is not static).
	var holo_script: Script = FindLook.HOLO
	var before: Variant = holo_script.get(&"threaded")
	holo_script.set(&"threaded", true)
	check(holo_script.get(&"threaded") == true, "control: the threads forced")
	holder.add_child(holo)
	var asked: Array[String] = holo.asked()
	check_eq(asked.size(), 1, "control: its picture asked of the loader's threads")
	holder.remove_child(holo)
	holo_script.set(&"threaded", before)
	check(holo.asked().is_empty(), "gone, none left asked")
	for path in asked:
		check_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "%s taken" % path.get_file())
	holo.free()
	return true


## Headless, rations laid at once (as a room's rewards) ask none of the loader's threads (the dummy renderer's
## textures are not safe across threads: «Parameter "t" is null»); their pictures still shown - loaded on the
## main thread as each comes up.
func test_headless_its_pictures_never_asked_of_the_threads() -> bool:
	check_eq(DisplayServer.get_name(), "headless", "control: headless")
	var holder := add_node(Node3D.new()) as Node3D
	var holos: Array[FindHolo] = []
	for i in 3:
		var pickup := UpgradePickup.new()
		pickup.poster_ids = Upgrades.candidates({})
		pickup.position = Vector3(i * 2.0, 0.0, 0.0)
		holder.add_child(pickup)
		holos.append(pickup.find_child("Holo", true, false) as FindHolo)
	check(holos.all(func(holo: Node3D) -> bool: return holo != null), "control: three holograms")
	if not holos.all(func(holo: Node3D) -> bool: return holo != null):
		return true
	var asked := 0
	var pending := 0
	for holo in holos:
		asked += holo.asked().size()
		for path: String in holo.shows:
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				pending += 1
	check_eq(asked, 0, "headless: no picture asked of the loader's threads")
	check_eq(pending, 0, "none of their pictures in the threads")
	await seconds(FindLook.HOLO.EVERY + 0.3)
	for holo in holos:
		check(holo.shown_texture() != null, "its poster shown all the same")
	return true


func test_the_cassette_of_an_augmentation() -> bool:
	_camera()
	var holder := add_node(Node3D.new()) as Node3D
	var pickup := AugmentPickup.new()
	holder.add_child(pickup)
	await physics_frames(2)
	var model := pickup.find_child("Model", true, false) as Node3D
	check(model != null and model.get_meta(&"find", "") == "pickup_cassette", "35.8 «Кассета»")
	var lights := pickup.find_children("*", "Light3D", true, false)
	check(not lights.is_empty() and lights.all(func(light: Node) -> bool: return (light as Light3D).light_color == Palette.HERO), "its lights the hero's teal (§8b.7: into his drum)")
	var holo := pickup.find_child("Holo", true, false) as FindHolo
	var core := pickup.find_child("Core", true, false) as MeshInstance3D
	check(holo != null and core != null, "35.8 its hologram and its core")
	if holo == null or core == null:
		return true
	var shows: Array[String] = holo.shows
	var tints: Array[Color] = holo.tints
	check(shows.size() > 1 and tints.all(func(tint: Color) -> bool: return tint == FindLook.PASSIVE), "§8яяг its cards passive ones, by turns: %s" % [shows])
	var seen: Dictionary = {}
	for i in 40:
		await seconds(0.25)
		var shown: int = holo.shown()
		if shown < 0:
			continue
		var color := ((core.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color
		check(color == tints[shown], "the core the colour of the card shown: %s" % shows[shown].get_file())
		seen[shown] = true
	check(seen.size() > 1, "the cards by turns: %s" % [seen.keys()])
	return true


## The choice after the run's first fight (§8яяг.4): the run's chamber on its hologram, the core teal.
func test_the_cassette_of_the_chamber_s_own() -> bool:
	_camera()
	var holder := add_node(Node3D.new()) as Node3D
	var pickup := AugmentPickup.new()
	pickup.own_of = &"wave"
	holder.add_child(pickup)
	await physics_frames(2)
	var holo := pickup.find_child("Holo", true, false) as FindHolo
	var core := pickup.find_child("Core", true, false) as MeshInstance3D
	check(holo != null and core != null, "its hologram and its core")
	if holo == null or core == null:
		return true
	check_eq(holo.shows, [CardKind.icon_path(&"wave")] as Array[String], "the chamber's icon alone")
	var left := 40
	while holo.shown() < 0 and left > 0:
		await seconds(0.25)
		left -= 1
	check_eq(((core.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color, FindLook.TEAL, "the core teal")
	return true


func test_the_case_of_a_trophy() -> bool:
	_camera()
	var holder := add_node(Node3D.new()) as Node3D
	var pickup := AugmentPickup.new()
	pickup.trophy = true
	holder.add_child(pickup)
	await physics_frames(2)
	var model := pickup.find_child("Model", true, false) as Node3D
	check(model != null and model.get_meta(&"find", "") == "pickup_case", "35.8 «Ящик»")
	var lights := pickup.find_children("*", "Light3D", true, false)
	check(not lights.is_empty() and lights.all(func(light: Node) -> bool: return (light as Light3D).light_color == FindLook.AMBER), "its lights amber (the author's file)")
	check(pickup.find_child("Core", true, false) == null, "control: no cassette's core")
	var holo := pickup.find_child("Holo", true, false) as FindHolo
	if holo == null:
		check(false, "its hologram")
		return true
	var shows: Array[String] = holo.shows
	var names: Array[String] = []
	for id in ModuleDb.trophies_of_tier(1):
		names.append(ModuleDb.get_def(id).title)
	check(not names.is_empty() and shows.size() == names.size(), "its cards its tier's trophies: %s" % [shows])
	var written: Dictionary = {}
	for i in 30:
		await seconds(0.25)
		var text: String = holo.shown_text()
		if text != "":
			written[text] = true
	check(written.size() >= 2 and written.keys().all(func(text: String) -> bool: return names.has(text)), "their names written on its card (they have no icon): %s" % [written.keys()])
	return true


## The finds' materials kept from the fighting room's warm-up, once a game; under
## the floor; a find built after it draws its hologram's kind kept.
func test_warmed_at_the_room_build() -> bool:
	FindLook.kept().clear()
	var holder := add_node(Node3D.new()) as Node3D
	FindLook.warm(holder, Vector3.ZERO)
	var kept := FindLook.kept().duplicate()
	check(kept.size() >= 2, "warmed: its materials kept: %d" % kept.size())
	var warm := holder.find_child("FindLookWarmup", true, false) as Node3D
	check(warm != null and warm.global_position.y < -2.0, "under the floor")
	var models := warm.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node.has_meta(&"find")) if warm != null else []
	check(models.size() == FindLook.MODELS.size(), "its models drawn there too: %d" % models.size())
	FindLook.warm(holder, Vector3.ZERO)
	check_eq(FindLook.kept().size(), kept.size(), "once a game")
	await seconds(0.4)
	check(holder.find_child("FindLookWarmup", true, false) == null, "gone after")
	check_eq(FindLook.kept().size(), kept.size(), "the kept outlive it")
	var pickup := UpgradePickup.new()
	pickup.poster_ids = Upgrades.candidates({})
	holder.add_child(pickup)
	await physics_frames(2)
	var ring := pickup.find_child("FloorRing", true, false) as MeshInstance3D
	var first := kept[0] as StandardMaterial3D
	var drawn := ring.material_override as StandardMaterial3D
	check(drawn.shading_mode == first.shading_mode and drawn.blend_mode == first.blend_mode and drawn.transparency == first.transparency and drawn.cull_mode == first.cull_mode and (drawn.albedo_texture != null) == (first.albedo_texture != null), "its ring a kind kept")
	return true


## Art bible §2 (the warm ochre is the three's alone): the cassette's window - its model's picture a sand gold - is
## closed by dark glass in the game, on the floor and alone (the storekeeper's shelf): a sleeve round the window the
## core's band rings and past the band's ends (the back slot is longer), under the band, over every point of the
## model's body along it (the window and its core never show), dark and no signal colour.
func test_the_cassettes_window_under_dark_glass() -> bool:
	var holder := add_node(Node3D.new()) as Node3D
	var pickup := AugmentPickup.new()
	holder.add_child(pickup)
	await physics_frames(2)
	var core := pickup.find_child("Core", true, false) as MeshInstance3D
	check(core != null, "control: the core's band on the floor")
	var alone := FindLook.model(FindLook.Kind.CASSETTE)
	check(alone != null, "control: the cassette alone")
	if alone == null or core == null:
		return true
	add_node(alone)
	var band := core.mesh as CylinderMesh
	var models: Dictionary[String, Node3D] = {"on the floor": pickup.find_child("Model", true, false) as Node3D, "alone": alone}
	for where: String in models:
		var model := models[where]
		var glass := model.get_node_or_null(NodePath(FindLook.GLASS_NAME)) as MeshInstance3D if model != null else null
		check(glass != null, "the window %s closed by its glass" % where)
		if glass == null:
			continue
		var sleeve := glass.mesh as CylinderMesh
		check(sleeve.top_radius < band.top_radius, "%s: under the core's band (%.3f < %.3f m)" % [where, sleeve.top_radius, band.top_radius])
		check(is_equal_approx(glass.position.x, core.position.x) and sleeve.height > band.height and sleeve.height <= band.height * 1.3, "%s: along the window the band rings and past its ends (%.3f m, the band %.3f m)" % [where, sleeve.height, band.height])
		check(is_equal_approx(glass.position.y, core.position.y) and is_equal_approx(glass.rotation.z, core.rotation.z), "%s: round the body's axis, as the band" % where)
		# Every point of the model along the glass (its ends' last centimetre aside - the frame's rings) under it.
		var axis := Vector2(glass.position.y, glass.position.z)
		var deepest := 0.0
		var points := 0
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mesh == glass or mesh.name == &"Core" or mesh.mesh == null:
				continue
			var to_model := model.global_transform.affine_inverse() * mesh.global_transform
			for surface in mesh.mesh.get_surface_count():
				for vertex: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var at := to_model * vertex
					if absf(at.x - glass.position.x) < sleeve.height * 0.5 - 0.01:
						deepest = maxf(deepest, Vector2(at.y, at.z).distance_to(axis))
						points += 1
		check(points > 0, "control: %s - the model's points along the glass" % where)
		check(deepest < sleeve.top_radius, "%s: the body along it under the glass: %.3f < %.3f m" % [where, deepest, sleeve.top_radius])
		var paint := (sleeve.material as StandardMaterial3D).albedo_color
		check(paint.v < 0.2 and paint.s < 0.35, "%s: dark glass, no signal colour: %s" % [where, paint])
	return true


## For the stalls: each model alone, its longest side SIZES.
func test_each_model_alone() -> bool:
	for kind: FindLook.Kind in FindLook.MODELS:
		var model := FindLook.model(kind)
		check(model != null, "the model of %s" % FindLook.MODELS[kind])
		if model == null:
			continue
		add_node(model)
		var box := AABB()
		var first := true
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var each := mesh.global_transform * mesh.get_aabb()
			box = each if first else box.merge(each)
			first = false
		check_near(maxf(box.size.x, box.size.z), FindLook.SIZES[kind], "%s %.2f m long" % [FindLook.MODELS[kind], FindLook.SIZES[kind]], 0.03)
		check(absf(box.position.y) < 0.02, "standing on the floor: %.3f" % box.position.y)
	return true
