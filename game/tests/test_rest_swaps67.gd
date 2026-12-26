## «Перемена»: a rest room's swap of an upgrade (`rest/swap_per_run` a run, +1 by the teacher's test), the
## card taken a level under the one given up, never under 1; the moonshiner swaps one in place of his drink
## when the hero is all but whole (event/moonshine/swap_from). The record: a "swap" event.
extends TestCase

const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const SOURCE := &"test_rest_swaps67"
const MAIN_SCENE := preload("res://main.tscn")
const REST_SWAPS := preload("res://run/rest_swaps.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
const META := "user://test_rest_swaps67_meta.cfg"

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
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META))
	MetaStore.path = ""
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run of the real scene on tier 2's stairs (a rest room).
func _stairs(seed: int) -> RunDirector:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"player/max_hp", 100000.0]]:
		_knob(pair[0], pair[1])
	MetaPerks.open_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	check(_director.on_stairs() and _director.is_rest_room(), "control: the stairs, a rest room")
	return _director


func _swap_events() -> Array:
	var log: RunLog = _scene.get(&"run_log")
	var events: Array = log.snapshot().get("events", [])
	return events.filter(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "swap")


func test_one_swap_a_run_on_a_rest() -> bool:
	MetaStore.path = META
	var director := await _stairs(6721)
	check(not director.services.purchases.swap_open(), "67.2 nothing taken - nothing to give up")
	director.run.upgrades[&"karepin"] = 1
	director.run.upgrades[&"keen_eye"] = 2
	check_eq(director.services.purchases.swaps_left(), 1, "67.2 rest/swap_per_run 1 - no card, no perk needed")
	check(director.services.purchases.swap_open(), "open on a rest")
	check(director.services.purchases.swap_upgrade(&"keen_eye"), "«Глазомер» given up")
	check(not director.run.upgrades.has(&"keen_eye"), "67.2 given up whole - both its levels")
	check_eq(director.state, RunDirector.State.CHOOSE, "a choice of three in its place")
	var offered := director.services.rewards.offered_upgrades()
	check(not offered.is_empty() and not offered.has(&"keen_eye"), "not the one given up: %s" % [offered])
	if not offered.is_empty():
		check(director.services.rewards.take_upgrade(offered[0]), "one taken")
		check_eq(int(director.run.upgrades.get(offered[0], 0)), 1, "67.2 a level under the one given up (2 -> 1)")
	await physics_frames(2)
	check_eq(director.services.purchases.swaps_left(), 0, "the run's one spent")
	check(not director.services.purchases.swap_open(), "67.2 no swap left - none open, a card to give up or not")
	var events := _swap_events()
	check_eq(events.size(), 1, "the record's swap")
	if events.size() == 1:
		check_eq([str(events[0].get("id", "")), str(events[0].get("where", "")), int(events[0].get("level", 0)), int(events[0].get("left", -1))], ["keen_eye", "rest", 2, 0], "its id, where, the level given up, the swaps left")
	return true


func test_the_level_after_a_swap() -> bool:
	check_eq([REST_SWAPS.level_after(3), REST_SWAPS.level_after(2), REST_SWAPS.level_after(1)], [2, 1, 1], "67.2 one under, never under 1")
	MetaStore.path = META
	var director := await _stairs(6722)
	director.run.upgrades[&"karepin"] = 3
	check(director.services.purchases.swap_upgrade(&"karepin"), "a card at 3 given up")
	var offered := director.services.rewards.offered_upgrades()
	if not offered.is_empty():
		director.services.rewards.take_upgrade(offered[0])
		check_eq(int(director.run.upgrades.get(offered[0], 0)), mini(2, Upgrades.LEVELS.cap(offered[0])), "67.2 the new one at 2 (no more than it has)")
	return true


func test_the_notebook_and_the_old_perk_one_more() -> bool:
	MetaStore.path = META
	_knob(&"meta/enabled", 1.0)
	check_eq(TeacherTasks.swap_bonus(), 0, "control: the test not done - none")
	MetaStore.add_task_done(TeacherTasks.TEST_BOSS70)
	check_eq(TeacherTasks.swap_bonus(), 1, "67.2 page 2's test done (a save's too) - +1")
	check_eq(REST_SWAPS.per_run({}), 2, "two a run")
	check_eq(REST_SWAPS.per_run({REST_SWAPS.OLD_PERK: 1}), 3, "67.2 a run holding the old perk - +1 more")
	var row := TeacherTasks.task(TeacherTasks.TEST_BOSS70)
	check_eq(StringName(row.get("perk", &"x")), &"", "67.2 the test opens no perk")
	check(not TeacherTasks.PERKS.has(REST_SWAPS.OLD_PERK), "67.2 «Перемена» no teacher's perk")
	check(not TeacherTasks.perks_open().has(REST_SWAPS.OLD_PERK), "never in the choice's pool")
	_knob(&"meta/enabled", 0.0)
	check_eq(TeacherTasks.swap_bonus(), 0, "the purchases not acting - none")
	return true


# --- the moonshiner --------------------------------------------------------------------

## The real scene in tier 1's event room with the moonshiner (test_resident_events' way).
func _moonshiner(seed: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = ResidentEvents.MOONSHINE
	_director.start_room()
	await physics_frames(3)
	return _director.resident()


func _row_ids() -> Array:
	return _director.services.events.event_rows().map(func(row: Dictionary) -> StringName: return StringName(row["id"]))


## §8ш.10: the swap in place of his drink has his words of its own before it, his ordinary ones after.
func test_the_moonshiner_speaks_of_the_swap_he_offers() -> bool:
	MetaStore.path = META
	check(await _moonshiner(6723) != null, "control: the moonshiner")
	NeighbourTalks.set_heard(ResidentEvents.MOONSHINE)
	_director.run.upgrades[&"karepin"] = 1
	var cues: Array[STAGE_CUE] = []
	var due := func(cue: STAGE_CUE) -> void: cues.append(cue)
	_director.stage_due.connect(due)
	_director.resident().talk_asked.emit()
	_director.stage_due.disconnect(due)
	check_eq(cues.size(), 1, "control: a talk")
	check_eq(cues[0].entries[-1]["text"], Strings.of(&"EVENT_MOONSHINE_LINE_2_SWAP"), "before the deal: the swap, no drink")
	check(_director.services.events.choose_event(&"opt_2"), "the swap chosen")
	check_eq(cues[0].entries[-1]["text"], Strings.of(&"EVENT_MOONSHINE_AFTER_2"), "after it")
	return true


func test_the_moonshiner_swaps_for_one_all_but_whole() -> bool:
	MetaStore.path = META
	var who := await _moonshiner(6723)
	check(who != null, "control: the moonshiner")
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	check_eq(_row_ids(), [&"opt_1"], "control: nothing taken - his drink")
	_director.run.upgrades[&"karepin"] = 1
	health.heal(health.max_hp)
	check_eq(_row_ids(), [&"opt_2"], "67.2 whole, a card taken: the swap, not the drink")
	health.apply_hit(HitInfo.make(health.max_hp * 0.05, HitInfo.KIND_AREA))
	check_eq(_row_ids(), [&"opt_2"], "95 % - all but whole (swap_from 0.9): the swap")
	health.apply_hit(HitInfo.make(health.max_hp * 0.2, HitInfo.KIND_AREA))
	check_eq(_row_ids(), [&"opt_1"], "75 % - his drink as before")
	health.heal(health.max_hp)
	var offered := [false]
	var on_offer := func(offer: Offer) -> void: offered[0] = offered[0] or offer.kind == SWAP_OFFER.KIND
	_director.offer_due.connect(on_offer)
	check(_director.services.events.choose_event(&"opt_2"), "the swap chosen")
	await frames(1)
	_director.offer_due.disconnect(on_offer)
	check(offered[0], "67.2 his swap offered (the overlay's list)")
	check(_director.services.purchases.swap_open(), "open in his room, no rest")
	var overlay := _scene.get(&"overlay") as RunOverlay
	check((overlay.screen(SWAP_OFFER.KIND) as UpgradeSwapScreen).choose(&"karepin"), "a card given up")
	var cards := _director.services.rewards.offered_upgrades()
	if not cards.is_empty():
		_director.services.rewards.take_upgrade(cards[0])
	await physics_frames(2)
	check_eq(_director.services.purchases.swaps_left(), 1, "67.2 his own - the run's rest swap untouched")
	check(not _director.services.purchases.swap_open(), "once")
	var events := _swap_events()
	check(events.size() == 1 and str(events[0].get("where", "")) == "moonshiner", "the record: where - the moonshiner")
	return true
