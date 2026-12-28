## Rules §8яф.24 with docs/tasks/122_orchestra_fight.md, «Здоровье»: what the trophies give on the orchestra by one shot of
## «Керогаз» over every group, and by a blow on one group. The common bar loses what the bodies lost, and of a trophy's
## share no more than of the blow it is a share of: the most whole, the others' at conductor/shared_rest.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const HEALTH := preload("res://enemies/conductor_health.gd")
const SOURCE := &"test_trophies_on_orchestra"
const ARSON := &"arson"
const LANDED := 0.7
const FIST := 20.0
## Longer than a trophy's thing lasts after a blow.
const ANSWERED := 3.5

var _stage: STAGE
var _rig: Stage.DrumRig
## What every body lost, by the blow's tag; the bodies struck by it.
var _lost: Dictionary[StringName, float] = {}
var _bodies: Dictionary[StringName, Dictionary] = {}


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule here
		&"module/size_most": 100.0,  # one pool over every group: how wide it may be is no rule here
		&"mod/canister_radius": 40.0,  # the same
		&"player/damage_taken_scale": 0.0,  # the hero stands through the waltz
		&"crit/chance_max": 1.0,  # a test's crit is sure
		&"crit/chance": 0.0,  # and nobody else's
		&"shot_crit/chance": 0.0,
	}


func cleanup() -> void:
	_leave()
	super()


func _leave() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _stage == null:
		return
	Events.enemy_hit.disconnect(_on_enemy_hit)
	_rig.effects.reset_history()
	_rig.drum.get_parent().queue_free()
	_stage.close()
	_stage.hero.queue_free()
	_stage.arena.queue_free()
	_stage = null


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	_lost[hit.tag] = _lost.get(hit.tag, 0.0) + hit.amount
	var struck: Dictionary = _bodies.get_or_add(hit.tag, {})
	struck[enemy] = true


## The orchestra seated and playing, `trophy` in its slot, «Керогаз» overclocked in the drum.
func _fight(trophy: StringName) -> Conductor:
	for key in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	_stage = STAGE.new(self)
	_stage.seat()
	await physics_frames(3)
	_stage.hero.control_enabled = true
	_stage.hero.set_aim_override(Vector3.FORWARD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _stage.hero)
	_rig.drum.setup(RandomNumberGenerator.new())
	_rig.drum.combat_active = true
	_rig.drum.drum.setup_augments([ARSON] as Array[StringName])
	check(_rig.drum.drum.overclock(ARSON), "control: overclocked")
	check(_rig.drum.take_trophy(trophy) >= 0, "control: %s in its slot" % trophy)
	_lost.clear()
	_bodies.clear()
	Events.enemy_hit.connect(_on_enemy_hit)
	await seconds(0.5)
	return _stage.him


## What blows tagged `tag` took off all of them.
func _all(tag: StringName) -> float:
	return _lost.get(tag, 0.0)


func _bar_is_the_bodies(him: Conductor, had: float, trophy: StringName) -> void:
	var all: float = _lost.values().reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	check_near(had - him.health.hp, all, "%s: the bar loses what the bodies lost" % trophy, 0.1)


func test_the_shares_of_one_fire_over_every_group() -> bool:
	# What a trophy gives again of each blow it answers: no more of the bar than that part of the fire's own.
	var parts: Dictionary[StringName, StringName] = {
		Trophies.DESYNC: &"trophy/desync/amp", Trophies.PENALTY: &"trophy/penalty/more",
	}
	for trophy in parts:
		var him := await _fight(trophy)
		var had := him.health.hp
		check(_rig.drum.fire(), "control: fired")
		await seconds(LANDED + Knob.default_of(&"module/arson/sec") + Knob.default_of(&"module/arson/afterburn_sec") + 1.0)
		check(_bodies[ARSON].size() > PHRASES.GROUPS.size(), "control: every group burns, and he")
		check(_all(trophy) > 0.0, "control: %s answers" % trophy)
		_bar_is_the_bodies(him, had, trophy)
		# «Взыскание» answers a hit in every so many half-seconds of the fire: that part of its ticks, not of all.
		var answered := 1.0
		if trophy == Trophies.PENALTY:
			answered = Knob.default_of(&"module/arson/tick_sec") / (Knob.default_of(&"trophy/penalty/gap") * Knob.default_of(&"trophy/penalty/every"))
			# The bites come half as often as the ticks, as strong.
			answered *= 1.5
		check(_all(trophy) <= _lost[ARSON] * Knob.default_of(parts[trophy]) * answered + 0.1, "%s: %.1f of the fire's %.1f" % [trophy, _all(trophy), _lost[ARSON]])
		_leave()
		await physics_frames(2)
	return true


## A blow on one group: what a trophy answers with is a share of it, whoever stands round.
func test_the_answers_to_a_blow_on_one_group() -> bool:
	var shares: Dictionary[StringName, StringName] = {
		Trophies.THERMO_LOOP: &"trophy/thermo_loop/share", &"extra_arms": &"trophy/arms/share", &"kettledrums": &"trophy/timpani/share",
	}
	for trophy in shares:
		var him := await _fight(trophy)
		var had := him.health.hp
		var group := _stage.sections[PHRASES.STRINGS]
		var tag := HitInfo.TAG_STRIKE
		if trophy == &"kettledrums":
			_stage.hero.set_aim_override(Vector3.LEFT)
			_stage.hero.teleport(group.global_position + Vector3(2.4, 0.0, 0.0))
			await physics_frames(3)
			check((_stage.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike(), "control: the strike")
		else:
			Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 1.0)
			var hit := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _stage.hero, Vector3.LEFT, 0.0, tag)
			Crit.apply(hit, group.hurtbox)
			group.hurtbox.take_hit(hit)
			Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
		await seconds(ANSWERED)
		check(_all(tag) > 0.0, "control: the blow landed")
		check(_all(trophy) > 0.0, "control: %s answers" % trophy)
		_bar_is_the_bodies(him, had, trophy)
		check(_all(trophy) <= _lost[tag] * Knob.default_of(shares[trophy]) + 0.01, "%s: %.1f of the blow's %.1f" % [trophy, _all(trophy), _lost[tag]])
		_leave()
		await physics_frames(2)
	return true


## His dash through two groups couples them; the fire on both: each gives the other its share.
func test_the_coupled_groups_in_one_fire() -> bool:
	var him := await _fight(Trophies.COUPLING)
	for kind: StringName in [PHRASES.STRINGS, PHRASES.BRASS]:
		var group := _stage.sections[kind]
		var away := Vector3(2.4 * -signf(group.global_position.x), 0.0, 0.0)
		_stage.hero.teleport(group.global_position + away)
		await seconds(1.0)
		check(_stage.hero.dash_toward(-away), "control: his dash into %s" % kind)
		await seconds(0.3)
	check_eq(_rig.trophies.coupled().size(), 2, "control: both coupled")
	var had := him.health.hp
	_lost.clear()
	check(_rig.drum.fire(), "control: fired")
	await seconds(1.4)
	check(_all(Trophies.COUPLING) > 0.0, "control: they share")
	_bar_is_the_bodies(him, had, Trophies.COUPLING)
	check(_all(Trophies.COUPLING) <= _lost[ARSON] * Knob.default_of(&"trophy/coupling/share"), "its share of the fire's: %s" % [_lost])
	return true
