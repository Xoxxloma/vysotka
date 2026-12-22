## Polish backlog 29 (task 46; dev3's measure, the lead): every kill read the meta
## file from the disk (Archive.open_for, «Подпитка»; «Шлейф» on each dash), 1.5-8 ms;
## a room's clear read it up to 12 ms. Now MetaStore keeps its reads while a holder
## stands (the director in a fight and its cleared room): one read till a write of
## MetaStore's, a new file, the holder's end. With no holder every read is the
## disk's - a test that writes the file itself sees it.
extends TestCase

const META := "user://test_meta_hold46.cfg"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_meta_hold46"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")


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


func test_held_one_read_till_a_write_none_without_a_holder() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	MetaStore.add_scrap(5)
	var holder := add_node(Node.new())
	MetaStore.hold(holder)
	var first := MetaStore._read()
	check(MetaStore._read() == first, "29: held - the file read once")
	check_eq(MetaStore.scrap(), 5, "and what it holds")
	MetaStore.add_scrap(3)
	check(MetaStore._read() != first, "29: a write of MetaStore's - read afresh")
	check_eq(MetaStore.scrap(), 8, "the write seen")
	MetaStore.path = "user://test_meta_hold46_other.cfg"
	check_eq(MetaStore.scrap(), 0, "another file: its own")
	MetaStore.path = META
	check_eq(MetaStore.scrap(), 8, "and back")
	# QA's warning: a test deletes the file past MetaStore while one holds it.
	DirAccess.remove_absolute(META)
	check_eq(MetaStore.scrap(), 0, "29: held, the file deleted past MetaStore - seen (the mark on the disk)")
	MetaStore.add_scrap(10)
	check_eq(MetaStore.scrap(), 10, "and a write after it from the empty file, not the cache's 8")
	holder.get_parent().remove_child(holder)
	check(MetaStore._read() != MetaStore._read(), "29: the holder out of the tree - every read the disk's")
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
	var plan := director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == Tiers.FIGHT:
			director.run.room = room
			break
	director.call(&"_start_tier_room")
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.FIGHT, "control: a fight")
	check(MetaStore._held(), "29: held in the fight")
	for step in 900:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
	check(MetaStore._held(), "29: and in its clear (its rewards read the meta)")
	director.call(&"_set_state", RunDirector.State.INSTALL)
	check(not MetaStore._held(), "29: a screen - every read the disk's")
	director.call(&"_set_state", RunDirector.State.FIGHT)
	check(MetaStore._held(), "control: a fight again")
	director.get_parent().remove_child(director)
	check(not MetaStore._held(), "29: the director gone - none")
	director.free()
	return true
