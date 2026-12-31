## Rules §8ч, §8ч.6: the teacher's archive - the tier's notes without repeats, the real ones after
## breakthrough 2 by psychosis, a cleared fight room's note on the way out (two a run, none at the
## boss), read at once on pickup; a role's card at its first switching off; «Новая игра» wipes it.
extends TestCase

const SOURCE := &"test_archive21"
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D


func cleanup() -> void:
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Every tier: its own notes, each once till all of them are found, then they come again.
func test_the_next_note_the_tier_s_no_repeat_till_all() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for tier in range(1, Tiers.MOST + 1):
		var own := Archive.notes_of_tier(tier)
		var got: Array[int] = []
		for i in own.size():
			var note := Archive.next_note(tier, rng)
			check(own.has(note), "§8ч.1 tier %d's: %d" % [tier, note])
			check(not got.has(note), "§8ч.1 no repeat till all are found: %d" % note)
			got.append(note)
			Archive.find_note(note)
		check(own.has(Archive.next_note(tier, rng)), "all of tier %d's found: they come again" % tier)
	return true


## A note is one tier's (or a real one), with its title and its text; the count of all is the sum of them.
func test_a_note_is_one_tier_s_with_its_words() -> bool:
	var all: Array[int] = Archive.NOTES_REAL.duplicate()
	for tier in range(1, Tiers.MOST + 1):
		var own := Archive.notes_of_tier(tier)
		check(not own.is_empty(), "§8ч.1 tier %d has notes of its own" % tier)
		for note in own:
			check(not all.has(note), "§8ч.1 note %d of tier %d is nobody else's" % [note, tier])
			all.append(note)
	for note in all:
		check(Archive.note_title(note) != Archive.NOTE_TITLE % note, "§8ч.1 note %d has a title" % note)
		check(Archive.note_text(note) != Archive.NOTE_TEXT % note, "§8ч.1 note %d has a text" % note)
	check_eq(Archive.notes_total(), all.size(), "§8ч.3 the notebook's count: all of them, each once")
	return true


## §8ц.10: the note about a tier's boss is among the tier's, and half of the tier's found without it it is the next.
func test_the_note_about_the_boss_never_comes_last() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for tier in range(1, Tiers.MOST + 1):
		var of_boss := Tiers.def(tier).boss.note
		var own := Archive.notes_of_tier(tier)
		check(own.has(of_boss), "tier %d gives the note about its boss" % tier)
		var got := 0
		for note in own:
			if note != of_boss and got < ceili(own.size() / 2.0):
				Archive.find_note(note)
				got += 1
		for i in 20:
			check_eq(Archive.next_note(tier, rng), of_boss, "tier %d, half found: its boss's note next" % tier)
	return true


## A save of before the notes of tiers 3 and 4 (tier 2's were given there): what it found stays found and read, and
## the new ones come.
func test_an_old_save_gets_the_new_notes() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for note in TierDef.HOUSE_NOTES + TierDef.WORKS_NOTES:
		Archive.find_note(note)
		Archive.read_note(note)
	var found := Archive.notes_found()
	check_eq(Archive.unread(), 0, "nothing new in it")
	for tier: int in [3, 4]:
		var note := Archive.next_note(tier, rng)
		check(Archive.notes_of_tier(tier).has(note) and not found.has(note), "§8ч.1 tier %d gives one not found: %d" % [tier, note])
		Archive.find_note(note)
	check_eq(Archive.notes_found().slice(0, found.size()), found, "the old ones where they were")
	check_eq(Archive.unread(), 2, "§8ч.3 the two new ones unread")
	return true


func test_the_real_ones_after_breakthrough_two_by_psychosis() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	MetaStore.set_breakthroughs(1)
	var real := 0
	for i in 400:
		real += 1 if Archive.is_real(Archive.next_note(1, rng, false, 90.0)) else 0
	check_eq(real, 0, "§8ч.1 none real before breakthrough 2")
	MetaStore.set_breakthroughs(2)
	var calm := 0
	var mid := 0
	var mad := 0
	for i in 2000:
		calm += 1 if Archive.is_real(Archive.next_note(1, rng, false, 39.0)) else 0
		mid += 1 if Archive.is_real(Archive.next_note(1, rng, false, 55.0)) else 0
		mad += 1 if Archive.is_real(Archive.next_note(1, rng, false, 75.0)) else 0
	# §8ч.6: none under 40; as heavy as the tier's at 40-70; twice as heavy from 70.
	var own := float(Archive.notes_of_tier(1).size())
	var reals := float(Archive.NOTES_REAL.size())
	check_eq(calm, 0, "§8ч.6 under psychosis 40: no real one")
	check_near(mid / 2000.0, reals / (own + reals), "§8ч.6 at 40-70 the real ones weigh as the others", 0.05)
	check_near(mad / 2000.0, reals * 2.0 / (own + reals * 2.0), "§8ч.6 twice the weight at psychosis 70+", 0.05)
	MetaStore.set_breakthroughs(0)
	check(Archive.is_real(Archive.real_note(rng)), "§8ч.6 the stray thing's: a real one whatever the breakthroughs")
	return true


func test_a_card_at_the_first_switching_off_the_stranger_s_at_once() -> bool:
	check(Archive.cards_open().has(&"hero"), "§8ч.2 the stranger's card open from the first")
	check_eq(Archive.unread(), 0, "nothing new yet")
	var creep := (StubEnemy.make_scene(&"creep") as PackedScene).instantiate()
	add_node(creep)
	check_eq(Archive.open_for(creep), [&"creep"] as Array[StringName], "§8ч.2 the creep's card at its first switching off")
	check_eq(Archive.open_for(creep), [] as Array[StringName], "once")
	var elite := (StubEnemy.make_scene(&"shooter") as PackedScene).instantiate()
	elite.set(&"is_elite", true)
	add_node(elite)
	check_eq(Archive.open_for(elite), [&"shooter", &"elite"] as Array[StringName], "§8ч.2 an elite: its role's and the elite's")
	var phantom := (StubEnemy.make_scene(&"creep") as PackedScene).instantiate()
	phantom.set_meta(Phantom.META, true)
	add_node(phantom)
	check_eq(Archive.open_for(phantom), [&"phantom"] as Array[StringName], "§8ч.2 a phantom: the phantom's")
	check_eq(Archive.unread(), 4, "§8ч.3 new: the creep's, the shooter's, the elite's, the phantom's")
	Archive.read_card(&"elite")
	check_eq(Archive.unread(), 3, "read: no more new")
	return true


func test_new_game_wipes_the_archive() -> bool:
	Archive.find_note(3)
	Archive.open_card(&"brute")
	MetaStore.new_game()
	check(Archive.notes_found().is_empty(), "§8ч.4 «Новая игра»: no notes")
	check_eq(Archive.cards_open(), [&"hero"] as Array[StringName], "the stranger's card only")
	return true


## A director with stub enemies on tier 1's run.
func _run(seed: int) -> void:
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"notes/chance", 1.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new()
	stub.add_to_group(Groups.PLAYER)
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_director.begin(seed)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)


func _clear() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			var health := enemy.get_node_or_null(^"Health") as Health
			if health != null:
				health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


## Through the first open door (its kind) into the next room.
func _next_room() -> void:
	for door: Door in _arena.get_doors():
		door.entered.emit(door.kind)
		break
	await physics_frames(4)


func test_a_cleared_room_leaves_a_note_two_a_run_picked_up() -> bool:
	await _run(2109)
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	await _clear()
	check_eq(dropped.size(), 1, "§8ч.1 a cleared fight room leaves a note (notes/chance 1)")
	var notes := get_tree_nodes(Groups.NOTE_PICKUPS)
	check_eq(notes.size(), 1, "it lies there")
	if notes.is_empty():
		return true
	RunSteps.answer_finds(_director)
	var pickup := notes[0] as NotePickup
	# §8ч.6: on the way out - 2-3 m in from a door that opens, seen as it falls.
	var nearest := INF
	for door in _arena.get_doors():
		if door.is_open():
			nearest = minf(nearest, Flat.of(door.get_entry_point()).distance_to(Flat.of(pickup.global_position)))
	check(nearest >= 1.5 and nearest <= 3.7, "§8ч.6 2-3 m from the door out: %.2f m" % nearest)
	check(pickup.is_title_visible() and pickup.light_energy() > 1.5, "§8ч.6 as it falls: «ЗАПИСКА» over it, the flash")
	await seconds(2.1)
	check(not pickup.is_title_visible(), "§8ч.6 its title 2 s")
	check_near(pickup.light_energy(), NotePickup.LIGHT, "then its steady light")
	check(pickup.find_child("Light", true, false) is OmniLight3D and (pickup.find_child("Light", true, false) as OmniLight3D).omni_range >= 2.0, "§8ч.6 its light 2-2.5 m round")
	var banner := TaskBanner.new()
	add_node(banner)
	var picked: Array[int] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.kind == NOTE_OFFER.KIND:
			picked.append((offer as NOTE_OFFER).note))
	_player.global_position = pickup.global_position
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(2)
	check(Archive.notes_found().has(dropped[0]), "§8ч.1 picked up: in the archive")
	check(not is_instance_valid(pickup) or pickup.is_queued_for_deletion(), "gone from the floor")
	check_eq(picked, [dropped[0]] as Array[int], "48.6 the note's offer: its window opens at once")
	check(not banner.text().contains(Archive.note_title(dropped[0])), "48.6 no plate «Записка: <title>» besides it: «%s»" % banner.text())
	check(Archive.unread() >= 1, "§8ч.3 new in the notebook")
	# On through the rooms (notes/chance 1): the second note, then no more.
	for room in 5:
		await _next_room()
		await _clear()
	check_eq(dropped.size(), RunDirector.Services.TalksPart.NOTES_MAX, "§8ч.1 two a run at most: %s" % [dropped])
	return true


func test_the_stray_thing_s_touch_a_real_note_at_once() -> bool:
	await _run(2110)
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	_director.services.talks.drop_reality_note()
	await physics_frames(1)
	check(dropped.size() == 1 and Archive.is_real(dropped[0]), "§8ч.6 the stray thing touched: a real note at once: %s" % [dropped])
	var notes := get_tree_nodes(Groups.NOTE_PICKUPS)
	check_eq(notes.size(), 1, "it lies there")
	return true


func test_no_note_at_the_boss() -> bool:
	await _run(2111)
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	_director.services.rooms.enter_tier(1, true)
	await physics_frames(5)
	check_eq(_director.room_type(), Tiers.BOSS, "control: the boss's room")
	_director.end_room()
	await physics_frames(2)
	check(dropped.is_empty(), "§8ч.1 no note in the boss's room")
	return true


func get_tree_nodes(group: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(group)
