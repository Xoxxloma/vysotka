## One action of the hero's over several bodies of the orchestra (docs/tasks/122_orchestra_fight.md, «Здоровье»): of a
## shot, of every tick of its fire and every bite of the wounds it left, the body it hurts most loses the whole, the
## others conductor/shared_rest of their own, in whatever order it touches them; the bar loses what the bodies lost. A
## blow on one body is whole.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const HEALTH := preload("res://enemies/conductor_health.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const SOURCE := &"test_orchestra_shared"
const SHOT := &"test_shot"
## Past the canister's flight, the pool burning on.
const BURNING_SEC := 1.6
## Longer than one burns on after the fire.
const BURNT_OUT_SEC := 3.0
## Longer than a shot is under way.
const NEXT_SHOT_SEC := 0.7
## The wounds' rows of bites: how long they eat, how much a second.
const WOUND_SEC := 2.0
const WOUND_PER_SEC := 12.0
## How much later than the last group's each group's row begins: together, a little apart, almost a whole bite.
const LATER: Array[float] = [0.0, 0.1, 0.22]

var _stage: STAGE
## What each body lost to the drum in each physics frame.
var _burnt: Dictionary[int, Dictionary] = {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.tag == &"arson":
		var tick: Dictionary = _burnt.get_or_add(Engine.get_physics_frames(), {})
		tick[enemy] = tick.get(enemy, 0.0) + hit.amount


func _fight() -> Conductor:
	Tuning.add_modifier(SOURCE, &"conductor/intro_sec", Tuning.Op.SET, 0.2)  # the entrance's length is no rule here
	_stage = STAGE.new(self)
	_stage.seat()
	await physics_frames(3)
	return _stage.him


func _strike(body: Enemy, amount: float, tag: StringName = SHOT, kind: StringName = HitInfo.KIND_DRUM) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, kind, _stage.hero, Vector3.ZERO, 0.0, tag))


func _until(done: Callable, limit: float) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _effects() -> ModuleEffects:
	var effects := ModuleEffects.new()
	var controller := DrumController.new()
	add_node(controller)
	add_node(effects)
	effects.setup(controller, _stage.hero)
	return effects


## A canister thrown at the strings, its fire let burn: the bar's loss meanwhile.
func _throw_at_the_strings() -> float:
	var hero := _stage.hero
	hero.set_aim_override(Vector3.FORWARD)
	var effects := _effects()
	hero.global_position += Shot.flat(_stage.sections[PHRASES.STRINGS].global_position) - Shot.flat(effects.throw_point())
	await physics_frames(1)
	_burnt.clear()
	Events.enemy_hit.connect(_on_enemy_hit)
	var had := _stage.him.health.hp
	effects.cast(&"arson")
	await seconds(BURNING_SEC)
	var lost := had - _stage.him.health.hp
	Events.enemy_hit.disconnect(_on_enemy_hit)
	# Its fire out, and those it burnt burn on no more.
	effects.reset_history()
	await seconds(BURNT_OUT_SEC)
	return lost


## The ticks of its fire: the canister's own blow is the first frame's.
func _ticks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for frame: int in _burnt:
		out.append(_burnt[frame])
	return out.slice(1)


func test_one_canister_over_three_groups() -> bool:
	await _fight()
	await _throw_at_the_strings()
	var alone := _ticks()
	check(alone.size() >= 3 and alone.all(func(tick: Dictionary) -> bool: return tick.size() == 1), "control: the strings alone burn: %s" % [alone])
	var whole: float = alone[0].values()[0] if not alone.is_empty() else 0.0
	check(whole > 0.0, "control: a tick hurts: %.2f" % whole)
	# Its pool over the whole stage: one canister on every group (and on the Conductor, whom they cover).
	Tuning.add_modifier(SOURCE, &"module/size_most", Tuning.Op.SET, 100.0)  # the cap on a shot's metres is no rule here
	Tuning.add_modifier(SOURCE, &"mod/canister_radius", Tuning.Op.SET, 40.0)
	var lost := await _throw_at_the_strings()
	var rest := HEALTH.shared_rest()
	check(rest > 0.0 and rest < 1.0, "control: a share of it: %.2f" % rest)
	var bar := 0.0
	for tick: Dictionary in _burnt.values():
		for amount: float in tick.values():
			bar += amount
	check_near(lost, bar, "the bar loses what the hits say", 0.1)
	var ticks := _ticks()
	check(ticks.size() >= 3, "control: it burns on: %d ticks" % ticks.size())
	for tick in ticks:
		var groups := 0.0
		for section: OrchestraSection in _stage.sections.values():
			groups += tick.get(section, 0.0)
		var his: float = tick.get(_stage.him, 0.0)
		var covered := whole * _stage.him.tune(&"conductor/covered_share")
		check_near(groups + his, whole * (1.0 + 2.0 * rest) + covered * rest, "a tick: one group whole, a share of the other two and of him", 0.01)
	return true


## What the chambers leave to eat at a body - «Керогаз»'s burning on, «Гиперболоид»'s burn, «Зазубрины», «Бритва» - on
## three groups at once: each bite as one shot, whenever each body's own row of them began.
func test_the_wounds_of_three_groups() -> bool:
	var him := await _fight()
	var effects := _effects()
	for source: StringName in [&"arson", &"rail", &"harpoon_barbs", &"lunge_bleed"]:
		for later in LATER:
			var had := him.health.hp
			var first := _stage.sections[PHRASES.GROUPS[0]].health.hp
			for group in PHRASES.GROUPS:
				WOUNDS.lay(_stage.sections[group], source, effects.shot_of(&"arson"), WOUND_PER_SEC, WOUND_SEC, WOUNDS.LOOK.Kind.FIRE)
				await seconds(later)
			await seconds(WOUND_SEC + NEXT_SHOT_SEC)
			first -= _stage.sections[PHRASES.GROUPS[0]].health.hp
			check(first > WOUND_PER_SEC, "control: %s hurts: %.2f" % [source, first])
			check_near(had - him.health.hp, first * (1.0 + 2.0 * HEALTH.shared_rest()), "%s, %.2f s apart: one group whole, a share of the other two" % [source, later], 0.05)
	return true


## Whichever body it comes to first, one shot takes as much.
func test_the_order_of_the_bodies_does_not_matter() -> bool:
	var him := await _fight()
	var blows: Dictionary[StringName, float] = {PHRASES.STRINGS: 10.0, PHRASES.BRASS: 30.0, PHRASES.DRUMS: 20.0}
	var rest := HEALTH.shared_rest()
	for order: Array in [[PHRASES.STRINGS, PHRASES.BRASS, PHRASES.DRUMS], [PHRASES.BRASS, PHRASES.DRUMS, PHRASES.STRINGS], [PHRASES.DRUMS, PHRASES.STRINGS, PHRASES.BRASS]]:
		var had := him.health.hp
		for kind: StringName in order:
			_strike(_stage.sections[kind], blows[kind])
			await physics_frames(2)
		check_near(had - him.health.hp, 30.0 + (10.0 + 20.0) * rest, "%s: the most whole, a share of the others" % [order], 0.01)
		await seconds(NEXT_SHOT_SEC)
	return true


## «Молот»'s ring is of the same strong strike as its arc: the group in the arc loses the blow, those in the ring a share
## of the ring's.
func test_the_strike_and_its_ring_are_one_action() -> bool:
	await _fight()
	const RING := 0.8
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)  # a crit is no rule here
	Tuning.add_modifier(SOURCE, &"strike/hammer", Tuning.Op.SET, RING)  # «Молот» held
	Tuning.add_modifier(SOURCE, &"strike/hammer_radius", Tuning.Op.SET, 40.0)  # every group in it: its reach is no rule here
	var hero := _stage.hero
	hero.control_enabled = true
	hero.set_aim_override(Vector3.LEFT)
	hero.teleport(_stage.sections[PHRASES.STRINGS].global_position + Vector3(2.4, 0.0, 0.0))
	await physics_frames(3)
	var had: Dictionary[StringName, float] = {}
	for kind in PHRASES.GROUPS:
		had[kind] = _stage.sections[kind].health.hp
	var strike := hero.get_node(^"WeaponMount/Strike") as Strike
	check(strike.try_strike(), "control: the strike")
	await seconds(strike.windup() + 0.1)
	var whole := had[PHRASES.STRINGS] - _stage.sections[PHRASES.STRINGS].health.hp
	check(whole > 0.0, "control: the arc on the strings")
	for kind in PHRASES.GROUPS:
		if kind != PHRASES.STRINGS:
			check_near(had[kind] - _stage.sections[kind].health.hp, whole * RING * HEALTH.shared_rest(), "%s in the ring: a share of it" % kind, 0.01)
	return true


## A group with less left than the blow: what it could not lose is no part of the shot's most.
func test_a_group_nearly_broken_takes_nothing_off_the_others() -> bool:
	const LEFT := 5.0
	const BLOW := 100.0
	var him := await _fight()
	for order: Array in [[PHRASES.STRINGS, PHRASES.BRASS], [PHRASES.BRASS, PHRASES.STRINGS]]:
		_stage.sections[PHRASES.STRINGS].revive()
		_strike(_stage.sections[PHRASES.STRINGS], HEALTH.group() - LEFT, &"test_before")
		await seconds(NEXT_SHOT_SEC)
		var had := him.health.hp
		for kind: StringName in order:
			_strike(_stage.sections[kind], BLOW)
		await physics_frames(2)
		check(_stage.sections[PHRASES.STRINGS].is_broken(), "%s: a share is enough for it" % [order])
		check_near(had - him.health.hp, BLOW + LEFT, "%s: the whole one's and what was left of the other" % [order], LEFT * (1.0 - HEALTH.shared_rest()) + 0.02)
	return true


## A fist on one group and a shot on one group: the whole of each, again and again.
func test_a_blow_on_one_group_is_whole() -> bool:
	var him := await _fight()
	var section := _stage.sections[PHRASES.BRASS]
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_DRUM]:
		for blow in 3:
			var had := him.health.hp
			var its := section.health.hp
			_strike(section, 20.0, SHOT, kind)
			check_near(had - him.health.hp, 20.0, "%s %d: the bar" % [kind, blow], 0.01)
			check_near(its - section.health.hp, 20.0, "%s %d: the group" % [kind, blow], 0.01)
			await physics_frames(3)
	return true


## An enemy flung into a group takes its half whatever else was hit just then.
func test_a_ram_is_no_share() -> bool:
	await _fight()
	for section: OrchestraSection in _stage.sections.values():
		section.ram()
		check_near(1.0 - section.health.hp / section.health.max_hp, section.tune(&"orchestra/ram_share"), "%s" % section.kind, 0.001)
	return true
