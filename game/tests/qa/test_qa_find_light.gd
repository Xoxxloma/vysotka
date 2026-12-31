## Acceptance, rules §8яп.6: the light over the finds a hero takes, in the run itself - an augmentation's container dark
## while the fight goes on and teal once the room is cleared, an upgrade amber, a boss's trophy cold white; no word
## names a find.
extends "res://tests/qa/qa_base.gd"

const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## The enemies harmless and in at once: the scene is about what they leave behind.
const QUIET := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"player/max_hp": 1000.0,
}
## The Trio's room at once, with a tier after her: her trophy is no last boss's (§8щ.1).
const AT_BOSS := {&"run/start_at_boss": 1.0, &"boss/intro": 0.0, &"run/tiers": 2.0, &"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0}
## The rule's column, m; how long its light takes to come up at most, s.
const COLUMN_TALL := 6.0
const COMES_UP := 1.5
const WORDS: Array[String] = ["УЛУЧШЕНИЕ", "АУГМЕНТАЦИЯ", "ТРОФЕЙ"]
enum Hue { AMBER, TEAL, WHITE }

var _meta: String = qa_meta_path("find_light")


func _fresh(tier: int = 1) -> void:
	MetaStore.path = _meta
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_meta))
	MetaStore.reach_tier(tier)


func _done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_meta))
	MetaStore.path = ""


func _is(color: Color, hue: Hue) -> bool:
	match hue:
		Hue.AMBER:
			return color.s > 0.5 and color.h > 0.06 and color.h < 0.15
		Hue.TEAL:
			return color.s > 0.3 and color.h > 0.4 and color.h < 0.56
	return color.s < 0.25 and color.v > 0.7 and color.b >= color.r


func _column(find: Node3D) -> MeshInstance3D:
	return find.get_node_or_null(^"Beam/Column") as MeshInstance3D


## The find's column up over it, all its light of `hue`, no word over it.
func _lit(find: Node3D, hue: Hue, what: String) -> void:
	await game_seconds(COMES_UP)
	var column := _column(find)
	check(column != null and column.is_visible_in_tree(), "§8яп.6 %s: its column is up in the cleared room" % what)
	if column == null:
		return
	check_near((column.mesh as QuadMesh).size.y, COLUMN_TALL, "§8яп.6 %s: the column 6 m tall" % what)
	check(flat_distance(column.global_position, find.global_position) < 0.1, "§8яп.6 %s: it stands over its find" % what)
	for part: String in ["Column", "Pool", "Edge"]:
		var material := (find.get_node(NodePath("Beam/" + part)) as MeshInstance3D).material_override as StandardMaterial3D
		check(_is(material.albedo_color, hue), "§8яп.6 %s: its %s is %s" % [what, part, material.albedo_color])
	var lamps := find.find_children("*", "Light3D", true, false)
	check(not lamps.is_empty(), "control: %s has a lamp" % what)
	for lamp in lamps:
		check(_is((lamp as Light3D).light_color, hue), "§8яп.6 %s: its lamp is %s" % [what, (lamp as Light3D).light_color])
	for node in find.find_children("*", "Label3D", true, false):
		var text := (node as Label3D).text.to_upper()
		check(not WORDS.any(func(word: String) -> bool: return text.contains(word)), "§8яп.6 %s: no word names it: «%s»" % [what, text])


func test_a_container_is_dark_in_the_fight_and_teal_after_it() -> bool:
	_fresh()
	await start_main(9401, QUIET)
	no_hit_stop()
	await physics_frames(10)
	var elite := spawn(&"creep", open_spot_near(player.global_position, 1.0), false, true)
	await game_seconds(1.5)
	kill(elite)
	await game_seconds(COMES_UP)
	var finds := director.get_augment_pickups()
	check_eq(finds.size(), 1, "control: the first elite leaves a container")
	if not finds.is_empty():
		var find: Node3D = finds[0]
		check_eq(director.state, RunDirector.State.FIGHT, "control: the fight goes on")
		check(not _column(find).is_visible_in_tree(), "§8яп.6 no light over it in the fight")
		await clear_room(60.0)
		check_eq(director.state, RunDirector.State.CLEARED, "control: the room is cleared")
		await _lit(find, Hue.TEAL, "an augmentation")
	await finish()
	_done()
	return true


func test_an_upgrade_after_the_second_fight_is_amber() -> bool:
	_fresh()
	await start_main(8401, QUIET)
	no_hit_stop()
	var seen := false
	for room in 6:
		await physics_frames(3)
		if FIGHTING.has(director.room_type()):
			await clear_room(120.0)
			await physics_frames(5)
			var finds := director.get_upgrade_pickups()
			if not finds.is_empty():
				await _lit(finds[0], Hue.AMBER, "an upgrade")
				seen = true
				break
		var kind := next_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(seen, "control: an upgrade lay in one of the first rooms")
	await finish()
	_done()
	return true


func test_a_boss_s_trophy_is_cold_white() -> bool:
	_fresh(2)
	await start_main(21901, AT_BOSS)
	no_hit_stop()
	catch_restarts()
	var boss: Boss = null
	var until := clock.now + 6.0
	while boss == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(Groups.ENEMIES):
			if node is Boss:
				boss = node
	check(boss != null, "control: the Trio in her room")
	if boss != null:
		kill(boss)
		until = clock.now + 10.0
		while director.trophy_pickup() == null and clock.now < until:
			await physics_frames(1)
		check(director.trophy_pickup() != null, "control: her trophy lies there")
		if director.trophy_pickup() != null:
			await _lit(director.trophy_pickup(), Hue.WHITE, "a trophy")
	await finish()
	_done()
	return true
