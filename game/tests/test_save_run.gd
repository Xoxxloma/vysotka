## Rules §8ы.4-6 (task 21, idea 12, slice B; D-069): the run's mark
## (run/in_progress) - set as it leaves the shelter, kept after each room cleared
## (the autosave: its rooms, its scrap, the house's count), gone as it ends; the
## game started with it (crashed, shut mid-run) - the run counted as left for the
## menu (§8н.3): its scrap stays, no summary, story/returns +1, the last run's
## note, the house's window its count; once a launch.
extends TestCase

const SOURCE := &"test_save_run"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	HouseMemory.wipe()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_mark_set_kept_after_each_room_gone_at_the_end() -> bool:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	var arena := Arena.new()
	add_node(arena)
	var player := PlayerStub.new()
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	check(MetaStore.run_in_progress().is_empty(), "control: no mark before the run")
	director.begin(2901)
	await physics_frames(3)
	var mark := MetaStore.run_in_progress()
	check(not mark.is_empty(), "§8ы.5 the mark as the run leaves the shelter")
	check_eq(int(mark.get("rooms", -1)), 0, "no room cleared yet")
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	check(director.state != RunDirector.State.FIGHT, "control: room 1 cleared")
	mark = MetaStore.run_in_progress()
	check_eq(int(mark.get("rooms", -1)), 1, "§8ы.4 the autosave after a room cleared: its rooms")
	# The room's reward may come after the mark (banked in the meta as it comes).
	check(int(mark.get("scrap", -1)) >= 0 and int(mark.get("scrap", -1)) <= director.run.scrap, "its scrap: %d of %d" % [int(mark.get("scrap", -1)), director.run.scrap])
	check(mark.get("house", null) is Dictionary and (mark["house"] as Dictionary).has("paths"), "§8ы.4 the house's count in it: %s" % [mark.get("house")])
	director.call(&"_close_run", false)
	check(MetaStore.run_in_progress().is_empty(), "§8ы.5 the run ended: the mark gone")
	return true


func test_a_run_cut_short_counted_as_left_for_the_menu() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	MetaStore.add_scrap(40)
	var returns := MetaStore.story_returns()
	MetaStore.set_run_in_progress({"rooms": 3, "scrap": 40, "house": {"paths": {"1": {"vent": 1}}, "shots": {"chain": 4}, "boss": "trio"}})
	check(RunDirector.recover_crashed_run(), "§8ы.5 a mark: the run cut short")
	check_eq(MetaStore.story_returns(), returns + 1, "§8н.3 story/returns +1")
	check_eq(MetaStore.scrap(), 40, "§8н.3 its scrap stays (banked as it came)")
	var last := MetaStore.last_run()
	check_eq(String(last.get("end", "")), "death", "the last run's note as a left one's")
	check_eq(int(last.get("rooms", -1)), 3, "its rooms")
	check_eq(int(last.get("scrap", -1)), 40, "its scrap")
	var runs := HouseMemory.runs()
	check_eq(runs.size(), 1, "§8ы.4 the house's window: its count")
	if not runs.is_empty():
		check_eq(int((((runs[0] as Dictionary)["paths"] as Dictionary)["1"] as Dictionary)["vent"]), 1, "its paths")
	check(MetaStore.run_in_progress().is_empty(), "the mark gone")
	check(not RunDirector.recover_crashed_run(), "never twice")
	check_eq(MetaStore.story_returns(), returns + 1, "counted once")
	return true


func test_the_launch_checks_once() -> bool:
	var was: bool = Boot._launch_checked
	var returns := MetaStore.story_returns()
	MetaStore.set_run_in_progress({"rooms": 2, "scrap": 0, "house": {}})
	Boot._launch_checked = false
	check(Boot.check_launch(), "§8ы.5 the game started with the mark: counted")
	check_eq(MetaStore.story_returns(), returns + 1, "story/returns +1")
	MetaStore.set_run_in_progress({"rooms": 2, "scrap": 0, "house": {}})
	check(not Boot.check_launch(), "once a launch (a run going on later is never taken for a crash)")
	check_eq(MetaStore.story_returns(), returns + 1, "not counted again")
	MetaStore.clear_run_in_progress()
	Boot._launch_checked = was
	return true
