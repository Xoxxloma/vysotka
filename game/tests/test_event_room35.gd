## Rules §8яп.2, task 35.3 (the author: «комната, которая с жителем, — нужно сделать
## её маленькой, типа тамбура»): a resident's event in a room of its own on either
## tier (EventRoom: tier 1 an entrance hall, tier 2 a workshop's checkpoint), about
## 6.5 x 5 m - the way in a door in the south wall, two ways on (a fork's two
## places), the resident by his thing at his own spot off the hero's, the walls
## dressed, no hazard; the hero gets to each door and to talking reach of him
## (Resident.TALK_REACH 1.9 m) over free floor. In a run the event room is this
## one, its resident at his spot, its way on open, the camera nearer (the lead:
## room/event_camera_fit), its two signs apart; a fighting room's camera as ever.
## §8яр.1 (task 39.6): each neighbour's own room of EventRoom.IDS too - the doors,
## the hero's ways to them and to him as here; the rest in test_neighbour_rooms39.
extends TestCase

const SOURCE := &"test_event_room35"
## §8яр.1: the floor a neighbour's spot keeps in his own room (a seated one's
## knees go under his desk).
const SEATED_CLEAR := 0.25
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_two_rooms() -> bool:
	for id: StringName in EventRoom.IDS:
		var own := id != EventRoom.VESTIBULE and id != EventRoom.CHECKPOINT
		var layout := RoomTemplates.make(id)
		check_eq(layout.id, id, "control: %s made" % id)
		check(layout.size.x <= 7.0 and layout.size.y <= 5.5 and layout.size.x * layout.size.y >= 25.0, "§8яп.2 %s about 6 x 5: %s" % [id, layout.size])
		check_eq(layout.doors.size(), 2, "§8яп.2 %s: the way on (a fork's two places)" % id)
		check_eq(layout.entry_points.size(), 1, "§8яп.2 %s: the way in, a door" % id)
		if layout.entry_points.size() == 1:
			check(layout.entry_points[0].y >= layout.size.y * 0.5 - 0.01, "%s: the way in in the south wall, behind the hero" % id)
		check(layout.hatches.is_empty() and layout.panels.is_empty() and layout.pipes.is_empty() and layout.barrels.is_empty(), "%s: no hazard" % id)
		var kits := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind", "") == "kit")
		if not own:
			check(kits.size() >= 3, "§8яп.2 %s: its walls dressed: %d kits" % [id, kits.size()])
		var spot: Vector2 = layout.get_meta(EventRoom.RESIDENT_META, Vector2.INF)
		# §8яр.1: a neighbour's room's own - him by his things (seated at a desk,
		# his knees under it): a slim body's floor.
		if own and not String(id).ends_with(String(ResidentEvents.STRAY_THING)):
			check(spot.is_finite() and layout.is_free(spot, SEATED_CLEAR), "%s: the resident's spot on free floor" % id)
		elif own:
			check(spot.is_finite() and not layout.is_free(spot, 0.05), "%s: the stray thing a body at its spot" % id)
		else:
			check(spot.is_finite() and layout.is_free(spot, 1.0) and layout.is_free(spot + Vector2(Resident.THING_SIDE, 0.0), 0.6), "%s: the resident's spot and his thing's on free floor" % id)
		check(spot.distance_to(layout.player_spawn) >= 2.5, "%s: the resident off the hero's spot: %.1f m" % [id, spot.distance_to(layout.player_spawn)])
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(2)
		var nav := arena.nav.with_radius(0.45)
		var from := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
		for door in layout.doors:
			var inward := layout.inward_normal(door)
			var before := door + inward * 1.0
			check(not nav.find_path(from, Vector3(before.x, 0.0, before.y)).is_empty(), "%s: the hero to the door at %s" % [id, door])
		var near := false
		for step in 16:
			var at := spot + Vector2.from_angle(TAU * step / 16.0) * (Resident.TALK_REACH - 0.4)
			if layout.is_free(at, 0.45) and not nav.find_path(from, Vector3(at.x, 0.0, at.y)).is_empty():
				near = true
				break
		check(near, "§8яп.2 %s: the hero to talking reach of him (%.1f m)" % [id, Resident.TALK_REACH])
		arena.queue_free()
		await physics_frames(1)
	return true


## The lead on the final frames: past its south-east wall an orange figure - the
## room's ad hologram (PosterLook.hologram_spot), its presenter over the walls'
## cut, seen by the nearer camera. None in the event room, whatever its chance;
## a flat's room has its spot (the control).
func test_no_hologram_in_it() -> bool:
	_knob(Hologram.CHANCE_KEY, 1.0)
	for id: StringName in EventRoom.IDS:
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(id)
		add_node(arena)
		await physics_frames(2)
		check(PosterLook.hologram_spot(arena.layout).is_empty(), "§8яп.2 %s: no ad hologram" % id)
		check(arena.find_children("*", "Hologram", true, false).is_empty(), "%s: none built" % id)
		arena.queue_free()
		await physics_frames(1)
	var spots := 0
	for seed in 6:
		var layout := RoomTemplates.make(&"kitchen_v2", false, null, seed)
		layout.dress_seed = seed
		if not PosterLook.hologram_spot(layout).is_empty():
			spots += 1
	check(spots > 0, "control: a flat's room has its spot at chance 1 (%d of 6)" % spots)
	return true


func test_a_run_s_event_room_is_it() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	for tier: int in [1, 2]:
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
		check(room > 0, "control: tier %d has an event room" % tier)
		if room > 0:
			_director.run.room = room
			_director.next_event = ResidentEvents.MOONSHINE if tier == 1 else ResidentEvents.SNITCH
			_director.call(&"_start_tier_room")
			await physics_frames(3)
			var arena := _scene.get(&"arena") as Arena
			var event := ResidentEvents.MOONSHINE if tier == 1 else ResidentEvents.SNITCH
			check_eq(arena.layout.id, EventRoom.template(tier, event), "§8яп.2 tier %d: the event in its own room" % tier)
			var resident := _director.resident()
			check(resident != null, "tier %d: its resident" % tier)
			if resident != null:
				var at := Vector2(resident.position.x, resident.position.z)
				var spot: Vector2 = arena.layout.get_meta(EventRoom.RESIDENT_META, Vector2.INF)
				check(at.distance_to(spot) < 0.05, "tier %d: at his spot: %s" % [tier, at])
			# Its way on open (a fork's room both; another one, as every room's, one).
			check(arena.get_doors().any(func(door: Door) -> bool: return door.is_open()), "tier %d: its way on open" % tier)
			# The lead on its first frames: the camera nearer, the room filling the frame.
			var rig := _scene.get(&"camera_rig") as CameraRig
			check_near(rig.near, Tuning.f(&"room/event_camera_fit", EventRoom.TUNING[&"room/event_camera_fit"]), "§8яп.2 tier %d: the camera at room/event_camera_fit of its distance" % tier)
			# Its two signs apart side by side (each narrow), off the resident's name.
			var doors := arena.get_doors()
			if doors.size() == 2:
				var north := (doors[0].get_node(^"Label") as Node3D).global_position
				var east := (doors[1].get_node(^"Label") as Node3D).global_position
				check(absf(east.x - north.x) >= (doors[0].sign_width + doors[1].sign_width) * 0.5, "§8яп.2 tier %d: the signs side by side, apart: %.1f m" % [tier, absf(east.x - north.x)])
				if resident != null:
					check(absf(north.x - resident.global_position.x) >= doors[0].sign_width * 0.5 + 0.5, "tier %d: the north sign off the resident's name" % tier)
			# A fighting room after it: the camera at its whole distance again.
			for index in _director.run.tier.size():
				if TierPlan.FIGHTING.has(_director.run.tier.type_of(index + 1)):
					_director.run.room = index + 1
					break
			_director.call(&"_start_tier_room")
			await physics_frames(3)
			check_near(rig.near, 1.0, "tier %d: a fighting room's camera as ever" % tier)
		_scene.get_parent().remove_child(_scene)
		_scene.free()
		_scene = null
	return true
