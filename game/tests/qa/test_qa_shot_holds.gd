## Acceptance, rules §8яяг.18 (a shot holds its enemy for the fists): the six chambers fired by the
## key in the played run. What the shot takes and how long it stuns, at levels 1 and 3; one body no oftener than once in
## 3 s, a passive's stun in the same count; a boss is slowed by 30 % for as long and never stunned; the card says the
## numbers that strike.
extends "res://tests/qa/qa_chamber.gd"

const LINES := preload("res://drum/module_lines.gd")
const SAID := preload("res://tests/stubs/said.gd")
const CHAMBERS: Array[StringName] = [&"rail", &"arson", &"wave", &"chain", &"lunge", &"harpoon"]
## §8яяг.18: the pause between two stuns of one body (s), a boss's share of her own pace.
const EVERY := 3.0
const SLOWED := 0.7
## Where the one stands whom the shot holds, off the hero: «Стриж» - by his landing, off the lane; «Гарпун» - beside the
## hero, another one being the hooked.
const WHERE: Dictionary[StringName, Vector3] = {
	&"rail": Vector3(4.0, 0.0, 0.0), &"arson": Vector3(5.0, 0.0, 0.0), &"wave": Vector3(2.5, 0.0, 0.0),
	&"chain": Vector3(4.0, 0.0, 0.0), &"lunge": Vector3(9.0, 0.0, 2.0), &"harpoon": Vector3(1.0, 0.0, 1.9),
}
const HOOKED := Vector3(6.0, 0.0, 0.0)
## The table: its first blow at level 1 (the lane's of «Стриж» is not his), the stun at levels 1 and 3 (s).
const BLOW_OF: Dictionary[StringName, float] = {&"rail": 26.0, &"arson": 20.0, &"wave": 22.5, &"chain": 22.5, &"lunge": 30.0}
const STUN: Dictionary[StringName, float] = {
	&"rail": 1.2, &"arson": 1.0, &"wave": 1.2, &"chain": 1.0, &"lunge": 1.0, &"harpoon": 0.8,
}
const STUN_L3: Dictionary[StringName, float] = {&"wave": 1.5, &"lunge": 1.3}
## A key's ticks and the frame a state is seen at.
const SEEN := 0.12


## Of the boss under a shot: seen stunned, her least share of her own pace.
var _stunned: bool = false
var _share: float = 1.0


func _raise(chamber: StringName, level: int) -> void:
	while drum.drum.level_of(chamber) < level:
		if not drum.drum.raise_level(chamber, level):
			break
	check_eq(drum.drum.level_of(chamber), level, "control: «%s» at %d" % [chamber, level])
	Events.drum_changed.emit()
	await physics_frames(2)


## The chamber's scene: its one to be held first, for «Гарпун» the hooked one after him.
func _scene(chamber: StringName, level: int = 1) -> Enemy:
	var at: Array[Vector3] = [WHERE[chamber]]
	if chamber == &"harpoon":
		at.append(HOOKED)
	await _anew(chamber, &"", 0, at)
	await _raise(chamber, level)
	await _charged()
	return _stood[0]


## All back at their places, the drum charged, the hero at his.
func _again(chamber: StringName) -> void:
	place_player(HERO)
	aim(Vector3.RIGHT)
	for index in _stood.size():
		_stood[index].clear_knockback()
		_stood[index].global_position = HERO + (WHERE[chamber] if index == 0 else HOOKED)
	await _charged()


## The seconds `is_so` lasts from its first frame within `wait` s; 0 - it never came.
func _lasts(is_so: Callable, wait: float = 1.2) -> float:
	var until := clock.now + wait
	while clock.now < until and not is_so.call():
		await physics_frames(1)
	var from := clock.now
	while is_so.call() and clock.now < from + 5.0:
		await physics_frames(1)
	return clock.now - from


func test_the_shot_s_blow_and_how_long_it_holds() -> bool:
	await _run(&"rail")
	for chamber in CHAMBERS:
		for level: int in [1, 3]:
			var held := await _scene(chamber, level)
			var from := enemy_hits.size()
			await _fire(0.0)
			var sec := await _lasts(held.is_stunned)
			check_near(sec, STUN_L3[chamber] if level == 3 and STUN_L3.has(chamber) else STUN[chamber], "«%s» level %d: stunned for (s)" % [chamber, level], SEEN)
			if level == 1 and BLOW_OF.has(chamber):
				var blow := _first(_blows(held, chamber, from))
				check_near(blow, BLOW_OF[chamber], "«%s»: its blow" % chamber, 0.51)
	await finish()
	return true


## «Стриж»'s landing and «Гарпун»'s splash leave them where they stood.
func test_those_near_stay_for_the_fists() -> bool:
	await _run(&"lunge")
	for chamber: StringName in [&"lunge", &"harpoon", &"arson"]:
		var held := await _scene(chamber)
		var spot := held.global_position
		await _fire(0.0)
		await _lasts(held.is_stunned)
		check(_lost(held) > 0.0, "control: «%s» struck him" % chamber)
		check(flat_distance(held.global_position, spot) < 0.35, "«%s»: he stands where he stood: %.2f m" % [chamber, flat_distance(held.global_position, spot)])
	await finish()
	return true


func test_no_second_stun_before_three_seconds() -> bool:
	await _run(&"rail")
	for chamber in CHAMBERS:
		var held := await _scene(chamber)
		await _fire(0.0)
		var sec := await _lasts(held.is_stunned)
		check(sec > 0.0, "control: «%s» stuns him" % chamber)
		var since := clock.now - sec
		await game_seconds(0.3)
		await _again(chamber)
		var from := enemy_hits.size()
		await _fire(0.0)
		check_eq(await _lasts(held.is_stunned, 0.8), 0.0, "«%s»: its second shot %.1f s after does not" % [chamber, clock.now - since - 0.8])
		check(clock.now - since < EVERY, "control: within the three seconds")
		check(not hits_on(held, from).is_empty(), "control: «%s» struck him again" % chamber)
		await game_seconds(maxf(since + EVERY + 0.1 - clock.now, 0.0))
		await _again(chamber)
		await _fire(0.0)
		check(await _lasts(held.is_stunned) > 0.0, "«%s»: after them it does" % chamber)
	await finish()
	return true


## «Наследство» on those the chain itself stunned a second ago: its damage, no stun; three seconds on - both.
func test_a_passive_waits_for_the_shot() -> bool:
	await _run(&"chain")
	for late: bool in [false, true]:
		await _anew(&"chain", &"chain_heir", 1, [Vector3(1.2, 0.0, 0.0), Vector3(3.2, 0.0, 0.0)])
		var heir := _stood[1]
		await _fire(0.0)
		check(await _lasts(heir.is_stunned) > 0.0, "control: the bolt stunned him")
		await game_seconds(2.2 if late else 0.2)
		place_player(HERO)
		_stood[0].clear_knockback()
		_stood[0].global_position = HERO + Vector3(1.2, 0.0, 0.0)
		heir.global_position = HERO + Vector3(3.2, 0.0, 0.0)
		_stood[0].slow(5.0, 0.5)
		_stood[0].health.hp = 1.0
		await physics_frames(2)
		var from := enemy_hits.size()
		await tap(&"punch")
		var sec := await _lasts(heir.is_stunned, BLOW)
		check_eq(_blows(heir, &"chain_heir", from).size(), 1, "control: the heir is struck")
		check_eq(sec > 0.0, late, "%s the three seconds" % ("after" if late else "within"))
	await finish()
	return true


func test_a_boss_is_slowed_and_never_stunned() -> bool:
	await _run(&"rail")
	for chamber in CHAMBERS:
		await _anew(chamber, &"", 0, [])
		var ahead: float = 6.0 if chamber == &"harpoon" else WHERE[chamber].x
		var boss := await _boss(ahead)
		await _charged()
		place_player(HERO)
		aim(Vector3.RIGHT)
		boss.global_position = HERO + Vector3(ahead, 0.0, 0.0)
		_stunned = false
		_share = 1.0
		await _fire(0.0)
		var slowed := func() -> bool:
			_stunned = _stunned or boss.is_stunned()
			if boss.is_slowed():
				_share = minf(_share, WorldTime.own_of(boss))
			elif is_equal_approx(_share, 1.0) and chamber in [&"arson", &"lunge"]:
				# She walks; the shot is still in the air.
				boss.global_position = HERO + Vector3(ahead, 0.0, 0.0)
			return boss.is_slowed()
		var sec: float = await _lasts(slowed)
		check(_lost(boss) > 0.0, "control: «%s» struck her" % chamber)
		check(not _stunned, "«%s»: she is never stunned" % chamber)
		check_near(_share, SLOWED, "«%s»: slowed by 30 %%" % chamber, 0.01)
		if chamber != &"harpoon":  # She is the hooked one: its own hold, not the splash's 0.8 s.
			check_near(sec, STUN[chamber], "«%s»: for as long as it stuns others (s)" % chamber, SEEN)
	await finish()
	return true


## The words of the table: the number on the card is the one that strikes. Index in the line's numbers -> what it says.
const CARDS: Dictionary[StringName, Dictionary] = {
	&"rail": {0: "26", 1: "1,2", 3: "2,5"}, &"wave": {0: "23", 1: "1,2"}, &"arson": {0: "20", 2: "13"},
	&"chain": {1: "23"}, &"lunge": {0: "30", 1: "30", 2: "1"},
}


func test_the_card_says_what_strikes() -> bool:
	await _run(&"rail")
	for chamber: StringName in CARDS:
		await _anew(chamber, &"", 0, [])
		var line := LINES.augment_line(chamber, 1, drum.drum)
		var said := SAID.numbers(line)
		for index: int in CARDS[chamber]:
			var number := str(CARDS[chamber][index])
			check(index < said.size() and said[index] == number, "«%s»: number %d is %s: «%s»" % [chamber, index + 1, number, line])
	for chamber in STUN_L3:
		var line := LINES.augment_line(chamber, 3, drum.drum)
		check(SAID.numbers(line).has(Strings.decimal(STUN_L3[chamber], 0.1)), "«%s» level 3: %s s: «%s»" % [chamber, STUN_L3[chamber], line])
	# The fire's: by the second, on one who stands in it.
	var burnt := await _scene(&"arson")
	await _fire(0.6)
	var before := _lost(burnt)
	await game_seconds(2.0)
	check_near((_lost(burnt) - before) / 2.0, 13.0, "«Керогаз»: the pool's damage a second", 0.9)
	burnt = await _scene(&"rail")
	await _fire(0.3)
	before = _lost(burnt)
	await game_seconds(2.0)
	check_near((_lost(burnt) - before) / 2.0, 2.5, "«Гиперболоид»: the burn's a second", 0.7)
	await finish()
	return true
