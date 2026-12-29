## Acceptance, rules §8яц.3 and §8яц.9 («Норма»): the foreman's competition - a lone elite would be too easy, and
## its prize is the upgrade alone, no augmentation besides.
## The foreman's event room of tier 2 through the director, his competition taken on his deals' screen, the drum's
## loop with its rewards on (an elite of the tier would drop an augmentation), the real punch key:
## - his man: health x3 over the elite's (546 on tier 2; the rule's text 420), a shield in front from the start - a punch from the front takes
##   nothing and the shield rings, from behind it breaks the shield and lands; the broken shield stands again 4 s on;
##   «ПЛАН N %» over him a step of +10 % every 1.5 s, 110 … 160 and no further;
## - the fight to his fall takes all his health (three times the elite's of before), the hero punching from his back;
## - won: the choice of an upgrade and +40 scrap, no augmentation on the floor, none counted; the event's record
##   carries fight_sec, hits, hero_damage, shield_broken.
## The code by name: RunDirector next_event, resident(), StoryDirector resident_talk(), choose via the overlay's
## EventChoiceScreen, get_augment_pickups(), run.augments_taken, rewards_on(), augment_due(); Shock (an Enemy,
## facing; its Label3D "Plan"); EliteShield "Shield" (is_intact()); Events.guard_broken.
extends "res://tests/qa/qa_base.gd"

const EVENT_OFFER := preload("res://run/director/event_offer.gd")

const EVENT_ROOM := {
	&"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0, &"event/meeting_talks": 1.0,
	&"player/max_hp": 100000.0,
}
## §8яц.3: his health x3 over the elite's; the rule's text says 420 (the elite's 140 x3), but on tier 2 an
## elite shock-worker has 70 x t2/enemy_hp 1.3 (§8с) x elite/hp_scale 2 = 182 - x3 = 546. The test holds
## the multiplier: 546.
const HEALTH := 546.0
const SHIELD_BACK := 4.0
const STEP_SEC := 1.5
const PLAN_CAP := 160
const SCRAP := 40
const PUNCH_EVERY := 0.3
## §8яц.3: a recorded fight from the hero's «да» to the win.
const TASK58_FIGHT := 4.8

var _broken: Array[float] = []


## §8яю.2: what tier 2's base (and its alarm, none on a new save) grows every enemy's health by.
static func _tier_growth() -> float:
	return preload("res://tests/stubs/tier_growth.gd").enemies_hp(2)


func _on_guard_broken(_enemy: Node, kind: StringName, _cause: StringName) -> void:
	if kind == Guards.SHIELD:
		_broken.append(clock.now)


func _done() -> void:
	await finish()
	if not MetaStore.path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## A run of tier `tier` in its event room with `event` (through the director, 8ш), as test_qa_again48.
func _in_the_event(event: StringName, tier: int, first_seed: int) -> Resident:
	MetaStore.path = qa_meta_path("foreman59")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	var knobs := EVENT_ROOM.duplicate()
	knobs[&"run/tiers"] = float(tier)
	knobs[&"run/start_tier"] = float(tier)
	MetaPerks.open_tier(tier)
	var found := first_seed
	for tried in range(first_seed, first_seed + 60):
		var plan := TierPlan.build(tried, tier)
		var has := false
		for index in plan.size():
			has = has or plan.type_of(index + 1) == Tiers.EVENT
		if has:
			found = tried
			break
	await start_main(found, knobs)
	no_hit_stop()
	await physics_frames(4)
	if director.on_stairs():
		RunSteps.answer_finds(director)
		director.basement_talk().exit_asked.emit()
		await room_built()
	var room := 0
	for index in director.plan().size():
		if director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	director.run.room = room
	director.next_event = event
	director.start_room()
	await physics_frames(3)
	var who := director.resident()
	if who != null:
		place_player(who.global_position + Vector3(0.0, 0.0, 1.4))
		await physics_frames(3)
	return who


## E by him and through his lines to his deals; the competition (opt_1) taken; E through his line till the fight.
func _to_the_competition() -> bool:
	await tap(&"interact")
	await physics_frames(2)
	for step in 40:
		if (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open() or _resident_talk() == null:
			break
		await physics_frames(6)
		if (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open():
			break
		await tap(&"interact")
		await physics_frames(2)
	if not (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open() or not (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).choose(&"opt_1"):
		return false
	for step in 60:
		if _resident_talk() == null or director.state == RunDirector.State.FIGHT:
			break
		await tap(&"interact")
		await physics_frames(3)
	var until := clock.now + 3.0
	while clock.now < until and director.state != RunDirector.State.FIGHT:
		await physics_frames(1)
	return director.state == RunDirector.State.FIGHT


func _rival() -> Shock:
	var until := clock.now + 4.0
	while clock.now < until:
		for enemy in waves.get_enemies():
			if enemy is Shock and (enemy as Shock).is_active():
				return enemy
		await physics_frames(1)
	return null


static func _shield(rival: Enemy) -> EliteShield:
	for holder: Node in [rival.visual, rival]:
		if holder != null and holder.get_node_or_null(^"Shield") is EliteShield:
			return holder.get_node(^"Shield")
	return null


## The hero `away` m off him along `side` (his facing: before him; its opposite: at his back), aimed at him.
func _by_him(rival: Shock, side: Vector3, away: float = 1.4) -> void:
	place_player(flat(rival.global_position) + flat(side).normalized() * away)
	aim_at(rival.global_position)


func test_his_man_in_the_norm_a_longer_fight_and_the_prize_alone() -> bool:
	var who := await _in_the_event(ResidentEvents.FOREMAN, 2, 5901)
	check(who != null, "control: the foreman")
	if who == null:
		await _done()
		return true
	var augments := director.run.augments_taken
	check(director.rewards_on() and director.augment_due(), "control: an elite of the tier would drop an augmentation here")
	var scrap := director.run.scrap
	check(await _to_the_competition(), "control: his competition's fight")
	var rival := await _rival()
	check(rival != null and rival.is_elite, "control: one elite shock-worker")
	if rival == null:
		await _done()
		return true
	_broken = []
	Events.guard_broken.connect(_on_guard_broken)
	var since := clock.now
	check_near(rival.health.max_hp, HEALTH * _tier_growth(), "§8яц.3 (x the tier's rungs, §8яю.2) his health x3 over a tier-2 elite's 182: 546 (R-98: the rule's text 420)", 0.5)
	var shield := _shield(rival)
	check(shield != null and shield.is_intact(), "§8яц.3 a shield in front from the start (always, not by elite/shield_share)")
	# A punch from the front: nothing, the shield rings.
	_by_him(rival, rival.facing)
	await physics_frames(1)
	var hp := rival.health.hp
	var rang: Array[StringName] = []
	var on_sfx := func(id: StringName, _at: Vector3) -> void: rang.append(id)
	Events.sfx.connect(on_sfx)
	await tap(&"punch")
	await physics_frames(8)
	Events.sfx.disconnect(on_sfx)
	check(not swings.is_empty(), "control: the punch swung")
	check_near(rival.health.hp, hp, "§8яц.3 (§8в.14) a punch from the front on his shield takes nothing", 0.01)
	check(shield != null and shield.is_intact() and rang.has(&"shield_block"), "§8яц.3 the shield stands and rings: %s" % [rang])
	# The fight from his back: every frame behind him, a punch every 0.3 s; «ПЛАН» read as it changes.
	var plans: Array = []
	var stood_again: Array[float] = []
	var was_intact := shield != null and shield.is_intact()
	var next_punch := clock.now
	var taken_from := enemy_hits.size()
	var until := clock.now + 60.0
	while clock.now < until and is_instance_valid(rival) and not rival.health.is_dead():
		_by_him(rival, -rival.facing)
		if clock.now >= next_punch:
			next_punch = clock.now + PUNCH_EVERY
			await tap(&"punch")
		else:
			await physics_frames(1)
		if not is_instance_valid(rival):
			break
		var label := rival.find_child("Plan", true, false) as Label3D
		if label != null and (plans.is_empty() or String(plans[-1][1]) != label.text):
			plans.append([clock.now, label.text])
		var intact := shield != null and is_instance_valid(shield) and shield.is_intact()
		if intact and not was_intact:
			stood_again.append(clock.now)
		was_intact = intact
	var fight := clock.now - since
	check(not is_instance_valid(rival) or rival.health.is_dead(), "control: his man down in 60 s")
	var taken := 0.0
	for n in range(taken_from, enemy_hits.size()):
		if enemy_hits[n]["enemy"] == rival or not is_instance_valid(enemy_hits[n]["enemy"]):
			taken += float(enemy_hits[n]["amount"])
	check(taken >= HEALTH - 0.5, "§8яц.3 the fight took his %.0f (%.0f), three times the elite's of before" % [HEALTH, taken])
	check(fight >= 2.0 * TASK58_FIGHT, "§8яц.3 the fight longer: %.1f s from his coming in (4.8 s in the author's task-58 record)" % fight)
	_check_shield(stood_again)
	_check_plan(plans)
	Events.guard_broken.disconnect(_on_guard_broken)
	await _check_the_prize(scrap, augments)
	print("NOTE §8яц.3 the fight %.1f s, %.0f taken, shield broken at %s, stood again at %s, plans %s" % [fight, taken, _broken.map(func(t: float) -> String: return "%.2f" % (t - since)), stood_again.map(func(t: float) -> String: return "%.2f" % (t - since)), plans.map(func(row: Array) -> String: return "%.2f %s" % [float(row[0]) - since, row[1]])])
	await _done()
	return true


## Every time the shield stood again: 4 s after the break before it.
func _check_shield(stood_again: Array[float]) -> void:
	check(not _broken.is_empty(), "§8яц.3 a punch from his back breaks the shield (Events.guard_broken)")
	check(not stood_again.is_empty(), "§8яц.3 the broken shield stands again in the fight")
	for at in stood_again:
		var last := -INF
		for t in _broken:
			if t < at:
				last = t
		check_near(at - last, SHIELD_BACK, "§8яц.3 the shield stands again 4 s after it broke", 3.0 * TICK)


## «ПЛАН N %» over him: 110, 120 … 160 one step every 1.5 s, then no more.
func _check_plan(plans: Array) -> void:
	var numbers: Array[int] = []
	for row: Array in plans:
		var digits := String(row[1]).to_int()
		numbers.append(digits)
	var want: Array[int] = []
	for n in range(numbers[0] if not numbers.is_empty() else 100, PLAN_CAP + 1, 10):
		want.append(n)
	check(not numbers.is_empty() and numbers[-1] == PLAN_CAP, "§8яц.3 «ПЛАН» up to 160 %% (+60 %%) and no further: %s" % [numbers])
	check(numbers == want, "§8яц.3 «ПЛАН» in steps of 10: %s" % [numbers])
	# The first row is when the line was first read, not a step.
	for n in range(2, plans.size()):
		check_near(float(plans[n][0]) - float(plans[n - 1][0]), STEP_SEC, "§8яц.3 a step of the plan every 1.5 s (%s)" % plans[n][1], 3.0 * TICK)


## Won: the choice of an upgrade, +40 scrap, no augmentation on the floor or counted; the event's record.
func _check_the_prize(scrap: int, augments: int) -> void:
	var until := clock.now + 6.0
	while clock.now < until and director.state == RunDirector.State.FIGHT:
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CHOOSE, "§8ш.3 won: the choice of an upgrade")
	check_eq(director.run.scrap - scrap, SCRAP, "§8ш.3 +40 scrap")
	check(director.get_augment_pickups().is_empty(), "§8яц.9 no augmentation off his man: %d on the floor" % director.get_augment_pickups().size())
	check_eq(director.run.augments_taken, augments, "§8яц.9 no elite's augmentation counted")
	var offered: Array = director.services.rewards.offered_upgrades()
	if not offered.is_empty():
		director.services.rewards.take_upgrade(offered[0])
	tree.paused = false
	await physics_frames(3)
	check(director.get_augment_pickups().is_empty(), "§8яц.9 none after the choice either")
	var won := ((main.get(&"run_log") as RunLog).snapshot().get("events", []) as Array).filter(func(event: Dictionary) -> bool: return event.get("type", "") == "resident" and event.get("choice", "") == "won")
	check_eq(won.size(), 1, "§8ш.4 the record: won")
	if not won.is_empty():
		for key: String in ["fight_sec", "hits", "hero_damage", "shield_broken"]:
			check((won[0] as Dictionary).has(key), "§8яц.3 the event's record has %s: %s" % [key, won[0]])
		check(int((won[0] as Dictionary).get("shield_broken", 0)) >= 1, "§8яц.3 the record: his shield broken %s times" % [(won[0] as Dictionary).get("shield_broken", "?")])


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
