## Task 35.7 (tasks/35-neighbours.md, the author's picks; slice 1): each resident of
## an event room on his own model (ResidentEvents.MODELS - the neighbours'
## art/characters/<name>), standing on his clip of our Mixamo library, in his own
## picture lifted lighter than the enemies and warm - the toon keeping its hues
## as the trio's (the lead: «не враг» by the tone; the concepts' warm colours); the
## queue three - the woman and, silent, the man and the old man in line by her on
## free floor off the doorways, facing their goods.
extends TestCase

const SOURCE := &"test_neighbours35"
const MAIN_SCENE := preload("res://main.tscn")
const NEIGHBOUR_LOOK := "res://art/neighbour_look.gd"
## Each event's neighbour (the author's picks; the fixer off shift his enemy's model: slice 4).
const OWN: Dictionary[StringName, String] = {
	&"moonshine": "moonshiner", &"queue": "queue_woman", &"snitch": "snitch", &"radio": "radio_ham",
	&"granny": "granny", &"foreman": "foreman", &"storekeeper": "storekeeper", &"red_corner": "lecturer",
	&"off_shift": "fixer",
}

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on `tier` in its event room with `event`: its resident.
func _in_the_event(event: StringName, tier: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 35 + tier)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in _director.run.tier.size():
		if _director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.call(&"_start_tier_room")
	await physics_frames(6)
	return _director.resident()


func test_each_resident_his_own_model_standing_lifted() -> bool:
	for event: StringName in OWN:
		var tier := 1 if ResidentEvents.TIERS[event] == 1 else 2
		var who := await _in_the_event(event, tier)
		check(who != null, "control: %s's resident" % event)
		if who == null:
			_close()
			continue
		check_eq(who.model, OWN[event], "35.7 %s: his own model" % event)
		var look := who.get_node_or_null(^"Look") as CharacterVisual
		check(look != null and look.has_model(), "35.7 %s: his model drawn" % event)
		if look != null and look.has_model():
			var script := look.get_script() as Script
			var is_neighbours := script != null and (script.resource_path == NEIGHBOUR_LOOK or (script.get_base_script() != null and script.get_base_script().resource_path == NEIGHBOUR_LOOK))
			check(is_neighbours, "35.7 %s: a neighbour's look" % event)
			check(look.current_animation().begins_with("neighbour/"), "35.7 %s: standing on his clip (%s)" % [event, look.current_animation()])
			var lifted := 0
			var drawn := 0
			for mesh in look.body_meshes():
				var toon := mesh.material_override as ShaderMaterial
				if toon == null:
					continue
				drawn += 1
				var colour: Color = toon.get_shader_parameter(&"albedo_color")
				var keeps: Variant = toon.get_shader_parameter(&"keep_hue")
				if bool(toon.get_shader_parameter(&"use_texture")) and colour.r > 1.2 and colour.r > colour.b and keeps is float and float(keeps) >= AllyLook.WARM_TOON[&"keep_hue"]:
					lifted += 1
			check(drawn > 0 and lifted == drawn, "35.7 %s: his own picture lifted, warm, its hues kept (%d of %d)" % [event, lifted, drawn])
		_close()
	return true


func test_the_queue_three_in_line_by_their_goods() -> bool:
	var who := await _in_the_event(&"queue", 1)
	check(who != null, "control: the queue's resident")
	if who == null:
		return true
	var with_her := who.find_children("With_*", "Node3D", false, false)
	check_eq(with_her.size(), 2, "35.7 the queue three: the woman and two silent")
	var names: Array[String] = []
	var spots: Array[Vector3] = [who.position]
	var doorways := PlaceLook.doorways(who.layout)
	for node in with_her:
		var figure := node as CharacterVisual
		names.append(String(figure.model_name))
		var at := who.position + figure.position
		check(who.layout.is_free(Vector2(at.x, at.z), Resident.BODY_RADIUS), "35.7 %s on free floor (%s)" % [figure.model_name, at])
		check(not doorways.any(func(way: AABB) -> bool: return way.has_point(Vector3(at.x, 0.5, at.z))), "35.7 %s off the doorways" % figure.model_name)
		for other in spots:
			check(Vector2(at.x - other.x, at.z - other.z).length() >= Resident.BODY_RADIUS * 1.5, "35.7 %s apart from the others" % figure.model_name)
		spots.append(at)
		check(figure.has_model() and figure.current_animation().begins_with("neighbour/"), "35.7 %s drawn, standing" % figure.model_name)
	names.sort()
	check_eq(names, ["queue_man", "queue_oldman"], "35.7 the man with his case and the old man with his can")
	return true


## Slice 2: what each holds (NeighbourLook.HOLDS: the jug, the string bag, the
## case, the can, the notebook and pencil, the set, the spanner, the ledger and
## keys, the pointer and charter, the cat) - by his hand's palm, his way; their
## paints no signal (no red, teal, violet, no ochre of ours).
func test_each_holds_his_things_by_his_hand() -> bool:
	var holds: Dictionary = (load(NEIGHBOUR_LOOK) as GDScript).get_script_constant_map().get("HOLDS", {})
	check(not holds.is_empty(), "35.7 the things they hold (HOLDS)")
	for event: StringName in OWN:
		var model := OWN[event]
		var tier := 1 if ResidentEvents.TIERS[event] == 1 else 2
		var who := await _in_the_event(event, tier)
		var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
		if look == null or not look.has_model():
			check(false, "control: %s drawn" % event)
			_close()
			continue
		await physics_frames(10)
		for pair: Array in holds.get(model, []):
			var thing := look.get_node_or_null(NodePath("Held_%s" % pair[0])) as Node3D
			check(thing != null, "35.7 %s holds his %s" % [model, pair[0]])
			if thing == null:
				continue
			var near := INF
			for side in ["Left", "Right"]:
				var bone := look.skeleton.find_bone("mixamorig_%sHand" % side)
				if bone >= 0:
					var hand := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(bone).origin
					near = minf(near, hand.distance_to(thing.global_position))
			check(near <= 0.45, "35.7 %s's %s by his hand (%.2f m)" % [model, pair[0], near])
			for node in thing.find_children("*", "MeshInstance3D", true, false):
				var toon := (node as MeshInstance3D).material_override as ShaderMaterial
				var colour: Color = toon.get_shader_parameter(&"albedo_color") if toon != null else Color.GRAY
				var signal_hue := (colour.h < 0.04 or colour.h > 0.96 or (colour.h >= 0.42 and colour.h <= 0.56) or (colour.h >= 0.68 and colour.h <= 0.9)) and colour.s >= 0.35
				var ochre := colour.h >= 0.1 and colour.h <= 0.145 and colour.s >= 0.6 and colour.v >= 0.6
				check(not signal_hue and not ochre, "35.7 %s's %s no signal colour: %s" % [model, pair[0], colour])
		_close()
	return true


## Slice 2: the granny's cat in her arms - its breath and its tail by code (its
## body's height and its tail bone turning from frame to frame).
func test_the_granny_s_cat_breathes_its_tail_swings() -> bool:
	var who := await _in_the_event(&"granny", 1)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	var cat := look.get_node_or_null(^"Held_cat") as Node3D if look != null else null
	check(cat != null, "35.7 the granny holds her cat")
	if cat == null:
		return true
	var body := cat.get_node(^"Body") as Node3D
	var skeleton := cat.get_node(^"Body/Skeleton") as Skeleton3D
	var heights: Array[float] = []
	var swings: Array[float] = []
	for k in 8:
		await physics_frames(20)
		heights.append(body.scale.y / body.scale.x)
		swings.append(skeleton.get_bone_pose_rotation(1).get_angle())
	heights.sort()
	swings.sort()
	check(heights[-1] - heights[0] > 0.02, "35.7 its breath: its body's height %.3f-%.3f" % [heights[0], heights[-1]])
	check(swings[-1] - swings[0] > 0.1, "35.7 its tail swings: %.2f-%.2f rad" % [swings[0], swings[-1]])
	# Her pose held still (her arms folded under it): her player paused there.
	check(not look.animation_player.is_playing() and look.animation_player.assigned_animation == look.idle_animation, "35.7 the granny's arms held still under it (%s)" % look.animation_player.assigned_animation)
	var mesh := skeleton.get_node(^"Mesh") as MeshInstance3D
	check(mesh.skin != null and mesh.get_node(mesh.skeleton) == skeleton, "35.7 its mesh skinned on its two bones")
	return true


## Slice 3: the things they stand by their own props (the author's picks) - the
## moonshine's still (his barrel beyond it), the radio ham's mast, the foreman's
## tribune, the red corner's stand - the epoch's overlays bolted on each.
const NEW_THINGS: Dictionary[StringName, String] = {
	&"moonshine": "moonshine_still", &"radio": "antenna_mast", &"foreman": "foreman_tribune", &"red_corner": "red_corner_stand",
}


func test_their_things_their_own_props_with_overlays() -> bool:
	for event: StringName in NEW_THINGS:
		var tier := 1 if ResidentEvents.TIERS[event] == 1 else 2
		var who := await _in_the_event(event, tier)
		var thing := who.thing_node() if who != null else null
		check(thing != null, "control: %s's thing" % event)
		if thing == null:
			_close()
			continue
		var paths: Array[String] = []
		for node in thing.find_children("*", "Node3D", true, false):
			if not node.scene_file_path.is_empty():
				paths.append(node.scene_file_path)
		var own := "res://art/props/%s/model.glb" % NEW_THINGS[event]
		check(paths.has(own), "35.7 %s's thing its own prop %s (%s)" % [event, NEW_THINGS[event], paths])
		var overlays := thing.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false)
		check(not overlays.is_empty(), "35.7 %s's %s: the epoch's overlays on it" % [event, NEW_THINGS[event]])
		if event == &"moonshine":
			var beside := who.get_parent().get_node_or_null(^"Beside")
			check(beside != null and beside.find_children("*", "Node3D", true, false).any(func(n: Node) -> bool: return n.scene_file_path == "res://art/props/barrel/model.glb"), "35.7 the moonshine's barrel by his still")
		_close()
	return true



## Slice 4: the fixer off shift - seated on a crate fitted under his hips, his pack
## cut off his back and stood on the floor beside him, his visor and lamp out (no
## emission), his picture off shift, his kefir by him. And the snitch standing
## (slice 1 had him on the doctor's seated look_side, his legs out in the air),
## his head turned aside over his stand (LookAside).
func test_the_fixer_off_shift_seated_his_pack_beside_him() -> bool:
	var who := await _in_the_event(&"off_shift", 2)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model(), "control: the fixer off shift drawn")
	if look == null or not look.has_model():
		return true
	check_eq(look.current_animation(), "neighbour/hands_thighs", "35.7 the fixer seated (the doctor's hands_thighs)")
	var hips := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone("mixamorig_Hips")).origin
	var seat := look.get_node_or_null(^"Seat") as Node3D
	check(seat != null, "35.7 his crate")
	if seat != null:
		var top := -INF
		for node in seat.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			top = maxf(top, (mesh.global_transform * mesh.get_aabb()).end.y)
		check(top > hips.y - 0.25 and top < hips.y, "35.7 his crate's top under his hips: %.2f m, hips %.2f m" % [top, hips.y])
		check(Vector2(seat.global_position.x - hips.x, seat.global_position.z - hips.z).length() < 0.2, "35.7 his crate under him")
	var pack := look.get_node_or_null(^"Pack") as MeshInstance3D
	check(pack != null and pack.mesh != null and pack.mesh.get_surface_count() > 0, "35.7 his pack off his back, a mesh of its own")
	if pack != null:
		var box := pack.global_transform * pack.get_aabb()
		check(absf(box.position.y) < 0.05, "35.7 his pack on the floor: its bottom at %.2f m" % box.position.y)
		check(Vector2(box.get_center().x - hips.x, box.get_center().z - hips.z).length() > 0.4, "35.7 his pack beside him, off his body")
		check(box.size.y > 0.5, "35.7 his pack whole (%.2f m high)" % box.size.y)
	var picture_off := 0
	var drawn := 0
	for mesh in look.body_meshes():
		var toon := mesh.material_override as ShaderMaterial
		if toon == null:
			continue
		drawn += 1
		# The toon's picture may be its mipmapped copy: its source the lifted paint's.
		var paint := mesh.get_meta(ArtToon.META_OVERRIDE) as BaseMaterial3D if mesh.has_meta(ArtToon.META_OVERRIDE) else null
		if not bool(toon.get_shader_parameter(&"use_emission_map")) and paint != null and not paint.emission_enabled and paint.albedo_texture != null and paint.albedo_texture.resource_path.ends_with("off_shift.jpg"):
			picture_off += 1
	check(drawn > 0 and picture_off == drawn, "35.7 his visor and lamp out, his picture off shift (%d of %d)" % [picture_off, drawn])
	check(look.get_node_or_null(^"Kefir") != null, "35.7 his kefir by him")
	return true


func test_the_snitch_stands_looking_aside() -> bool:
	var who := await _in_the_event(&"snitch", 1)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model(), "control: the snitch drawn")
	if look == null or not look.has_model():
		return true
	await physics_frames(10)
	var bone_at := func(bone_name: String) -> Vector3:
		return look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone(bone_name)).origin
	var hips: Vector3 = bone_at.call("mixamorig_Hips")
	var foot: Vector3 = bone_at.call("mixamorig_LeftFoot")
	check(hips.y > 0.75, "35.7 the snitch standing: his hips %.2f m up (not seated)" % hips.y)
	check(Vector2(foot.x - hips.x, foot.z - hips.z).length() < 0.35, "35.7 his feet under him, not out before him (%.2f m)" % Vector2(foot.x - hips.x, foot.z - hips.z).length())
	var aside := look.skeleton.get_node_or_null(^"LookAside")
	check(aside != null and absf(float(aside.get(&"angle"))) > 0.3, "35.7 his head turned aside (LookAside)")
	return true


## With dev1's finds (35.8, FindLook): the queue stands by stacks of rations (they
## queue for the upgrades), the storekeeper by rows of cassettes on a steel shelf -
## the finds' own models, no light, ring or hologram of theirs; their paints dimmed
## on the goods alone (the finds on the floor keep theirs).
func test_their_goods_the_finds_rations_and_cassettes() -> bool:
	for pair: Array in [[&"queue", 1, "pickup_ration", 3], [&"storekeeper", 2, "pickup_cassette", 12]]:
		var who := await _in_the_event(pair[0], pair[1])
		var thing := who.thing_node() if who != null else null
		check(thing != null, "control: %s's goods" % pair[0])
		if thing == null:
			_close()
			continue
		var finds := thing.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node.has_meta(&"find") and String(node.get_meta(&"find")) == pair[2])
		check(finds.size() >= int(pair[3]), "35.7 %s by %d of the finds' %s (%d)" % [pair[0], pair[3], pair[2], finds.size()])
		check(thing.find_children("*", "Light3D", true, false).is_empty(), "35.7 %s's goods: no find's light" % pair[0])
		var floor_find := FindLook.model(FindLook.Kind.RATION if pair[2] == "pickup_ration" else FindLook.Kind.CASSETTE)
		var on_floor := _first_paint(floor_find)
		var on_goods := _first_paint(finds[0] as Node3D) if not finds.is_empty() else null
		check(on_floor != null and on_goods != null and on_goods.albedo_color.v < on_floor.albedo_color.v, "35.7 %s's goods dimmed, the floor's find its own" % pair[0])
		floor_find.free()
		_close()
	return true


static func _first_paint(root: Node3D) -> StandardMaterial3D:
	if root == null:
		return null
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			return mesh.get_active_material(0) as StandardMaterial3D
	return null
