## Sounds ready for their files: steps by the floor, the ambience by the place with the house's hum,
## the chambers' casts, the psychosis' thresholds, «Панцирь»'s blow, a broken thing by its material.
## Files not there yet stand in by the fist's.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const MORE := preload("res://audio/more_sfx.gd")
const HERO_WORLD := preload("res://audio/hero_world_sounds.gd")
const SOURCE := &"test_more_sfx47"
const HEARTBURST := preload("res://drum/effects/heartburst.gd")


## A decree with its water everywhere (as «Потоп» over its floor).
class WetDecree:
	extends Decree

	func in_water(_at: Vector3) -> bool:
		return true


## No psychosis ladder (psychosis/ladder 0): this file's own numbers at a psychosis level; the ladder's steps are test_psychosis_ladder58's.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _director() -> AudioDirector:
	var audio := AudioDirector.new()
	add_node(audio)
	return audio


func _stand_in(files: SfxPlayer, ids: Array[StringName]) -> void:
	var streams: Dictionary = files.get(&"_streams")
	for id in ids:
		streams[id] = files.streams_of(&"fist_hit")


func _layout(id: StringName, surface: StringName = RoomLayout.SURFACE_TILES, path: StringName = &"") -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.surface = surface
	layout.path = path
	return layout


## The step's sound at `here` on `layout`, the scene's decrees and puddles as the hero's sounds keep them.
func _step_on(layout: RoomLayout, here: Vector3) -> StringName:
	return HERO_WORLD.step_of(layout, here, tree.get_nodes_in_group(Decree.GROUP), tree.get_nodes_in_group(WaterPuddle.GROUP))


func test_the_steps_by_the_floor_of_the_place() -> bool:
	var here := Vector3(0.0, 0.0, 0.0)
	check_eq(_step_on(_layout(&"kitchen_v2", RoomLayout.SURFACE_TILES, Tiers.FLATS), here), &"step_wood", "47.7b No. 3: the flats' parquet")
	check_eq(_step_on(_layout(&"kitchen_v2", RoomLayout.SURFACE_TILES, Tiers.STAIRS), here), &"step_concrete", "No. 1: the stairs' concrete")
	check_eq(_step_on(_layout(&"vent_ducts", RoomLayout.SURFACE_DUCT, Tiers.VENT), here), &"step_metal", "No. 2: a duct's tin")
	check_eq(_step_on(_layout(&"t2_lathe_hall", RoomLayout.SURFACE_FACTORY), here), &"step_grate", "No. 4: the workshops' grating")
	check_eq(_step_on(_layout(RoofRoom.ID), here), &"step_grate", "and the roof's")
	check_eq(_step_on(_layout(Basement.ID, RoomLayout.SURFACE_CONCRETE), here), &"step_concrete", "the basement's concrete")
	# A flood's water under him (any decree that says so).
	var water := WetDecree.new()
	water.add_to_group(Decree.GROUP)
	add_node(water)
	check_eq(_step_on(_layout(&"kitchen_v2"), here), &"step_water", "No. 5: in the water")
	return true


## A step a stride - 1.6 m at a run, 0.9 m at the shelter's walk.
func test_a_step_a_stride_by_the_hero_s_pace() -> bool:
	var audio := _director()
	var hero := HeroStub.new()
	hero.add_to_group(Groups.PLAYER)
	add_node(hero)
	await frames(2)
	var files := audio.files
	var ids: Array[StringName] = [&"step_concrete", &"step_wood", &"step_metal", &"step_grate", &"step_water"]
	_stand_in(files, ids)
	var count := func() -> int:
		var all := 0
		for id in ids:
			all += files.play_count(id)
		return all
	check_near(HERO_WORLD.stride_of(7.0), 1.6, "48.2 a run's stride 1.6 m", 0.001)
	check_near(HERO_WORLD.stride_of(2.6), 0.9, "the shelter's walk 0.9 m", 0.001)
	check(HERO_WORLD.stride_of(5.0) > 0.9 and HERO_WORLD.stride_of(5.0) < 1.6, "between them by the pace")
	check_near(7.0 / HERO_WORLD.stride_of(7.0), 4.4, "about 4 steps a second running (were 9.3)", 0.05)
	var before: int = count.call()
	# A run: 7 m/s, 0.12 m a frame, 5 m in all - 3 strides of 1.6 m.
	hero.velocity = Vector3(7.0, 0.0, 0.0)
	for i in 42:
		hero.global_position.x += 0.12
		await frames(1)
	check_eq(count.call() - before, 3, "47.7b No. 1, 48.2: 5 m run, a step each 1.6 m")
	before = count.call()
	# The shelter's walk: 2.6 m/s, 0.05 m a frame, 2.8 m - 3 strides of 0.9 m.
	hero.velocity = Vector3(2.6, 0.0, 0.0)
	for i in 56:
		hero.global_position.x += 0.05
		await frames(1)
	check_eq(count.call() - before, 3, "2.8 m walked, a step each 0.9 m")
	before = count.call()
	hero.global_position.x += 10.0
	await frames(2)
	check_eq(count.call(), before, "a teleport is no step")
	return true


## On a belt a stride is his own walk alone (a belt sounds as the workshop's floor): carried
## standing he makes no step, walking along it his steps as on the floor.
func test_a_belt_s_carry_is_no_step() -> bool:
	var audio := _director()
	var room := Node3D.new()
	add_node(room)
	var belt := Conveyor.new().setup(Rect2(-20.0, -1.0, 40.0, 2.0), Vector2.RIGHT)
	room.add_child(belt)
	var hero := HeroStub.new()
	hero.add_to_group(Groups.PLAYER)
	add_node(hero)
	hero.global_position = Vector3(-15.0, 0.0, 0.0)
	await frames(2)
	var files := audio.files
	var ids: Array[StringName] = [&"step_concrete", &"step_wood", &"step_metal", &"step_grate", &"step_water"]
	_stand_in(files, ids)
	var count := func() -> int:
		var all := 0
		for id in ids:
			all += files.play_count(id)
		return all
	check(HERO_WORLD.on_belt(tree.get_nodes_in_group(Conveyor.GROUP), hero.global_position), "control: he stands on the belt")
	check(not HERO_WORLD.on_belt(tree.get_nodes_in_group(Conveyor.GROUP), Vector3(0.0, 0.0, 5.0)), "control: the floor beside it is no belt")
	var before: int = count.call()
	# Standing, carried 4 m/s for 5 m: no stride of his.
	hero.velocity = Vector3.ZERO
	for i in 75:
		hero.global_position.x += 4.0 / 60.0
		await frames(1)
	check_eq(count.call() - before, 0, "51.5 carried standing: no step (%d)" % (count.call() - before))
	before = count.call()
	# Running 7 m/s along it (11 m/s over the ground) for 1 s: his 7 m - 4 strides of 1.6 m, not 6.
	hero.velocity = Vector3(7.0, 0.0, 0.0)
	for i in 60:
		hero.global_position.x += 11.0 / 60.0
		await frames(1)
	check_eq(count.call() - before, 4, "51.5 running along the belt: the steps of his own 7 m")
	return true


func test_the_ambience_by_the_place() -> bool:
	var hum := &"amb_house_hum_loop"
	check_eq(HERO_WORLD.ambience_of(_layout(Basement.ID)), [&"amb_shelter_loop"] as Array[StringName], "47.7b the basement its own, no house")
	check_eq(HERO_WORLD.ambience_of(_layout(RoofRoom.ID)), [&"amb_roof_loop"] as Array[StringName], "the roof")
	check_eq(HERO_WORLD.ambience_of(_layout(&"kitchen_v2", RoomLayout.SURFACE_TILES, Tiers.FLATS)), [&"amb_flats_loop", hum] as Array[StringName], "the flats, the hum over")
	check_eq(HERO_WORLD.ambience_of(_layout(&"kitchen_v2", RoomLayout.SURFACE_TILES, Tiers.STAIRS)), [&"amb_stairwell_loop", hum] as Array[StringName], "the stairs")
	check_eq(HERO_WORLD.ambience_of(_layout(Stairway.ID)), [&"amb_stairwell_loop", hum] as Array[StringName], "the stairway between the tiers")
	check_eq(HERO_WORLD.ambience_of(_layout(&"vent_ducts", RoomLayout.SURFACE_DUCT, Tiers.VENT)), [&"amb_vent_loop", hum] as Array[StringName], "the vent")
	check_eq(HERO_WORLD.ambience_of(_layout(&"t2_lathe_hall", RoomLayout.SURFACE_FACTORY)), [&"amb_workshops_loop", hum] as Array[StringName], "tier 2's workshops")
	check_eq(HERO_WORLD.ambience_of(_layout(&"open")), [hum] as Array[StringName], "a room of no place: the hum alone")
	check(HERO_WORLD.ambience_of(_layout(StudioRoom.ID)).is_empty(), "the studio none")
	return true


## Tiers 3-4 sound as themselves: a place's loop is its look's, with files; the ways behind the walls neither the
## halls' nor the house's vent's.
func test_the_upper_tiers_have_their_own_ambience() -> bool:
	var files := SfxPlayer.new()
	add_node(files)
	await frames(1)
	var behind: Array[StringName] = []
	for tier: int in [3, 4]:
		var loops: Dictionary[StringName, StringName] = {}
		for path: StringName in Tiers.PATHS:
			for place: StringName in RoomTemplates.tier_pool(path, tier):
				var layout := _layout(place, RoomLayout.SURFACE_TILES, path)
				layout.dress = TierDef.dress_of_place(place)
				loops[path] = HERO_WORLD.ambience_of(layout)[0]
				check(not files.streams_of(loops[path]).is_empty(), "%s: its loop has files (%s)" % [place, loops[path]])
		check(loops[Tiers.VENT] != loops[Tiers.STAIRS], "tier %d: another air behind the walls" % tier)
		behind.append(loops[Tiers.VENT])
	check(behind[0] != behind[1] and not behind.has(&"amb_vent_loop"), "each tier its own (%s)" % [behind])
	return true


func test_the_ambience_crossfades_and_dips_under_a_fight() -> bool:
	# The player alone: AudioDirector would set the fight by the drum it has not.
	var files := SfxPlayer.new()
	add_node(files)
	await frames(1)
	_stand_in(files, [&"amb_flats_loop", &"amb_vent_loop", &"amb_house_hum_loop"])
	files.set_ambience([&"amb_flats_loop", &"amb_house_hum_loop"] as Array[StringName])
	await seconds(SfxPlayer.AMBIENCE_FADE + 0.2)
	check_eq(files.ambience(), [&"amb_flats_loop", &"amb_house_hum_loop"] as Array[StringName], "47.7b the place's loop and the hum")
	var flats := files.get_node_or_null(^"Ambience_amb_flats_loop") as AudioStreamPlayer
	check(flats != null and flats.bus == AudioBuses.AMBIENCE, "on the ambience's bus")
	if flats != null:
		var calm := flats.volume_db
		files.set_fight(true)
		await frames(2)
		check_near(flats.volume_db - calm, files.tune(&"audio/amb_fight_db") - files.tune(&"audio/amb_calm_db"), "§13.4 -18 dB under a fight, -10 out of it", 0.01)
		files.set_fight(false)
	files.set_ambience([&"amb_vent_loop", &"amb_house_hum_loop"] as Array[StringName])
	await frames(2)
	check(files.get_node_or_null(^"Ambience_amb_flats_loop") != null, "the old one fades out (no cut)")
	await seconds(SfxPlayer.AMBIENCE_FADE + 0.2)
	check(files.get_node_or_null(^"Ambience_amb_flats_loop") == null, "gone after its fade")
	check_eq(files.ambience(), [&"amb_house_hum_loop", &"amb_vent_loop"] as Array[StringName], "the hum goes on, the vent's came in")
	files.set_ambience([] as Array[StringName])
	return true


func test_the_chambers_own_casts_once_there() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	if files.streams_of(&"stim_cast").is_empty():
		check_eq(audio.shot_sound(&"stim"), &"shot_wave", "47.7b No. 23: no file yet - the wave's")
	_stand_in(files, [&"stim_cast"])
	check_eq(audio.shot_sound(&"stim"), &"stim_cast", "its own once there")
	check_eq(audio.shot_sound(&"lunge"), &"lunge_shot", "control: task 23's own stay")
	return true


func test_the_psychosis_thresholds_and_the_casing() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	_stand_in(files, [&"psy_threshold", &"casing_absorb"])
	Events.psychosis_changed.emit(30.0, 30.0, 0.0)
	Events.psychosis_changed.emit(45.0, 45.0, 0.0)
	check_eq(files.play_count(&"psy_threshold"), 1, "47.7b No. 52: 40 crossed")
	Events.psychosis_changed.emit(50.0, 50.0, 0.0)
	check_eq(files.play_count(&"psy_threshold"), 1, "none within")
	await seconds(files.tune(&"audio/merge_sec") + 0.05)
	Events.psychosis_changed.emit(72.0, 72.0, 0.0)
	check_eq(files.play_count(&"psy_threshold"), 2, "70 crossed")
	Events.casing_changed.emit(2)
	Events.casing_changed.emit(1)
	check_eq(files.play_count(&"casing_absorb"), 1, "No. 19: «Панцирь» spent a charge")
	await frames(1)
	Events.casing_changed.emit(3)
	check_eq(files.play_count(&"casing_absorb"), 1, "charged again: no sound")
	return true


func test_a_broken_thing_by_what_it_is_made_of() -> bool:
	check_eq(MORE.break_sound("BottleRack window_glass", &"small"), &"break_glass", "47.7b No. 55: glass")
	check_eq(MORE.break_sound("table_kitchen", &"cover"), &"break_wood", "No. 54: wood by default")
	check_eq(MORE.break_sound("locker_metal", &"cover"), &"break_metal", "No. 56: metal")
	check_eq(MORE.break_sound("toilet", &"small"), &"break_ceramic", "No. 57: ceramic")
	check_eq(MORE.break_sound("whatever", &"bearing"), &"break_concrete", "No. 58: a bearing body concrete")
	var audio := _director()
	await frames(1)
	var files := audio.files
	_stand_in(files, [&"break_glass"])
	var window := Node3D.new()
	window.name = "Window"
	add_node(window)
	Events.thing_broken.emit(window, &"small", &"fist")
	check_eq(files.play_count(&"break_glass"), 1, "a window's break: glass, where it stood")
	check(files.last_played()["positional"], "positional")
	return true


## «Синтез»'s pull sounds as its core lands, for mod/synth_pull_sec, and its blast comes as it
## ends.
func test_the_synthesis_core_pulls_from_its_landing_into_its_blast() -> bool:
	# The drum on whatever a test before left (a modifier: cleanup() takes it off).
	Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 1.0)
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var audio := _director()
	await frames(3)
	var files := audio.files
	check(not files.streams_of(&"synth_shot").is_empty() and not files.streams_of(&"synth_blast").is_empty(), "control: both files there")
	check_eq(audio.shot_sound(&"heartburst"), &"synth_throw", "its shot the throw's")
	var pulls := files.play_count(&"synth_shot")
	var blasts := files.play_count(&"synth_blast")
	rig.effects.cast(&"heartburst")
	var waited := 0
	while files.play_count(&"synth_shot") == pulls and waited < 240:
		await physics_frames(1)
		waited += 1
	check_eq(files.play_count(&"synth_shot"), pulls + 1, "the pull as the core lands")
	check_eq(files.play_count(&"synth_blast"), blasts, "no blast yet")
	var landed := files.clock()
	while files.play_count(&"synth_blast") == blasts and files.clock() - landed < 3.0:
		await physics_frames(1)
	check_near(files.clock() - landed, HEARTBURST.TUNING[&"mod/synth_pull_sec"], "the blast %.1f s after the landing: the pull's length" % HEARTBURST.TUNING[&"mod/synth_pull_sec"], 0.15)
	check_near(HEARTBURST.TUNING[&"mod/synth_pull_sec"], 1.5, "§8яб.8 1.5 s, the file's length", 0.001)
	return true


## «Утилизатор»'s heal and a module repeated by «Дублёр» or «Рикошет» heard.
func test_the_utilizer_heals_aloud_and_an_echo_shoots_again() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	_stand_in(files, [&"hero_heal"])
	var heals := files.play_count(&"hero_heal")
	Events.sfx.emit(&"hero_heal", Vector3.INF)
	check_eq(files.play_count(&"hero_heal"), heals + 1, "control: the heal's sound by its event")
	var shots := files.play_count(&"lunge_shot")
	Events.module_echoed.emit(&"lunge")
	check_eq(files.play_count(&"lunge_shot"), shots + 1, "47.7b No. 41: the echo shoots «Выпад»'s own again")
	return true
