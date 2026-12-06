## Acceptance, rules 8n.6 (task 19, the rooms' transitions; game-developer2's 69dafa1,
## dc5d2e8): «the frames' fixes change no rule». At a run's start the props' models and
## pictures, the posters, the floors and the hologram's figure are asked of the loader's
## threads and held (PropPreload), the paper posters' pictures made in the worker threads
## (PosterLook.bake_pictures) - none of it headless, so the gate never walks it. Here it
## is forced (PropPreload.start(true)) and a tier walked: each room built of the same props
## as the same seed's walk without it, everything asked loaded and held.
## The frames themselves - game-developer2's bench on the author's machine, not here.
extends "res://tests/qa/qa_base.gd"

const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"holo/chance": 1.0,
}
const RUN_SEED := 19601
const ROOMS := 5
## Where the props and the hologram's figure come from.
const ART := "res://art/"


## The art scenes standing in the room now (props, assemblies, the hologram's figure).
func _props_here() -> PackedStringArray:
	var out := PackedStringArray()
	for node in arena.find_children("*", "", true, false):
		if node.is_queued_for_deletion():
			continue
		if node.scene_file_path.begins_with(ART):
			out.append(node.scene_file_path)
	out.sort()
	return out


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_VENT"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## The seed's tier walked ROOMS rooms: each room's art scenes.
func _walk() -> Array[PackedStringArray]:
	await start_main(RUN_SEED, TIER)
	no_hit_stop()
	var rooms: Array[PackedStringArray] = []
	for room in ROOMS:
		await physics_frames(3)
		rooms.append(_props_here())
		if director.state == RunDirector.State.FIGHT:
			await clear_room(150.0)
		await physics_frames(5)
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	await finish()
	return rooms


func test_the_rooms_built_off_the_preload_are_the_same() -> bool:
	if not awaits_text("class_name PropPreload", "rules 8n.6: the props asked at a run's start"):
		return true
	var plain := await _walk()
	check_eq(plain.size(), ROOMS, "control: %d rooms walked without the preload" % ROOMS)
	var shown := 0
	for room in plain:
		shown += room.size()
	check(shown > 0, "control: the rooms hold art scenes: %d" % shown)
	# The preload's state before (the tests' own), given back after.
	var asked_before: Dictionary = PropPreload._asked.duplicate()
	var held_before: Dictionary = PropPreload._held.duplicate()
	var asked := PropPreload.start(true)
	check(asked > 80, "control: the preload asked the props, posters, floors, the figure: %d" % asked)
	var preloaded := await _walk()
	check_eq(preloaded.size(), plain.size(), "§8n.6: as many rooms walked off the preload")
	for i in mini(plain.size(), preloaded.size()):
		check(preloaded[i] == plain[i], "§8n.6: room %d built of the same props off the preload: %d against %d" % [i + 1, preloaded[i].size(), plain[i].size()])
	# The loader's threads by the wall clock (frames run fast with --fixed-fps).
	var until := Time.get_ticks_msec() + 60000
	while not PropPreload.is_done() and Time.get_ticks_msec() < until:
		await frames(1)
	check(PropPreload.is_done(), "§8n.6: everything asked loaded and held: %d of %d" % [PropPreload.held(), PropPreload.asked()])
	PropPreload._asked.clear()
	PropPreload._asked.merge(asked_before)
	PropPreload._held.clear()
	PropPreload._held.merge(held_before)
	return true
