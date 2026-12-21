## Task 105.2: tier 4's art in the game - by docs/levels/tier4.md (§1.0 «Цвет и свет»,
## «Люди и голограммы», §3 «Пропы») and the task.
## - Every prop of assets/props/tier4 has its game copy (art/props/palace_<name>) and a
##   kit of it (rooms/kits/palace_<name>.tscn) with its category (PropScale.KITS).
## - The copies wear no signal as the game draws them (a prop's colours x PropLight.LIFT):
##   no red (the enemies' and danger's - the burgundy and the dark wood out of its band),
##   no teal, no violet, no gold of the three; the gilt muted (saturation up to 0.53).
## - The hydroponic column has its glass (a clear cylinder: the model has none).
## - Tier 4's six enemies' looks load their models lined red, with their clips (a run, an
##   idle, an attack with its blow inside it, a hurt, thrown, held, a death); the corps
##   dancer's number on his back, the violinist's violin and bow-blade with its red string,
##   the pianist in his piano whose legs step as he goes, the singer's bell over her legs.
## - The holograms of people: a cold neutral white (saturation up to 0.05, blue over green
##   up to 0.03), half clear; the hall's three people seated in rows with holes, all
##   clapping at once and still again; the toastmaster on his clips with a goblet; the ads'
##   presenters three (Exo Red and the two hosts).
extends TestCase

const QA := preload("res://tests/qa/test_qa_colors.gd")
const SPECKS := 0.0005
## The muted gilt's saturation (tier4.md: up to 0.53) - a JPEG's wobble over it is specks.
const GILT_S := 0.53
## Of the points light enough to read as gilt (a near-black's saturation is noise).
const GILT_SEEN := 0.15
const BODY := "res://enemies/courier.tscn"
const LOOKS: Dictionary[StringName, Array] = {
	# model: [look, height]
	&"corps_ballet": ["res://art/corps_ballet_look.gd", 1.85],
	&"ballerina": ["res://art/ballerina_look.gd", 1.8],
	&"violinist": ["res://art/violinist_look.gd", 1.9],
	&"trumpeter": ["res://art/trumpeter_look.gd", 2.0],
	&"pianist": ["res://art/pianist_look.gd", 1.8],
	&"bell_singer": ["res://art/bell_singer_look.gd", 1.9],
}
const PARTS: Array[String] = [Tier3Look.RUN, Tier3Look.IDLE, Tier3Look.ATTACK, Tier3Look.HURT, Tier3Look.THROWN, Tier3Look.HELD, Tier3Look.DEATH]
## The props of tier4.md §3 and wave 2 (assets/props/tier4/<No>_<name>): 45 models.
const PROPS: Array[String] = [
	"chandelier", "panel_switch", "cooling_grille", "fireworks_crate", "portrait_screen",
	"bust_pedestal", "banquette", "waiter_drone", "palm_tub", "door", "footlights",
	"box_parapet", "fly_batten", "scenery_flat", "costume_rail", "makeup_station",
	"rigging_winch", "ballet_barre", "prompter_box", "flight_case", "presidium_table",
	"seat_row", "balustrade", "banquet_table", "banquet_chair", "cloches", "buffet_automat",
	"dumbwaiter_hatch", "display_case", "hydro_column", "holo_fireplace", "stage_lift",
	"switch_cabinets", "holo_projector", "counterweights", "projection_console", "sofa",
	"sm_console", "music_stands", "console_table", "armchair", "floor_urn", "service_door",
	"sconce", "centerpiece",
]


static func _game(name: String) -> String:
	return "palace_" + name


func test_every_prop_has_its_copy_and_its_kit() -> bool:
	check_eq(PROPS.size(), 45, "control: tier 4's 45 models")
	for name in PROPS:
		var prop := _game(name)
		check(ResourceLoader.exists(ObstacleLook.model_path(prop)), "%s: its game copy" % prop)
		var kit_path := Kit.DIR.path_join(prop + ".tscn")
		check(ResourceLoader.exists(kit_path), "%s: its kit" % prop)
		check(PropScale.KITS.has(prop), "%s: its category" % prop)
		if not ResourceLoader.exists(kit_path):
			continue
		var kit := (load(kit_path) as PackedScene).instantiate()
		var items := kit.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is KitItem)
		check(items.size() == 1 and String((items[0] as KitItem).prop) == prop, "%s: its kit holds it" % prop)
		kit.free()
	return true


## The shares of a picture's points (a 128 x 128 grid) as the game draws them (x its
## albedo colour, x PropLight.LIFT) that read as each signal, and as a gilt too bright.
func _reads(texture: Texture2D, tint: Color) -> Dictionary:
	var out := {"total": 0, "gilt": 0}
	var image := texture.get_image()
	if image == null or image.is_empty():
		return out
	if image.is_compressed():
		image.decompress()
	var lift := tint * PropLight.LIFT
	var step_x := maxi(image.get_width() / 128, 1)
	var step_y := maxi(image.get_height() / 128, 1)
	for y in range(0, image.get_height(), step_y):
		for x in range(0, image.get_width(), step_x):
			out["total"] += 1
			var pixel := image.get_pixel(x, y)
			var drawn := Color(pixel.r * lift.r, pixel.g * lift.g, pixel.b * lift.b, pixel.a)
			var signal_name := QA.signal_of(drawn)
			if signal_name != &"":
				out[signal_name] = int(out.get(signal_name, 0)) + 1
			if pixel.h >= 0.1 and pixel.h <= 0.145 and pixel.s > GILT_S and pixel.v >= GILT_SEEN:
				out["gilt"] += 1
	return out


func test_the_props_wear_no_signal_and_a_muted_gilt() -> bool:
	for name in PROPS:
		var prop := _game(name)
		var scene := ObstacleLook.scene_of(prop)
		if scene == null:
			check(false, "%s loads" % prop)
			continue
		var model := scene.instantiate()
		var pictures := 0
		for found in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := found as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				pictures += 1
				var read := _reads(material.albedo_texture, material.albedo_color)
				var total := float(maxi(int(read["total"]), 1))
				for signal_name: StringName in [QA.RED, QA.TEAL, QA.VIOLET, QA.GOLD]:
					var share := float(read.get(signal_name, 0)) / total
					check(share <= SPECKS, "%s wears no %s: %.3f %%" % [prop, signal_name, share * 100.0])
				var gilt := float(read["gilt"]) / total
				check(gilt <= SPECKS * 4.0, "%s: its gilt muted (saturation up to %.2f): %.3f %% over" % [prop, GILT_S, gilt * 100.0])
		model.free()
		check(pictures > 0, "control: %s's pictures read" % prop)
	return true


func test_the_hydroponic_column_has_its_glass() -> bool:
	var kit := (load(Kit.DIR.path_join("palace_hydro_column.tscn")) as PackedScene).instantiate()
	var glass := kit.get_node_or_null(^"Glass") as MeshInstance3D
	check(glass != null and glass.mesh is CylinderMesh, "a cylinder of glass")
	if glass != null:
		var material := (glass.mesh as CylinderMesh).material as StandardMaterial3D
		check(material != null and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_color.a < 0.5, "clear")
		check(material != null and QA.signal_of(material.albedo_color) == &"", "no signal")
	kit.free()
	return true


func _enemy(model_name: StringName) -> Enemy:
	var enemy := (load(BODY) as PackedScene).instantiate() as Enemy
	var look := enemy.get_node(^"Visual/Look")
	look.set_script(load(String(LOOKS[model_name][0])))
	look.set(&"model_name", model_name)
	look.set(&"height", float(LOOKS[model_name][1]))
	add_node(enemy)
	return enemy


func test_each_enemy_on_its_model_lined_red_with_its_clips() -> bool:
	for model_name: StringName in LOOKS:
		check(ResourceLoader.exists(ArtModel.character_path(model_name)), "%s: its model's file" % model_name)
		var enemy := _enemy(model_name)
		await frames(2)
		var look := enemy.get_node(^"Visual/Look") as Tier4Look
		check(look != null and look.has_model(), "%s: on its model" % model_name)
		if look == null or not look.has_model():
			enemy.queue_free()
			continue
		check(EnemyLine.is_lined(look.model), "%s: lined red" % model_name)
		for part in PARTS:
			check(look.animation_player.has_animation("%s/%s" % [Tier3Look.LIBRARY, part]), "%s: its clip %s" % [model_name, part])
		check(look.hit_second > 0.0 and look.hit_second < look.attack_length(), "%s: the blow inside its attack: %.2f of %.2f" % [model_name, look.hit_second, look.attack_length()])
		enemy.queue_free()
		await frames(1)
	return true


func test_their_things() -> bool:
	var corps := _enemy(&"corps_ballet")
	var violinist := _enemy(&"violinist")
	var pianist := _enemy(&"pianist")
	var singer := _enemy(&"bell_singer")
	await frames(2)
	var plate: Node3D = corps.get_node(^"Visual/Look").get(&"plate")
	check(plate != null, "the corps dancer's number")
	if plate != null:
		var digits := plate.get_node_or_null(^"Digits") as Label3D
		check(digits != null and digits.text.is_valid_int(), "a number on it")
		check(digits != null and QA.signal_of(digits.modulate) == &"" and digits.modulate.s <= 0.05, "cold white: %s" % [digits.modulate if digits else null])
		var look := corps.get_node(^"Visual/Look") as Tier4Look
		var back := (look.model.global_basis * Vector3.BACK).normalized()
		var off := plate.global_position - look.skeleton.global_position
		check(off.dot(back) < 0.0, "on his back (behind his front)")
	var violin: Node3D = violinist.get_node(^"Visual/Look").get(&"violin")
	var bow: Node3D = violinist.get_node(^"Visual/Look").get(&"bow")
	check(violin != null and bow != null, "the violinist's violin and bow")
	if bow != null:
		var string := bow.get_node_or_null(^"String") as MeshInstance3D
		var red := (string.material_override as StandardMaterial3D).albedo_color if string != null else Color.BLACK
		check(QA.signal_of(red) == QA.RED, "the bow's string red: %s" % red)
	var piano: Node3D = pianist.get_node(^"Visual/Look").get(&"piano")
	check(piano != null, "the pianist's piano")
	if piano != null:
		var legs: Array = ["LegFL", "LegFR", "LegBL", "LegBR"].map(func(n: String) -> Node: return piano.find_child(n, true, false))
		check(not legs.has(null), "its four legs")
		var before := (legs[0] as Node3D).rotation if legs[0] != null else Vector3.ZERO
		pianist.velocity = Vector3(1.5, 0.0, 0.0)
		var look := pianist.get_node(^"Visual/Look") as Tier4Look
		look.call(&"_drive", 0.2)
		look.call(&"_drive", 0.2)
		check(legs[0] != null and ((legs[0] as Node3D).rotation - before).length() > 0.02, "its legs step as it goes")
	var bell: MeshInstance3D = singer.get_node(^"Visual/Look").get(&"bell")
	check(bell != null and bell.mesh is CylinderMesh, "the singer's bell")
	if bell != null:
		check((bell.mesh as CylinderMesh).bottom_radius > (bell.mesh as CylinderMesh).top_radius, "wider at its foot")
		check(bell.global_position.y - (bell.mesh as CylinderMesh).height * 0.5 < 0.05, "down to the floor")
	return true


func test_the_holograms_cold_white_no_blue() -> bool:
	var tint := HoloPeople.TINT
	check(tint.s <= 0.05, "a neutral white: saturation %.3f" % tint.s)
	check(tint.b - tint.g <= 0.03, "no blue: %.3f over green" % (tint.b - tint.g))
	check(QA.signal_of(tint) == &"", "no signal")
	check(HoloPeople.ALPHA < 0.5, "half clear, dim")
	check_eq(HoloPeople.material().get_shader_parameter(&"tint"), tint, "its material's")
	return true


func test_the_hall_claps_all_at_once() -> bool:
	var hall := HoloAudience.new()
	hall.rows = 3
	hall.seats = 10
	hall.seed = 5
	add_node(hall)
	await frames(1)
	check_eq(hall.halls.size(), HoloAudience.PEOPLE.size(), "the three people")
	check(hall.taken > 15 and hall.taken < 30, "rows with holes: %d of 30" % hall.taken)
	for each in hall.halls:
		check(each.material_override == HoloPeople.material(), "%s: the holograms' white" % each.name)
		check(each.multimesh.instance_count > 0, "%s: seated" % each.name)
	var still: Array[Mesh] = []
	for each in hall.halls:
		still.append(each.multimesh.mesh)
	HoloAudience.clap_all(tree)
	check(hall.is_clapping() and hall.pose() == HoloAudience.APART, "they clap")
	await seconds(0.15)
	for index in hall.halls.size():
		check(hall.halls[index].multimesh.mesh != still[index], "%s: its hands moved" % hall.halls[index].name)
	await seconds(HoloAudience.CLAP_SEC + 0.2)
	check(not hall.is_clapping() and hall.pose() == HoloAudience.STILL, "and still again")
	for index in hall.halls.size():
		check(hall.halls[index].multimesh.mesh == still[index], "%s: seated still" % hall.halls[index].name)
	return true


func test_the_toastmaster() -> bool:
	var toast := (load("res://art/holo_toastmaster.gd") as GDScript).new() as Node3D
	add_node(toast)
	await frames(2)
	var model: Node3D = toast.get(&"model")
	check(model != null, "his model")
	if model == null:
		return true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		check(mesh.material_override == HoloPeople.material(), "%s: the holograms' white" % mesh.name)
	var player: AnimationPlayer = toast.get(&"player")
	check(player != null and player.is_playing() and player.current_animation.ends_with("toast_happy_idle"), "his idle")
	check(toast.get(&"goblet") != null, "his goblet")
	check_near(ArtModel.bounds(model).size.y * model.scale.y, 1.8, "his height", 0.05)
	return true


func test_the_ads_have_three_presenters() -> bool:
	var seen := {}
	for seed in 60:
		seen[HoloAds.figure_of(seed)] = true
	for path in HoloAds.FIGURES:
		check(ResourceLoader.exists(path), "%s there" % path)
		check(seen.has(path), "%s presents" % path.get_file())
	return true
