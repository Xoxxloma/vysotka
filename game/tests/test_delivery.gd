## The Delivery Man's urgent delivery (rules §8ш.10): the enemies of the next three fights run faster, then the hero does
## till the run's end - what counts as a fight, what speeds up and what does not, the reward once.
extends "res://tests/resident_case.gd"

const SPEED := &"player/speed"
const TEST := &"test_delivery"


func cleanup() -> void:
	Tuning.remove_modifiers(TEST)
	super()


func _speed() -> float:
	return Tuning.f(SPEED, Knob.default_of(SPEED))


func _gain() -> float:
	return Knob.default_of(&"event/delivery_man/run")


func _rush() -> float:
	return 1.0 + Knob.default_of(&"event/delivery_man/enemy_run")


func _line() -> String:
	return _scene.overlay.hud.get_room_text()


## An enemy of the fight under way, no boss of it.
func _foe() -> Enemy:
	for i in 120:
		for node in _director.ctx.waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and not enemy.has_trait(Traits.BOSS_BODY) and not enemy.in_aura():
				return enemy
		await physics_frames(2)
	return null


## Three fights, an elite's among them, a rest between them no fight: his row says the numbers, the room's line the
## count; the third over, the hero runs faster, once.
func test_three_fights_and_he_runs_faster() -> bool:
	await _meet(&"delivery_man", 119901)
	var before := _speed()
	var fights := roundi(Knob.default_of(&"event/delivery_man/rooms"))
	check(_open(), "open")
	var words: String = _row()["text"]
	for number: int in [fights, roundi(100.0 * (_rush() - 1.0)), roundi(100.0 * _gain())]:
		check(words.contains(str(number)), "«%s» says %d" % [words, number])
	var health := _health().hp
	_take()
	check_near(_health().hp, health, "no health for it")
	check(_line().contains("ещё 3 боя"), "the count on the room's line at once: «%s»" % _line())
	check_near(_speed(), before, "the hero as he was")
	var plan := _director.plan()
	var his := _director.run.room
	plan.rooms[his]["type"] = Tiers.ELITE
	plan.rooms[his + 1]["type"] = Tiers.REST
	for left: int in [3, 2, 1]:
		if left < 3:
			_director.run.room = his + 1
			plan.rooms[his + 2]["type"] = Tiers.FIGHT if left == 2 else Tiers.HORDE
		await _next_fight()
		check(_line().contains("ещё %d бо" % left), "%d to come: «%s»" % [left, _line()])
		var foe := await _foe()
		check(foe != null, "control: an enemy")
		if foe != null:
			check_near(foe.pace(), _rush(), "%s runs faster" % foe.role, 0.001)
		_told.clear()
		await _win()
		if left == 3:
			_director.run.room += 1
			check_eq(_director.room_type(), Tiers.REST, "control: a rest")
			_director.enter_room(false)
			await physics_frames(3)
			check_eq(_director.run.rush_fights, 2, "a rest is no fight")
	check_near(_speed(), before * (1.0 + _gain()), "three fights over: he runs faster")
	check(_told.any(func(deal: EventDeal) -> bool: return deal.choice == ResidentDeal.PAID and is_equal_approx(deal.speed, _gain())), "told")
	check(not _line().contains("доставка"), "the count gone: «%s»" % _line())
	return true


## Past the third: the enemies as ever, no second reward; it is a factor over «Тяга Кораблева»'s and «Привод»'s.
func test_the_reward_comes_once() -> bool:
	await _meet(&"delivery_man", 119901)
	var before := _speed()
	_take()
	_director.run.rush_fights = 1
	await _next_fight()
	var captions: Array[String] = []
	var hear := func(text: String, _kind: StringName) -> void: captions.append(text)
	Events.caption_requested.connect(hear)
	await _win()
	await seconds(Events.CAPTION_SEC + 0.3)
	Events.caption_requested.disconnect(hear)
	check(not captions.is_empty() and captions[-1].begins_with("ДОСТАВЛЕНО"), "said after the room's own words: %s" % [captions])
	_director.run.room = _director.run.room - 1
	await _next_fight()
	var foe := await _foe()
	check(foe != null and is_equal_approx(foe.pace(), 1.0), "the next fight's enemies as ever")
	await _win()
	check_near(_speed(), before * (1.0 + _gain()), "once")
	Tuning.add_modifier(TEST, SPEED, Tuning.Op.MUL, 1.12)
	check_near(_speed(), before * (1.0 + _gain()) * 1.12, "a factor over the others")
	await _leave_tier()
	Tuning.remove_modifiers(TEST)
	check_near(_speed(), before * (1.0 + _gain()), "the tier over: he keeps it")
	check(_director.quit_run(), "control: the run left")
	check_near(_speed(), Knob.default_of(SPEED), "the run over: gone")
	return true


## The rush, the healer's aura and the ladder's step do not multiply: the larger is taken; the water slows it, and the
## blow is as long as ever.
func test_the_rush_does_not_multiply() -> bool:
	await _meet(&"delivery_man", 119901)
	_take()
	await _next_fight()
	var foe := await _foe()
	check(foe != null, "control: an enemy")
	if foe == null:
		return true
	Tuning.add_modifier(TEST, &"enemy/haste_scale", Tuning.Op.MUL, 1.15)
	check_near(foe.pace(), _rush(), "over the ladder's step: the rush alone", 0.001)
	foe.touch_aura(0.25, 0.0)
	check_near(foe.pace(), 1.25 * 1.15, "the aura with the step is more: as without the rush", 0.001)
	foe.floor_pace = 0.8
	check_near(foe.pace(), 1.25 * 1.15 * 0.8, "the water slows over it", 0.001)
	return true


## The boss's fight is one of the three: the boss no faster, those he calls are; the count goes on past the tier.
func test_the_boss_s_fight_counts() -> bool:
	await _meet(&"delivery_man", 119901)
	var before := _speed()
	_take()
	_director.run.rush_fights = 2
	_director.run.room = _director.plan().size()
	_director.enter_room(true)
	await RunSteps.room_built(_director)
	await RunSteps.past_the_entrance(_director)
	check_eq(_director.room_type(), Tiers.BOSS, "control: the boss's room")
	var bosses := _director.ctx.waves.get_enemies().filter(func(node: Node) -> bool: return node is Enemy and (node as Enemy).has_trait(Traits.BOSS_BODY))
	check(not bosses.is_empty(), "control: the boss stands")
	check_near(Tuning.f(&"enemy/rush_scale", 1.0), _rush(), "his called ones run faster")
	for boss: Enemy in bosses:
		check_near(boss.pace(), 1.0, "the boss as ever", 0.001)
	_director.services.bosses.win_tier()
	await physics_frames(3)
	check_eq(_director.run.rush_fights, 1, "his fight counted")
	await _leave_tier()
	check_eq(_director.run.rush_fights, 1, "the count goes to the next tier")
	check_near(Tuning.f(&"enemy/rush_scale", 1.0), _rush(), "and the rush")
	check_near(_speed(), before, "nothing yet")
	await _next_fight()
	await _win()
	check_near(_speed(), before * (1.0 + _gain()), "the third over there")
	return true
