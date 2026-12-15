## Rules §8яв.4-6 (task 24, the author's references assets/props/tier2/_rooms):
## tier 2's rooms. Slice A - «Цех» the lathe-assembly hall and the foundry; the
## foundry's furnace pit is the shaft for everyone (a wall for the hero, the one
## knocked into it falls and dies) in its own look (a muted yellow-black edge,
## the molten amber, no red); the workshops' look - cold white lamps, the muted
## yellow walkways, the walls in two tones, the trusses and the crane over the
## far wall (the vents' ducts kept light); the belt's rails yellow and black; the
## Brigade's arena in the lathe hall's look, its middle open.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _fell: Array[int] = []


func pinned() -> Dictionary:
	return OLD_PRESETS


func _kinds(layout: RoomLayout, kit: String) -> int:
	var count := 0
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)) == Assemblies.PREFIX + kit:
			count += 1
	return count


func _decor(layout: RoomLayout, kind: String, kit: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == kind and (kit == "" or String(item.get("kit", "")) == kit):
			out.append(item)
	return out


func test_the_workshop_s_path_is_the_lathe_halls_and_the_foundries() -> bool:
	var cech: Array = RoomTemplates.TIER2_POOL[RoomTemplates.PATH_STAIRS]
	check(cech.has(&"t2_lathe_hall") and cech.has(&"t2_foundry"), "§8яв.4 «Цех»: the lathe-assembly hall and the foundry: %s" % [cech])
	check(not cech.has(&"t2_pillar_hall_v2") and not cech.has(&"t2_kitchen_v2"), "the stand-ins of task 21 gone from it")
	for mirrored: bool in [false, true]:
		var hall := RoomTemplates.make(&"t2_lathe_hall", mirrored)
		check_eq(_kinds(hall, "assembly_line"), 2, "§8яв.4 the lathe hall: its line down the middle, in two")
		check_eq(_kinds(hall, "cnc_lathe"), 6, "the CNC lathes along both side walls")
		check(not _decor(hall, "kit", "loudspeaker").is_empty(), "the loudspeaker")
		var foundry := RoomTemplates.make(&"t2_foundry", mirrored)
		check_eq(foundry.pit_look, RoomLayout.PIT_FURNACE, "§8яв.5 the foundry's shaft is its furnace pit")
		check(foundry.shaft.get_center().distance_to(Vector2(0.0, -1.5)) < 0.01, "in its middle: %s" % foundry.shaft)
		check(foundry.shaft.size.x >= 3.0 and foundry.shaft.size.x <= 4.0, "3-4 m: %s" % foundry.shaft.size)
		check_eq(_kinds(foundry, "cupola"), 1, "the cupola")
		check(not _decor(foundry, "kit", "ladle_hoist").is_empty(), "the ladle on its hoist over the pit")
		check(not foundry.is_free(foundry.shaft.get_center(), 0.3), "nobody walks into the pit (routes, spawns)")
	return true


func test_the_new_forms_keep_their_ways() -> bool:
	for id: StringName in [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room", &"t2_sewing_hall", &"t2_dormitory"]:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var solids := Assemblies.solids_of(layout)
			for index in solids.size():
				var others := solids.duplicate()
				others.remove_at(index)
				check(Assemblies.keeps_the_ways(solids[index], layout, others), "%s%s: R-55 %s flush or a way off the rest" % [id, " mirrored" if mirrored else "", solids[index]])
	return true


func test_the_workshops_look() -> bool:
	for id: StringName in [&"t2_lathe_hall", &"t2_foundry", &"t2_corridor_t", &"t2_cable_tunnel"]:
		var layout := RoomTemplates.make(id)
		for lamp in _decor(layout, "lamp"):
			check_eq(String(lamp.get("color", "")), "cold", "§8яв.6 %s: the lamps cold white" % id)
		var lines := _decor(layout, "aisle_line")
		check(not lines.is_empty(), "%s: its walkways" % id)
		for line in lines:
			check(bool(line.get("yellow", false)), "§8яв.6 %s: the walkways yellow" % id)
		check_eq(_decor(layout, "wainscot").size(), 1, "§8яв.6 %s: the walls in two tones" % id)
	for id: StringName in [&"t2_lathe_hall", &"t2_foundry"]:
		var layout := RoomTemplates.make(id)
		check(_decor(layout, "kit", "truss_run").size() >= 2, "§8яв.6 %s: the trusses" % id)
		var crane := _decor(layout, "kit", "crane_bridge")
		check_eq(crane.size(), 1, "the crane's bridge")
		if not crane.is_empty():
			check((crane[0]["at"] as Vector2).y < -layout.size.y * 0.5 + 1.5, "over the far wall, not across the fight: %s" % crane[0]["at"])
	# §8яв.2г (13d95b1): the vents' ducts keep the vents' look - the dressing light.
	for id: StringName in [&"t2_vent_box", &"t2_tech_floor"]:
		var duct := RoomTemplates.make(id)
		check(_decor(duct, "wainscot").is_empty(), "%s: no two-tone walls" % id)
		check(_decor(duct, "kit", "truss_run").is_empty(), "%s: no trusses" % id)
	check(PlaceLook.AISLE_YELLOW.v < 0.6, "§8яв.6 the yellow muted: value %.2f" % PlaceLook.AISLE_YELLOW.v)
	check(ShaftLook.MARK_YELLOW.v < 0.6, "the edges' yellow muted: value %.2f" % ShaftLook.MARK_YELLOW.v)
	return true


func test_the_furnace_pit_is_the_shaft_in_its_own_look() -> bool:
	Events.enemy_fell.connect(_on_fell)
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"t2_foundry")
	add_node(arena)
	await physics_frames(3)
	var pit := arena.layout.shaft
	var middle := Vector3(pit.get_center().x, 0.0, pit.get_center().y)
	check(arena.shaft_at(middle), "control: the room knows its pit")
	# The look: the yellow-black edge in the markings' group, the molten amber.
	var edge := arena.find_child(ShaftLook.FURNACE_NAME, true, false)
	if RoomLook.available():
		check(edge != null, "§8яв.5 the furnace's edge drawn")
	if edge != null:
		var marks := edge.find_children("Mark", "MeshInstance3D", true, false)
		check(not marks.is_empty() and marks.all(func(mark: Node) -> bool: return mark.is_in_group(ShaftLook.MARKINGS_GROUP)), "its stripes the workshops' markings")
		var glow := edge.find_child("Glow", true, false) as OmniLight3D
		check(glow != null and glow.light_color.h <= 0.09, "its glow amber, not red: %s" % (glow.light_color if glow != null else Color()))
	# The hero walks into it: the edge holds him (as the shaft, §8яв.6а).
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(middle.x, 0.0, pit.end.y + 3.0)
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	await physics_frames(3)
	Input.action_press(&"move_up")
	await seconds(1.0)
	Input.action_release(&"move_up")
	check(not arena.shaft_at(player.global_position), "§8яв.5 a wall for the hero, at z = %.2f" % player.global_position.z)
	check(player.global_position.z < pit.end.y + 1.0, "control: he walked up to its edge, z = %.2f" % player.global_position.z)
	player.queue_free()
	# A creep knocked into it falls and dies.
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(middle.x, 0.0, pit.end.y + 1.6)
	add_node(creep)
	await physics_frames(3)
	var id := creep.get_instance_id()
	creep.apply_knockback(Vector3(0.0, 0.0, -1.0) * 14.0)
	await seconds(1.0)
	check(_fell.has(id), "§8яв.5 the one knocked into it falls")
	check(not is_instance_valid(creep) or creep.health.is_dead(), "and dies")
	Events.enemy_fell.disconnect(_on_fell)
	return true


func _on_fell(enemy: Node3D, _at: Vector3) -> void:
	_fell.append(enemy.get_instance_id())


func test_the_belt_s_rails_are_yellow_and_black() -> bool:
	var belt := Conveyor.new()
	belt.rect = Rect2(-3.0, -0.875, 6.0, 1.75)
	belt.along = Vector2(1.0, 0.0)
	add_node(belt)
	await physics_frames(1)
	# Task 28: on its sections' models (fb2becc) their frames' rails yellow and
	# black in their picture, the frames the workshops' markings.
	var look := belt.get_node_or_null(^"Look")
	if look != null:
		var frames := look.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.is_in_group(ShaftLook.MARKINGS_GROUP))
		check(not frames.is_empty(), "§8яв.6а its sections' frames the workshops' markings")
		if frames.is_empty():
			return true
		var paint := (frames[0] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		var picture := paint.albedo_texture.get_image().duplicate() as Image if paint != null and paint.albedo_texture != null else null
		check(picture != null, "control: its frame's picture")
		if picture == null:
			return true
		if picture.is_compressed():
			picture.decompress()
		var yellow := 0
		var black := 0
		for y in range(0, picture.get_height(), 8):
			for x in range(0, picture.get_width(), 8):
				var c := picture.get_pixel(x, y)
				if c.h > 0.14 and c.h < 0.19 and c.s > 0.6 and c.v > 0.6:
					yellow += 1
				elif c.v < 0.12:
					black += 1
		check(yellow > 20 and black > 20, "§8яв.6а its rails yellow and black in its picture: %d, %d" % [yellow, black])
		return true
	# (By their group: a child's name repeated is not kept.)
	var rails := belt.get_children().filter(func(node: Node) -> bool: return node.is_in_group(ShaftLook.MARKINGS_GROUP))
	check(rails.size() >= 4, "§8яв.6а its rails in stripes: %d" % rails.size())
	var colours := {}
	for rail: Node in rails:
		check(rail.is_in_group(ShaftLook.MARKINGS_GROUP), "the workshops' markings")
		var material := ((rail as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
		colours[material.albedo_color] = true
	check(colours.has(ShaftLook.MARK_YELLOW) and colours.has(ShaftLook.MARK_BLACK), "yellow and black: %s" % [colours.keys()])
	return true


func test_the_brigade_s_arena_wears_the_lathe_hall() -> bool:
	var layout := AssemblyHall.make()
	check_eq(_kinds(layout, "cnc_lathe"), 4, "§8яв.6а the CNC lathes for its machine rows")
	check_eq(_kinds(layout, "shop_machine_row"), 0, "the old rows gone")
	check_eq(_kinds(layout, "assembly_line"), 0, "its middle open: no line (the chain)")
	check(not _decor(layout, "kit", "crane_bridge").is_empty() and not _decor(layout, "kit", "loudspeaker").is_empty(), "the crane, the loudspeaker")
	for lamp in _decor(layout, "lamp"):
		check_eq(String(lamp.get("color", "")), "cold", "its lamps cold white")
	return true


# --- slice B --------------------------------------------------------------------------

func test_the_paths_of_tier_two() -> bool:
	check_eq(RoomTemplates.TIER2_POOL[RoomTemplates.PATH_STAIRS], [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room"], "§8яв.4 (13d95b1) «Цех»")
	check_eq(RoomTemplates.TIER2_POOL[RoomTemplates.PATH_VENT], [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"], "§8яв.2г «Вентиляция»")
	var store: Array = RoomTemplates.TIER2_POOL[RoomTemplates.PATH_FLATS]
	check(store.has(&"t2_dormitory") and store.has(&"t2_sewing_hall"), "«Склад»: the dormitory, the sewing hall: %s" % [store])
	return true


func test_the_sewing_hall_and_the_shaft_room_once_a_tier() -> bool:
	var rng := RandomNumberGenerator.new()
	for once: StringName in RoomTemplates.ONCE_A_TIER:
		var path := RoomTemplates.PATH_STAIRS if RoomTemplates.TIER2_POOL[RoomTemplates.PATH_STAIRS].has(once) else RoomTemplates.PATH_FLATS
		for mirrored: bool in [false, true]:
			var used := {TierPlan.room_key(once, mirrored): true}
			for i in 40:
				rng.seed = i
				var picked := TierPlan.pick_room(path, used, rng, 2)
				if picked["template"] == once:
					failures.append("§8яв.4 %s came again after its %s version" % [once, "mirrored" if mirrored else "plain"])
					break
	check(true, "control: picked 160 times")
	return true


func test_the_shaft_room_and_the_dormitory() -> bool:
	var shaft := RoomTemplates.make(&"t2_shaft_room")
	check(shaft.shaft.get_center().length() < 2.0, "§8яв.4 the shaft room's shaft in its middle: %s" % shaft.shaft)
	check_eq(shaft.pit_look, RoomLayout.PIT_LIFT, "its edge the lift shaft's")
	check_eq(_kinds(shaft, "winch"), 2, "its winches")
	check(not _decor(shaft, "kit", "lift_cage").is_empty(), "the cage in it")
	var dorm := RoomTemplates.make(&"t2_dormitory")
	# Tier-2 props, batch A (cf5daa9): the workers' bunk beds in tier 1's beds' blocks.
	check_eq(_kinds(dorm, "bunk_bed"), 6, "§8яв.4 the dormitory: its six beds, the workers' bunk beds")
	for kit in ["lockers", "helmet_shelf", "battery_rack", "overall_rack"]:
		check(_kinds(dorm, kit) >= 1, "its %s" % kit)
	return true


func test_the_sewing_hall_s_lanes() -> bool:
	for mirrored: bool in [false, true]:
		var hall := RoomTemplates.make(&"t2_sewing_hall", mirrored)
		# Tier-2 props, batch B (No. 29): two of the rows with a machine tipped over.
		check_eq(_kinds(hall, "sewing_row") + _kinds(hall, "sewing_row_fallen"), 9, "§8яв.4 its rows of sewing machines")
		var rows: Array[Rect2] = []
		for index in hall.obstacles.size():
			if [Assemblies.PREFIX + "sewing_row", Assemblies.PREFIX + "sewing_row_fallen"].has(String(hall.obstacle_kind(index))):
				rows.append(hall.obstacles[index])
		# The critic (98c19c0): lanes 2.5 m or more, the ways across 2.2 m or more.
		for a in rows:
			for b in rows:
				if a == b:
					continue
				var dx := maxf(b.position.x - a.end.x, a.position.x - b.end.x)
				var dz := maxf(b.position.y - a.end.y, a.position.y - b.end.y)
				if dx < 0.0 and dz > 0.0 and dz < 2.5:
					failures.append("a lane %.2f m narrow between %s and %s" % [dz, a, b])
				if dz < 0.0 and dx > 0.0 and dx < 2.2:
					failures.append("a way across %.2f m narrow between %s and %s" % [dx, a, b])
		var widest := 0.0
		for a in rows:
			widest = maxf(widest, a.size.x)
		check(widest <= 5.0, "§8яв.6 a way across every 4-5 m: tables %.1f m" % widest)
		var noise := {"belt": false}
		noise = Workshops.lay(hall, 1, 7)
		check(not bool(noise["belt"]) and not bool(noise["press"]), "no machines of the hazards")
	return true


# --- slice C ----------------------------------------------------------------------------

func test_the_way_in_is_the_checkpoint() -> bool:
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	check_eq(_kinds(layout, "turnstiles"), 3, "§8яв.4 the checkpoint's turnstiles")
	for kit in ["locker_row", "soda_machine"]:
		check_eq(_kinds(layout, kit), 1, "its %s" % kit)
	# (Task 27, §4, the critic: lockers along its walls - more than one row.)
	check(_kinds(layout, "lockers") >= 1, "its lockers")
	check(not _decor(layout, "kit", "honor_empty").is_empty(), "the honour board with empty frames")
	# The critic (98c19c0): an open passage of 2.2 m or more in the row, on the way to E.
	check(Stairway.GATE.size.x >= 2.2, "the cargo gate %.1f m" % Stairway.GATE.size.x)
	for index in layout.obstacles.size():
		check(not layout.obstacles[index].intersects(Stairway.GATE.grow(-0.05)), "the gate open: %s" % layout.obstacles[index])
	var nav := RoomNav.new(layout)
	var route := nav.find_path(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y), Vector3(Stairway.DOOR.x, 0.0, Stairway.DOOR.y + 1.0))
	check(not route.is_empty(), "the hero walks to the way up")
	check_eq(layout.enemy_spawns.size(), 0, "no fight")
	var solids := Assemblies.solids_of(layout)
	for index in solids.size():
		var others := solids.duplicate()
		others.remove_at(index)
		check(Assemblies.keeps_the_ways(solids[index], layout, others), "R-55 %s flush or a way off the rest" % solids[index])
	return true


func test_the_rests_in_the_middle_are_the_locker_room() -> bool:
	var rest_id := StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST))
	var seen := {}
	for seed in 8:
		var layout := RoomTemplates.make(rest_id, seed % 2 == 1, AssemblyPicks.new(), seed)
		check_eq(layout.themes[0], Assemblies.LOCKERS, "§8яв.6а the locker room's theme first")
		for row: Dictionary in layout.assemblies:
			seen[String(row["name"])] = true
		check_eq(_kinds(layout, "turnstiles"), 0, "no turnstiles in it")
	check(seen.has("locker_row"), "its lockers and benches: %s" % [seen.keys()])
	return true


# --- §8с.13 (the lead after f3c37c7): the machines in every odd room --------------------

func test_no_room_without_machines_on_an_odd_place() -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		var picked := TierPlan.pick_room(RoomTemplates.PATH_FLATS, {}, rng, 2, true)
		if RoomTemplates.NO_MACHINES.has(picked["template"]):
			failures.append("§8с.13 %s picked for a machines' place (seed %d)" % [picked["template"], i])
			break
	var even := 0
	for i in 200:
		rng.seed = i
		if RoomTemplates.NO_MACHINES.has(TierPlan.pick_room(RoomTemplates.PATH_FLATS, {}, rng, 2, false)["template"]):
			even += 1
	check(even > 0, "control: the sewing hall still comes on an even place (%d of 200)" % even)
	return true


## §8с.13: room 1's belt in every fighting form of tier 2, plain and mirrored, on many seeds.
func test_room_one_s_belt_fits_every_form() -> bool:
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if RoomTemplates.NO_MACHINES.has(id):
				continue
			for mirrored: bool in [false, true]:
				var misses := 0
				for seed in 12:
					var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), seed)
					var laid := Workshops.lay(layout, 1, hash([seed, id]))
					if not bool(laid["belt"]):
						misses += 1
				check_eq(misses, 0, "§8с.13 %s%s: room 1's belt fits (misses of 12)" % [id, " mirrored" if mirrored else ""])
	return true
