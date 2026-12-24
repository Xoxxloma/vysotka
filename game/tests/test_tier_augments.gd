## The augmentations of a tier (task 8, rules §8б.7-9, §8б.17, §8б.21): the
## container of the first two elites, E after the fight, the choice of three
## (an active and a passive one at least, «Эффект Неверова» only with an
## overclocked chamber or this choice giving one, §8яу.19), the chamber on the drum's circle, a replaced one
## and «В ЛОМ» for scrap, a container left behind not spent; the module bought
## before the climb on the same circle. The director with stand-in enemies, as
## test_tier_upgrades has it.
extends TestCase

const SOURCE := &"test_tier_augments"
const LINES := preload("res://drum/module_lines.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_tier_augments_meta.cfg"
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D
var _drum: DrumController
var _offers: Array = []
var _taken: Array = []
var _captions: Array[String] = []


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _build() -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"aug/per_tier", Tuning.Op.SET, 2.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	_player.add_child(health)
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
	_taken = []
	_captions = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			_offers.append(offer.options()))
	_director.augment_taken.connect(func(id: StringName, offered: Array[StringName], chamber: int, replaced: StringName) -> void:
		_taken.append([id, offered, chamber, replaced]))
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	_director.begin(8008)
	await physics_frames(3)


func _enter(type: StringName) -> void:
	var plan := _director.plan()
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.start_room()
	await physics_frames(3)


## Kills the enemies of the room (`only_elite`: the elite alone).
func _kill(only_elite: bool = false) -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		var killed := false
		for enemy in _waves.get_enemies():
			var elite: Variant = enemy.get(&"is_elite")
			if only_elite and not (elite is bool and elite):
				continue
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
			killed = true
		if only_elite and killed:
			await physics_frames(2)
			return
		await physics_frames(2)


func _open(index: int = 0) -> void:
	var pickups := _director.get_augment_pickups()
	if index < pickups.size():
		pickups[index].taken.emit(pickups[index])
	await physics_frames(1)


func test_the_first_elite_drops_a_container_opened_after_the_fight() -> bool:
	await _build()
	await _enter(Tiers.ELITE)
	await _kill(true)
	check_eq(_director.get_augment_pickups().size(), 1, "§8б.7 the elite's container")
	check(_director.get_pickups().is_empty(), "no module of §8а.10")
	if _director.state == RunDirector.State.FIGHT:
		await _open()
		check(_captions.has(Strings.of(RunDirector.Services.RewardsPart.CAPTION_AUGMENT_AFTER_FIGHT)), "§8б.7 (e054673) «Аугментация — после боя»")
		check_eq(_director.state, RunDirector.State.FIGHT, "nothing opens in the fight")
		check_eq(_director.run.augments_taken, 0, "not spent")
	await _kill()
	check_eq(_director.state, RunDirector.State.CLEARED, "control: cleared")
	await _open()
	check_eq(_director.state, RunDirector.State.CHOOSE, "§8б.7 E in the cleared room: the choice")
	check(tree.paused, "the game stands still")
	check_eq(_director.run.augments_taken, 1, "§8б.7 one of the tier's spent")
	var ids: Array[StringName] = _director.services.rewards.offered_augments()
	check_eq(ids.size(), 3, "§8б.8 three")
	var actives := 0
	var passives := 0
	for id in ids:
		check(not _drum.drum.module_ids().has(id), "§8б.8 `%s` not in the drum" % id)
		check_eq(ids.count(id), 1, "different")
		actives += 1 if ModuleDb.augment_actives().has(id) else 0
		passives += 1 if ModuleDb.is_passive(id) else 0
	check(actives >= 1 and passives >= 1, "§8б.8 an active and a passive one at least: %s" % [ids])
	# Only into an empty chamber while there is one.
	var allowed := _director.services.rewards.augment_chambers(ids[0])
	check_eq(allowed, [1, 2, 3, 4, 5] as Array[int], "§8б.9 the empty ones only")
	check(not _director.services.rewards.take_augment(ids[0], 0), "not over the wave")
	check(_director.services.rewards.take_augment(ids[0], 3), "into chamber 4")
	check_eq(_drum.drum.module_at(3), ids[0], "§8б.9 it is there at once")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room goes on")
	check(not tree.paused, "the game goes on")
	check(_director.get_augment_pickups().is_empty(), "the container is gone")
	check_eq(_taken.size(), 1, "augment_taken")
	if not _taken.is_empty():
		check_eq(_taken[0][2], 3, "with its chamber")
		check_eq(_taken[0][3], ModuleDb.NONE, "nothing replaced")
	return true


func test_a_full_drum_replaces_for_scrap_and_into_scrap_for_all_three() -> bool:
	await _build()
	for chamber: int in [1, 2, 3, 4, 5]:
		_drum.install(chamber, [&"lunge", &"stun", &"chain", &"kinetic", &"screen"][chamber - 1])
	check(not _drum.drum.has_empty(), "control: full")
	await _enter(Tiers.ELITE)
	await _kill()
	var scrap := _director.run.scrap
	await _open()
	var ids: Array[StringName] = _director.services.rewards.offered_augments()
	var allowed := _director.services.rewards.augment_chambers(ids[0])
	check_eq(allowed, [0, 1, 2, 3, 4, 5] as Array[int], "§8б.9 any (§8яу.1: six, no cursed one)")
	check(_director.services.rewards.take_augment(ids[0], 2), "into chamber 3, over the stun")
	check_eq(_director.run.scrap - scrap, roundi(TierRewards.tuned(&"reward/module_scrap")), "§8б.9 the replaced one: scrap +5")
	if not _taken.is_empty():
		check_eq(_taken[0][3], &"stun", "it was the stun")
	# The second elite: «В ЛОМ».
	_director.run.augments_taken = 1
	await _enter(Tiers.ELITE)
	await _kill()
	scrap = _director.run.scrap
	var before := _drum.drum.module_ids()
	await _open()
	check(_director.services.rewards.scrap_augments(), "«В ЛОМ»")
	check_eq(_director.run.scrap - scrap, roundi(TierRewards.tuned(&"reward/module_scrap")), "§8б.9 +5 for all three")
	check_eq(_drum.drum.module_ids(), before, "nothing put in")
	check_eq(_director.run.augments_taken, 2, "§8б.7 «В ЛОМ» spends one too")
	check_eq(_taken.back()[0], &"", "logged as none taken")
	return true


## Rules §8яу.5 (task 50): an elite's choice - each card overclocked by the tier's
## chance (pinned to 1 and to 0 here), the director says which (offered_overclocked);
## taken, it goes into its chamber overclocked; a plain one plain.
func test_an_elite_s_cards_overclocked_by_the_chance() -> bool:
	await _build()
	Tuning.add_modifier(SOURCE, &"aug/overclock_t1", Tuning.Op.SET, 1.0)
	await _enter(Tiers.ELITE)
	await _kill()
	await _open()
	var ids: Array[StringName] = _director.services.rewards.offered_augments()
	var hot: Array[StringName] = _director.offered_overclocked()
	# Task 64.5 (§8яу.4а): a passive card never - every firing one.
	var drawn := ids.filter(func(id: StringName) -> bool: return not ModuleDb.always_overclocked(id) and not ModuleDb.is_passive(id))
	check_eq(hot.size(), drawn.size(), "§8яу.5 at chance 1 every firing card overclocked: %s / %s" % [hot, ids])
	check(hot.all(func(id: StringName) -> bool: return not ModuleDb.is_passive(id)), "§8яу.4а no passive card overclocked: %s" % [hot])
	if not hot.is_empty():
		check(_director.services.rewards.take_augment(hot[0], 1), "control: taken into chamber 2")
		check(_drum.drum.is_overclocked(hot[0]), "§8яу.2 it is there overclocked")
	check(_director.offered_overclocked().is_empty(), "the choice over: none on offer")
	Tuning.add_modifier(SOURCE, &"aug/overclock_t1", Tuning.Op.SET, 0.0)
	_director.run.augments_taken = 0
	await _enter(Tiers.ELITE)
	await _kill()
	await _open()
	check(_director.offered_overclocked().is_empty(), "§8яу.5 at chance 0 none")
	ids = _director.services.rewards.offered_augments()
	var plain := ids.filter(func(id: StringName) -> bool: return not ModuleDb.always_overclocked(id))
	if not plain.is_empty():
		check(_director.services.rewards.take_augment(plain[0], 2), "control: taken into chamber 3")
		check(not _drum.drum.is_overclocked(plain[0]), "§8яу.2 a plain one plain")
	return true


func test_a_container_left_behind_is_gone_and_not_spent() -> bool:
	await _build()
	await _enter(Tiers.ELITE)
	await _kill()
	check_eq(_director.get_augment_pickups().size(), 1, "control: it lies there")
	await _enter(Tiers.FIGHT)
	check(_director.get_augment_pickups().is_empty(), "§8б.7 gone with the room")
	check_eq(_director.run.augments_taken, 0, "§8б.7 (33613db) not spent: the next elite gives it")
	check(_director.augment_due(), "still due")
	return true


## Rules §8яу.19 (task 50): «Эффект Неверова» is offered only when the drum holds
## an overclocked chamber («Синтез» is one) or this choice gives one.
func test_neverov_s_break_only_with_an_overclocked_chamber() -> bool:
	var drum := Drum.new()
	drum.setup_augments([&"wave", LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY] as Array[StringName])
	drum.install(1, &"chain")
	var seen := {"plain": false, "chance": false, "held": false, "synth": false}
	var gave := true
	for seed_value in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		seen["plain"] = seen["plain"] or Augments.draw_offer(drum, rng).has(&"neverov_break")
		rng.seed = seed_value
		var hot: Array[StringName] = []
		var offer := Augments.draw_offer(drum, rng, 3, [], &"", 1, 0.35, hot)
		if offer.has(&"neverov_break"):
			seen["chance"] = true
			gave = gave and (not hot.is_empty() or offer.any(func(id: StringName) -> bool: return ModuleDb.always_overclocked(id)))
	check(not seen["plain"], "§8яу.19 no overclocked chamber, none to come: never")
	check(seen["chance"], "§8яу.19 a choice that may give one: offered")
	check(gave, "§8яу.19 offered only with a card of it overclocked, «Синтез» or «Белый шум»")
	drum.overclock(&"chain")
	for seed_value in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		seen["held"] = seen["held"] or Augments.draw_offer(drum, rng).has(&"neverov_break")
	check(seen["held"], "§8яу.19 an overclocked chamber in the drum: offered")
	var synth := Drum.new()
	synth.setup_augments([&"wave", LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY] as Array[StringName])
	synth.install(1, &"heartburst")
	for seed_value in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		seen["synth"] = seen["synth"] or Augments.draw_offer(synth, rng).has(&"neverov_break")
	check(seen["synth"], "§8яу.19 «Синтез» in the drum (overclocked always): offered")
	# Pools dry: whatever is left.
	var full := Drum.new()
	full.setup_augments([&"wave", LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY] as Array[StringName])
	var rng := RandomNumberGenerator.new()
	var offer := Augments.draw_offer(full, rng)
	check_eq(offer.size(), 3, "three")
	return true


## Rules §8б.21, §8б.9 through the overlay: the cards of the augmentations,
## «В ЛОМ» under them; a card - its chamber on the circle; Esc back to the cards.
func test_the_cards_then_the_circle() -> bool:
	await _build()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_director(_director)
	overlay.bind_drum(_drum)
	await _enter(Tiers.ELITE)
	await _kill()
	await _open()
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "§8б.21 the cards")
	# The lead: nothing of the world reads as a part of the screen.
	var title := _director.get_augment_pickups()[0].get_node(^"Title") as Label3D if not _director.get_augment_pickups().is_empty() else null
	overlay._process(0.0)
	check(overlay.is_world_muted() and not overlay.hud.shot_caption.visible, "the frozen caption hidden")
	check(title == null or not title.visible, "the words in the air hidden")
	var shown := (overlay.screen(&"cards") as CardChoiceScreen).cards()
	check_eq(shown.size(), 3, "three cards")
	for card in shown:
		var passive := ModuleDb.is_passive(card["id"])
		check_eq(card["kind"], CardKind.PASSIVE if passive else CardKind.ACTIVE, "§8б.21 `%s` framed by its kind" % card["id"])
		# §8яь.8: the catalog's words with the numbers of the level the card brings (a trophy none).
		var level := int(card.get("level", 0))
		check(ModuleDb.is_trophy(card["id"]) or level >= 1, "§8яь.8 `%s` says its level" % card["id"])
		check_eq(card["line"], LINES.augment_line(card["id"], level), "§8б.21 (Q-22), §8яь.8 `%s`: the catalog's line at ур. %d" % [card["id"], level])
	check((overlay.screen(&"cards") as CardChoiceScreen).extra_button().visible and (overlay.screen(&"cards") as CardChoiceScreen).extra_button().text.contains("В ЛОМ"), "§8б.9 «В ЛОМ»")
	(overlay.screen(&"cards") as CardChoiceScreen).choose(0)
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "§8б.21 a card: straight to the circle")
	check_eq((overlay.screen(&"chamber") as ChamberChoiceScreen).allowed(), [1, 2, 3, 4, 5] as Array[int], "§8б.9 the empty ones")
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).go_back(), "Esc")
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open() and _director.state == RunDirector.State.CHOOSE, "back to the same cards")
	(overlay.screen(&"cards") as CardChoiceScreen).choose(1)
	var id := (overlay.screen(&"chamber") as ChamberChoiceScreen).augment()
	check(not (overlay.screen(&"chamber") as ChamberChoiceScreen).choose(0), "not the wave's")
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).choose(2), "chamber 3")
	check_eq(_drum.drum.module_at(2), id, "put in")
	check(not (overlay.screen(&"cards") as CardChoiceScreen).is_open() and not (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "both closed")
	overlay._process(0.0)
	check(not overlay.is_world_muted() and overlay.hud.shot_caption.visible, "the world's words back")
	return true


## Rules §8б.17: the module bought before the climb goes into a chamber on the circle.
func test_the_module_before_the_climb_on_the_circle() -> bool:
	await _build()
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind_director(_director)
	overlay.bind_drum(_drum)
	_director.run.carried = [&"stun"] as Array[StringName]
	_director.services.purchases.offer_install(RunDirector.State.CLEARED)
	check_eq(_director.state, RunDirector.State.INSTALL, "control: the install")
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "§8б.17 the circle")
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).get_text().contains("Куда поставить «Помеха»"), "the lead: «Куда поставить «Имя»»")
	check(not (overlay.screen(&"chamber") as ChamberChoiceScreen).go_back(), "no way back")
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).choose(1), "chamber 2")
	check_eq(_drum.drum.module_at(1), &"stun", "§8б.17 put in")
	return true


## Rules §8б.24: the log of the tier - each choice of an augmentation (offered,
## taken, chamber, replaced, the screen's seconds, the room), the active and
## passive chambers as the tier ends, misfires of a passive chamber, Q and R
## that took the hammer off a passive one, Q off the cursed one. And the pause's
## line of the augmentations (§8б.22).
func test_the_log_and_the_pause_of_the_augmentations() -> bool:
	await _build()
	var log := RunLog.new()
	add_node(log)
	log.setup(_director, _drum, _player, _waves)
	_director.begin(8008)
	await physics_frames(3)
	await _enter(Tiers.ELITE)
	await _kill()
	await _open()
	var ids: Array[StringName] = _director.services.rewards.offered_augments()
	var passive := ids[0]
	for id in ids:
		if ModuleDb.is_passive(id):
			passive = id
	_director.services.rewards.take_augment(passive, 1)
	var choices: Array = log.tier_snapshot()["choices"]
	var item: Dictionary = choices.back() if not choices.is_empty() else {}
	check_eq(item.get("kind"), "augment", "§8б.24 an augmentation's choice")
	check_eq(item.get("taken"), String(passive), "what was taken")
	check_eq(item.get("chamber"), 2, "into chamber 2")
	check_eq(item.get("replaced"), "", "over nothing")
	check(float(item.get("screen_sec", -1.0)) >= 0.0, "the screen's seconds")
	check_eq((item.get("offered", []) as Array).size(), 3, "the three offered")
	check(int(item.get("room", 0)) > 0, "the room")
	check_eq(log.tier_snapshot()["chambers"], {"active": 1, "passive": 1}, "§8б.24 the chambers as the tier ends")
	var pause_text := _director.taken_text()
	var def := ModuleDb.get_def(passive)
	check(pause_text.contains("Аугментации: «Импульс Гарина» · «%s» (пассивная)" % def.title), "§8б.22 the pause's line: %s" % pause_text)
	# «В ЛОМ» logged as scrap.
	_director.run.augments_taken = 1
	await _enter(Tiers.ELITE)
	await _kill()
	await _open()
	_director.services.rewards.scrap_augments()
	choices = log.tier_snapshot()["choices"]
	check_eq((choices.back() as Dictionary).get("taken"), "scrap", "§8б.24 «В ЛОМ»: scrap")
	# The drum's events of a room: a passive misfire.
	await _enter(Tiers.FIGHT)
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MISFIRE, "module": passive, "chamber": 1, "misfire_reason": Drum.REASON_PASSIVE}))
	var raw: Dictionary = log.room_now
	var record: Dictionary = log.room_record(false)
	check_eq(int(record.get("passive_misfires", -1)), 1, "§8б.24 the room's record has `passive_misfires`")
	check_eq(int(raw.get("passive_misfires", -1)), 1, "§8б.24 a passive misfire")
	check_eq(RunLog.misfire_reason(Contracts.shot({"outcome": Drum.OUT_MISFIRE, "module": passive, "chamber": 1, "misfire_reason": "passive"})), "passive", "the reason «passive»")
	return true
