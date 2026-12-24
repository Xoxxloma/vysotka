## Rules §8а.12, §8а.14: the rest before the boss heals nothing, no choice, her door signed; the scrap kept between
## launches in the meta file. (§8а.10-11's modules of the elites and §8а.14а's screen before the climb are gone: §8б,
## §8л.4.)
extends TestCase

const SOURCE := &"test_tier_modules"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_tier_modules_meta.cfg"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
var _drum: DrumController
var _offers: Array = []


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _on_offer(offer: Offer) -> void:
	_offers.append(offer)


func _build() -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_offers = []
	_director.offer_due.connect(_on_offer)
	_director.begin(6006)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.start_room()
	await physics_frames(3)


## Rules §8а.12: the rest before the boss is a rest as any; §8а.2:
## a rest heals nothing by itself (`tier/rest_heal` 0, only the doctor's meta
## heals); over the door to the boss, the sign with her three lines.
func test_the_rest_before_the_boss_heals_nothing_and_signs_her_door() -> bool:
	await _build()
	_player.health.hp = 10.0
	await _enter(Tiers.REST_BOSS)
	check(_offers.is_empty() and _director.state == RunDirector.State.CLEARED, "§8а.12 no choice: a rest")
	check_near(_player.health.hp, 10.0, "§8а.2 (task 79.8) the rest itself heals nothing", 0.01)
	var labels: Array[String] = []
	for door in _arena.get_doors():
		if door.visible:
			labels.append(door.get_label())
	# §8в.4: her lines as the hero fights - the strong strike knocks her creep into her («отбрось»).
	var her_sign := TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN))
	check(labels.has(her_sign), "§8а.12 the sign over the door to the boss: %s" % [labels])
	for line in TierPlan.boss_lines():
		check(her_sign.contains(TierPlan.boss_text(line)), "the sign holds «%s»" % TierPlan.boss_text(line))
	return true


func test_the_scrap_lasts_between_launches() -> bool:
	await _build()
	check_eq(MetaStore.add_scrap(7), 7, "§8а.14 the scrap written")
	check_eq(MetaStore.add_scrap(3), 10, "and added")
	check_eq(MetaStore.scrap(), 10, "read back from the file")
	_director.begin(6007)
	await physics_frames(2)
	check_eq(MetaStore.scrap(), 10, "§8а.14 a new run: the scrap kept")
	MetaStore.path = ""
	check_eq(MetaStore.file(), MetaStore.HEADLESS_PATH, "a run without a window never writes the author's meta.cfg")
	return true
