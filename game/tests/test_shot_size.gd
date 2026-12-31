extends TestCase
## The size of a shot (rules §8яяг.21): the shares of the chamber's level, its own passive, «Дальнобой» and an overclock
## add up, +module/size_most of the chamber's own metres at most, for every chamber alike; the card says the metres the
## shot has. On the game's defaults, the drum as the game rigs it.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const NOW_THEN := preload("res://run/now_then.gd")
## A chamber -> its wide passive and a knob of the chamber's it widens.
const WIDE: Dictionary[StringName, Array] = {
	&"arson": [&"arson_wide", &"mod/canister_radius"], &"wave": [&"wave_wide", &"module/wave/radius"],
	&"lunge": [&"lunge_wide", &"module/lunge/width"],
}

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	super.cleanup()


## Chamber `id` at `level` with its passive `wide` at `at`, overclocked or not.
func _hold(id: StringName, level: int, wide: StringName, at: int, overclocked: bool = false) -> void:
	_rig.hold(id, [wide], at)
	while _rig.rig.drum.drum.raise_level(id, level):
		pass
	if overclocked:
		_rig.rig.drum.drum.overclock(id)
	Events.drum_changed.emit()


## Knob `key` of a shot of `id` cast as the drum holds it.
func _cast(id: StringName, key: StringName) -> float:
	var out: Array[float] = []
	var read := func(shot: Shot) -> void: out.append(shot.tune(key, LEVELS.default_of(key)))
	_rig.rig.effects.shot_begun.connect(read, CONNECT_ONE_SHOT)
	_rig.rig.drum.casting_overclocked = _rig.rig.drum.drum.is_overclocked(id)
	_rig.fire(id)
	_rig.rig.drum.casting_overclocked = false
	return out[0]


func test_everything_together_stays_under_the_cap() -> bool:
	_rig = Rig.new(self, &"arson", [])
	await physics_frames(2)
	Upgrades.apply({&"long_range": 3})
	for id in WIDE:
		var key: StringName = WIDE[id][1]
		var wider: StringName = WIDE[id][0]
		_hold(id, 3, wider, 3, true)
		var own := LEVELS.default_of(key)
		check_near(_cast(id, key), own * (1.0 + LEVELS.tuned(&"module/size_most")), "`%s` with all four: the cap" % id)
		check(id != &"arson" or _cast(id, key) < 2.81, "a pool of «Керогаз» no wider than 2.8 m")
	return true


func test_two_shares_add_up() -> bool:
	_rig = Rig.new(self, &"arson", [])
	await physics_frames(2)
	Upgrades.apply({&"long_range": 1})
	var far := LEVELS.sizes().far - 1.0
	check(far > 0.0, "control: the card lengthens")
	for id in WIDE:
		var key: StringName = WIDE[id][1]
		var wider: StringName = WIDE[id][0]
		_hold(id, 1, wider, 1)
		var more: float = PassiveEffect.of(wider).tuning[StringName("%s/more" % wider)]
		check_near(_cast(id, key), LEVELS.default_of(key) * (1.0 + more + far), "`%s`: %.2f and %.2f more, not one on the other" % [id, more, far])
	return true


## «Стриж»'s flight grows as any chamber's metres, by the card and an overclock together, under the same cap.
func test_the_flight_grows_as_the_other_metres() -> bool:
	const SOURCE := &"test_shot_size"
	_rig = Rig.new(self, &"lunge", [])
	await physics_frames(2)
	Upgrades.apply({&"long_range": 3})
	var lane := LEVELS.default_of(&"module/lunge/lane")
	var far := LEVELS.sizes().far - 1.0
	check_near(_cast(&"lunge", &"module/lunge/lane"), lane * (1.0 + far), "«Дальнобой» alone")
	_hold(&"lunge", 1, &"lunge_bleed", 1, true)
	var hot := Tuning.f(&"overclock/area", 1.0) - 1.0
	check_near(_cast(&"lunge", &"module/lunge/lane"), lane * (1.0 + far + hot), "overclocked: the two add up")
	Tuning.add_modifier(SOURCE, &"module/reach_scale", Tuning.Op.ADD, 1.0)
	check_near(_cast(&"lunge", &"module/lunge/lane"), lane * (1.0 + LEVELS.tuned(&"module/size_most")), "more yet: the cap")
	Tuning.remove_modifiers(SOURCE)
	return true


## «Разлив» on its card: what the pool is and what it comes to; at the cap it promises nothing.
func test_the_card_says_the_shot_s_metres() -> bool:
	const SOURCE := &"test_shot_size"
	_rig = Rig.new(self, &"arson", [])
	await physics_frames(2)
	var drum := _rig.rig.drum.drum
	_rig.hold(&"arson", [Drum.EMPTY])
	check(_said(drum).ends_with("1,6 → 2,2 м"), "a new one: %s" % _said(drum))
	_hold(&"arson", 1, &"arson_wide", 1)
	check(_said(drum).ends_with("2,2 → 2,3 м"), "a rise: %s" % _said(drum))
	Tuning.add_modifier(SOURCE, &"arson_wide/more_l2", Tuning.Op.SET, 0.3625)
	check(_said(drum).ends_with("2,16 → 2,18 м"), "two that read alike by the tenths: finer - %s" % _said(drum))
	Tuning.remove_modifiers(SOURCE)
	_rig.run.upgrades = {&"long_range": 3}
	Upgrades.apply(_rig.run.upgrades)
	_hold(&"arson", 1, &"arson_wide", 2, true)
	check_near(_cast(&"arson", &"mod/canister_radius"), 2.8, "control: at the cap already")
	check(_said(drum).contains("2,8 м") and not _said(drum).contains(Strings.ARROW), "no more to give: %s" % _said(drum))
	return true


## The line under the card «Разлив» of a choice of `drum`.
func _said(drum: Drum) -> String:
	return NOW_THEN.module(&"arson_wide", _rig.run, drum)


## Nothing moves how far «Разрядник»'s current goes from the hero.
func test_what_no_card_lengthens() -> bool:
	_rig = Rig.new(self, &"chain", [])
	await physics_frames(2)
	Upgrades.apply({&"long_range": 3})
	_hold(&"chain", 1, &"chain_more", 1, true)
	check_near(_cast(&"chain", &"module/chain/limit"), LEVELS.default_of(&"module/chain/limit"), "the current's limit stands")
	return true
