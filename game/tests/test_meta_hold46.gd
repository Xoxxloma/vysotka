## MetaStore keeps its reads while a holder stands (the director in a fight and its cleared room): one disk read till
## its own write, a new file or the holder's end, so a kill no longer reads the file. With no holder every read is
## the disk's - a test that writes the file itself sees it.
extends TestCase

const META := "user://test_meta_hold46.cfg"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_meta_hold46"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
## The key _holds() changes past MetaStore (the house's section: nothing here reads it).
const PROBE := "test_meta_hold46_probe"


func pinned() -> Dictionary:
	return {&"meta/perks": 0.0}


func cleanup() -> void:
	MetaStore.hold(null)
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	super.cleanup()


## Whether MetaStore keeps its reads now, by what it does: the file changed past it within the same second of its
## mark on the disk (the file's time is whole seconds) is not seen while it keeps them, seen at once with none.
## A second turned between the write and its read - asked again.
func _holds() -> bool:
	for attempt in 5:
		var at := MetaStore.file()
		var seen: int = MetaStore.house_value(PROBE, 0)
		var mark := FileAccess.get_modified_time(at) if FileAccess.file_exists(at) else -1
		var config := ConfigFile.new()
		config.load(at)
		config.set_value(MetaStore.HOUSE_SECTION, PROBE, seen + 1)
		config.save(at)
		if FileAccess.get_modified_time(at) != mark:
			continue
		var now: int = MetaStore.house_value(PROBE, 0)
		return now == seen
	failures.append("control: the file's mark never stood still over a write")
	return false


func test_held_one_read_till_a_write_none_without_a_holder() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	MetaStore.add_scrap(5)
	var holder := add_node(Node.new())
	MetaStore.hold(holder)
	check(_holds(), "29: held - the file read once (a change past MetaStore in the same second unseen)")
	check_eq(MetaStore.scrap(), 5, "and what it holds")
	MetaStore.add_scrap(3)
	check_eq(MetaStore.scrap(), 8, "29: a write of MetaStore's - read afresh, the write seen")
	MetaStore.path = "user://test_meta_hold46_other.cfg"
	check_eq(MetaStore.scrap(), 0, "another file: its own")
	MetaStore.path = META
	check_eq(MetaStore.scrap(), 8, "and back")
	# A test may delete the file past MetaStore while one holds it.
	DirAccess.remove_absolute(META)
	check_eq(MetaStore.scrap(), 0, "29: held, the file deleted past MetaStore - seen (the mark on the disk)")
	MetaStore.add_scrap(10)
	check_eq(MetaStore.scrap(), 10, "and a write after it from the empty file, not the cache's 8")
	holder.get_parent().remove_child(holder)
	check(not _holds(), "29: the holder out of the tree - every read the disk's")
	holder.free()
	var config := ConfigFile.new()
	config.set_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, 42)
	config.save(META)
	check_eq(MetaStore.scrap(), 42, "no holder: a file written past MetaStore (a test's) seen")
	MetaStore.path = META
	DirAccess.remove_absolute("user://test_meta_hold46_other.cfg")
	return true


func test_the_director_holds_in_a_fight_and_its_clear() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	var arena := add_node(Arena.new()) as Arena
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := add_node(WaveDirector.new()) as WaveDirector
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	director.begin(4629)
	await physics_frames(3)
	var plan := director.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == Tiers.FIGHT:
			director.run.room = room
			break
	director.start_room()
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.FIGHT, "control: a fight")
	check(_holds(), "29: held in the fight")
	for step in 900:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
	check(_holds(), "29: and in its clear (its rewards read the meta)")
	director.set_state(RunDirector.State.INSTALL)
	check(not _holds(), "29: a screen - every read the disk's")
	director.set_state(RunDirector.State.FIGHT)
	check(_holds(), "control: a fight again")
	director.get_parent().remove_child(director)
	check(not _holds(), "29: the director gone - none")
	director.free()
	return true
