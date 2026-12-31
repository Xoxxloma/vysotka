## A short fight that lets the words of a build (BuildWords) happen, and how much of each did as BuildFacts tells it - what
## the things that take a word hear. A shot, the deeds a thing takes, each into two rings of dummies between the room's
## walls, the fists on one of them after each.
extends RefCounted

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const FUSED := preload("res://enemies/fused.tscn")
const CRITS := &"test_word_fight"
## The room's walls, ahead and on the sides, stand this far from its middle, the rings of enemies before them.
const HALF := 4.5
const RINGS: Array[float] = [2.0, 3.7]
const AROUND := 8
## How near the hero comes to one to strike him.
const REACH := 1.1
const SWINGS := 3
## From here a dash ends before the one ahead.
const RUN_UP := 3.0
## One alone stands this far from the wall, each time FARTHER, and this far ahead of a dash's end: the dash's strike gets him,
## a blast where it ended does not.
const NEAREST := 2.4
const FARTHER := 0.4
const TIMES := 10
const PAST_DASH := 2.9
## A shot from this far aside, one more this far from there on towards the side wall: what a shot leaves on the floor throws
## him off to it as it ends, this long after.
const ASIDE := 2.0
const BY_THE_WALL := Vector3(3.3, 0.0, -3.9)
const BURNT_OUT := 6.0
## The psychosis the cards of an overclocked drum live by, and one that breaks him down.
const HOT := 70.0
const BREAKDOWN := 100.0
const KILLING := 2000.0
## His own two hands, the deeds of a thing that takes none; their push may carry one to a wall far off.
const HANDS: Array[StringName] = [BuildWords.DASH, BuildWords.STRIKE]

## How much of the word the fight is played for each part of it has: the dashes, the walls' blows, the seconds of weakness,
## the crits of the fists (whom all that take a crit hear).
var _parts: Array[float] = []
var _word: StringName
var _rig: Rig
var _chamber: StringName
var _case: TestCase
var _facts: BuildFacts
var _crowd: Array[Enemy] = []


## The hero with `chamber` and `thing` - a passive of the chamber's, a trophy, a card - in `case`.
func _init(case: TestCase, chamber: StringName, thing: StringName = ModuleDb.NONE) -> void:
	_case = case
	_chamber = chamber
	var own: Array[StringName] = []
	if ModuleDb.own_passives(chamber).has(thing):
		own.append(thing)
	_rig = Rig.new(case, chamber, own)
	if ModuleDb.is_trophy(thing):
		_rig.rig.drum.drum.take_trophy(thing)
		Events.drum_changed.emit()
	elif StyleCards.has(thing):
		_rig.run.upgrades[thing] = 1
		Upgrades.apply(_rig.run.upgrades)
	_rig.hero.health.set_max_hp(Rig.TOUGH * 100.0)
	_rig.hero.health.reset()
	Crit.seed_with(1)
	_facts = BuildFacts.new(_rig.hero, _rig.rig.effects.shot_judged)
	_facts.dashed.connect(_on_dashed)
	_facts.walled.connect(_on_walled)
	_facts.crit_landed.connect(_on_crit)


func close() -> void:
	Upgrades.clear()
	Crit.take(CRITS)
	_facts = null
	_rig.close()


func _on_dashed(_flight: bool) -> void:
	_count(BuildWords.DASH, 1.0)


func _on_walled(_enemy: Actor, _hit: HitInfo) -> void:
	_count(BuildWords.WALL, 1.0)


func _on_crit(_enemy: Actor, hit: HitInfo) -> void:
	if hit.crit:
		_count(BuildWords.CRIT, 1.0)


## How much of `word` each part of the fight has: the shot, the deeds of `takes` one by one, the fists after each; `hot` - the
## drum overclocked, the psychosis up.
func play(word: StringName, takes: Array[StringName], hot: bool) -> Array[float]:
	_word = word
	# A wall's blow stuns, and that is a weakness of its own: the walls stand for the words that ask for them.
	if word != BuildWords.WEAK or takes.has(BuildWords.WALL):
		_walls()
	if hot:
		_rig.rig.drum.drum.overclock(_chamber)
		_rig.rig.drum.add_psychosis(HOT, false)
	await _shot(word == BuildWords.DASH)
	await _punches()
	if word == BuildWords.WALL:
		await _shot_aside()
	for deed in takes if not takes.is_empty() else HANDS:
		await _deed(deed)
		await _punches()
		if word == BuildWords.WALL and HANDS.has(deed):
			await _alone(deed)
	if word == BuildWords.WALL:
		await _called_back()
	if word == BuildWords.DASH:
		await _dashes()
	elif hot:
		_gather()
		_parts.append(0.0)
		_rig.rig.drum.add_psychosis(BREAKDOWN, false)
		await _pass(1.0)
	return _parts


func _count(word: StringName, more: float) -> void:
	if word == _word and not _parts.is_empty():
		_parts[-1] += more


func _walls() -> void:
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Rig.AHEAD]:
		var along := Vector3(absf(side.z), 0.0, absf(side.x))
		_rig.wall(side * (HALF + 0.5) + Vector3.UP, along * HALF * 2.0 + side.abs() + Vector3.UP * 2.0)


func _clear() -> void:
	for enemy in _crowd:
		if is_instance_valid(enemy):
			enemy.free()
	_crowd.clear()


## The hero in the middle, both rings anew round him.
func _gather() -> void:
	_clear()
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hero.set_aim_override(Rig.AHEAD)
	for ring in RINGS:
		for index in AROUND:
			_crowd.append(_rig.dummy(Rig.AHEAD.rotated(Vector3.UP, TAU * index / AROUND) * ring))


## `sec` of the fight, its weakness counted.
func _pass(sec: float) -> void:
	for _frame in ceili(sec * Engine.physics_ticks_per_second):
		await _case.physics_frames(1)
		for enemy in _crowd:
			if is_instance_valid(enemy) and enemy.is_weakened():
				_count(BuildWords.WEAK, 1.0 / Engine.physics_ticks_per_second)


## A shot at enemies in their windup, a second press of it, a dash away from them; `heavy` - one no pull moves
## stands before him, to be drawn to.
func _shot(heavy: bool) -> void:
	_parts.append(0.0)
	_gather()
	for enemy in _crowd:
		var windup := Telegraph.new()
		enemy.add_child(windup)
		windup.visible = true
	if heavy:
		var fused := FUSED.instantiate() as Enemy
		fused.setup(null, null)
		fused.position = Rig.AHEAD * 2.8
		_case.add_node(fused)
		_crowd.append(fused)
	await _pass(0.1)
	_case.check(_rig.rig.drum.fire(), "control: a shot")
	await _pass(0.6)
	_rig.rig.drum.fire()
	await _pass(0.6)
	_rig.hero.dash_toward(-Rig.AHEAD)
	await _pass(0.6)


## A shot by the side wall at one before it, what it leaves gone out.
func _shot_aside() -> void:
	_parts.append(0.0)
	_clear()
	_rig.hero.teleport(Vector3.RIGHT * ASIDE)
	_rig.hero.set_aim_override(Rig.AHEAD)
	_crowd.append(_rig.dummy(BY_THE_WALL))
	await _pass(0.1)
	_rig.fire(_chamber)
	await _pass(BURNT_OUT)


## One brought to him, the hero gone off that one, the second press of the shot: whom it calls back comes by another, who
## stands at arm's length from the side wall.
func _called_back() -> void:
	_parts.append(0.0)
	_clear()
	_rig.rig.drum.cut_cooldown(100.0)
	_rig.hero.teleport(Vector3.RIGHT * (HALF - 2.2))
	_rig.hero.set_aim_override(Rig.AHEAD)
	await _pass(0.5)
	_crowd.append(_rig.dummy(_rig.hero.global_position + Rig.AHEAD * 3.8))
	_crowd.append(_rig.dummy(_rig.hero.global_position + Vector3(0.7, 0.0, 1.0)))
	await _pass(0.1)
	_rig.rig.drum.fire()
	await _pass(0.6)
	_rig.hero.teleport(_rig.hero.global_position - Rig.AHEAD * 4.0)
	_rig.rig.drum.fire()
	await _pass(1.0)


## `word` as the fight brings it to one who takes it.
func _deed(word: StringName) -> void:
	# The last blow of a series holds him in place for a while: no dash out of it.
	await _pass(0.5)
	_parts.append(0.0)
	_gather()
	await _pass(0.05)
	var near := _crowd[0]
	match word:
		BuildWords.DASH:
			# Up to one of them out of a blow, a strike as it ends.
			_rig.hero.teleport(-Rig.AHEAD * RUN_UP)
			_rig.hero.dash_toward(Rig.AHEAD)
			await _pass(0.05)
			_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, near))
			_rig.hero.fists.press()
			await _pass(1.0)
		BuildWords.STRIKE:
			_face(near)
			(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
			await _pass(1.5)
		BuildWords.HURT:
			_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, near))
			await _pass(0.6)
		BuildWords.KILL:
			# The whole inner ring, enough for what every so many kills set off, from behind him round: past the first few
			# they fall by those before the walls.
			for index in AROUND:
				var enemy := _crowd[((AROUND >> 1) + 1 + index) % AROUND]
				enemy.hurtbox.take_hit(HitInfo.make(KILLING, HitInfo.KIND_MELEE, _rig.hero))
			await _pass(1.5)
		BuildWords.WALL:
			for enemy in _crowd:
				enemy.strike_push(enemy.global_position.normalized() * 14.0, _rig.hero)
			await _pass(1.0)
		BuildWords.WEAK:
			for enemy in _crowd:
				enemy.slow(3.0, 0.7)
		BuildWords.CRIT:
			Crit.give(CRITS, func(_target: Actor) -> float: return 0.3)


## `deed` on one alone, farther from the wall each time: a harder push carries him to it from where a plain one does not.
func _alone(deed: StringName) -> void:
	_parts.append(0.0)
	var dash := Tuning.f(&"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"]) * _rig.hero.dash_duration()
	for time in TIMES:
		_clear()
		var one := _rig.dummy(Rig.AHEAD * (HALF - NEAREST - FARTHER * time))
		_crowd.append(one)
		await _pass(0.5)
		if deed == BuildWords.DASH:
			_rig.hero.set_aim_override(Rig.AHEAD)
			_rig.hero.teleport(one.global_position - Rig.AHEAD * (PAST_DASH + dash))
			_rig.hero.dash_toward(Rig.AHEAD)
			_rig.hero.fists.press()
		else:
			_rig.hero.teleport(one.global_position - Rig.AHEAD * REACH)
			(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
		await _pass(1.0)


## A series of his fists on one near him.
func _punches() -> void:
	_parts.append(0.0)
	for _swing in SWINGS:
		var alive := _crowd.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and not (enemy as Enemy).health.is_dead())
		if alive.is_empty():
			return
		_face(alive[0] as Enemy)
		await _pass(0.05)
		_rig.hero.fists.try_swing()
		await _pass(0.35)


## The hero before `enemy`, on the side of the room's middle.
func _face(enemy: Enemy) -> void:
	var way := enemy.global_position.normalized()
	_rig.hero.teleport(enemy.global_position - way * REACH)
	_rig.hero.set_aim_override(way)


## All the dashes he has, for a while.
func _dashes() -> void:
	await _pass(0.5)
	_parts.append(0.0)
	for _time in 8:
		_rig.hero.teleport(Vector3.ZERO)
		_rig.hero.dash_toward(Rig.AHEAD)
		await _pass(0.35)
