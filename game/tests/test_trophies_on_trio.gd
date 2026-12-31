## Rules §8яяг.5, §7а.3: the Trio open in her glitch takes ×`boss/glitch_damage` of every blow. A trophy's share of a blow
## on her is of the blow as it was dealt: the glitch raises the share once.
extends "res://tests/boss_case.gd"

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const FIST := 20.0
const SHOT := &"wave"
## Past «Взыскание»'s gap between the hits it counts; three of them end within her glitch.
const SHOT_GAP := 0.55

## What she lost by the blow's tag.
var _lost: Dictionary[StringName, float] = {}


func cleanup() -> void:
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	super()


func _on_enemy_hit(_enemy: Actor, hit: HitInfo) -> void:
	_lost[hit.tag] = _lost.get(hit.tag, 0.0) + hit.amount


## Her in the glitch of a change, `trophy` in the hero's slot, his drum flashed once.
func _open(trophy: StringName) -> Boss:
	var boss := _begin()
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, 1.0)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	rig.drum.setup(RandomNumberGenerator.new())
	rig.drum.combat_active = true
	LoopDrum.flash(rig.drum, 1)
	check(rig.drum.take_trophy(trophy) >= 0, "control: %s in its slot" % trophy)
	await _run(3.0)
	_hit(boss, boss.health.max_hp * 0.26)
	check(boss.is_glitching(), "control: the glitch")
	_lost.clear()
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)
	return boss


func _shots(boss: Boss, times: int) -> void:
	var shot := ShotResult.new()
	shot.outcome = Drum.OUT_MODULE
	shot.module = SHOT
	shot.overclocked = true
	Events.drum_fired.emit(shot)
	for number in times:
		if number > 0:
			await _run(SHOT_GAP)
		boss.hurtbox.take_hit(PlayerDamage.hit(FIST, HitInfo.KIND_DRUM, _player, Vector3.FORWARD, 0.0, SHOT))
	await physics_frames(3)


## `trophy` gave `share`, as much harder as any blow on her now, once.
func _check_once(boss: Boss, trophy: StringName, share: float) -> void:
	check(boss.is_glitching(), "control: in the glitch still")
	var took: float = _lost.get(trophy, 0.0)
	check_near(took, share * boss.tune(&"boss/glitch_damage"), "%s: its share, harder once" % trophy, 0.01)


func test_the_penalty_in_the_glitch() -> bool:
	var boss := await _open(Trophies.PENALTY)
	await _shots(boss, roundi(Knob.default_of(&"trophy/penalty/every")))
	_check_once(boss, Trophies.PENALTY, FIST * Knob.default_of(&"trophy/penalty/more"))
	_end()
	return true


## The blow that puts her out of sync is not raised by it, each after it is.
func test_the_desync_in_the_glitch() -> bool:
	var boss := await _open(Trophies.DESYNC)
	await _shots(boss, 3)
	_check_once(boss, Trophies.DESYNC, FIST * Knob.default_of(&"trophy/desync/amp") * 2.0)
	_end()
	return true


## §8яф.18: with nobody to kill beside her no billet flies; the fifth killed by her throws his at her, the psychosis of it.
func test_the_billet_on_her() -> bool:
	const CREEP := preload("res://enemies/creep.tscn")
	const PSYCHOSIS := 50.0
	var boss := await _open(&"hot_shop")
	var drum := _player.get_tree().get_first_node_in_group(Groups.DRUM_CONTROLLER) as DrumController
	drum.set_psychosis_total(PSYCHOSIS)
	var every := roundi(Knob.default_of(&"trophy/hot_shop/every"))
	for blow in every:
		_hit(boss, 1.0)
	check(_player.get_tree().get_nodes_in_group(HotBillet.GROUP).is_empty(), "her alone: nothing flies")
	for index in every:
		var creep := CREEP.instantiate() as Enemy
		creep.setup(null, null)
		creep.position = boss.global_position + Vector3(4.0, 0.0, 0.0)
		add_node(creep)
		creep.set_physics_process(false)
		await physics_frames(2)
		creep.hurtbox.take_hit(PlayerDamage.hit(100000.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
	await _run(0.8)
	_check_once(boss, &"hot_shop", PSYCHOSIS)
	_end()
	return true


func test_the_arm_after_a_crit_in_the_glitch() -> bool:
	var boss := await _open(&"extra_arms")
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 1.0)
	var hit := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0)
	Crit.apply(hit, boss.hurtbox)
	var whole := hit.amount
	boss.hurtbox.take_hit(hit)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	await _run(0.4)
	_check_once(boss, &"extra_arms", whole * Knob.default_of(&"trophy/arms/share"))
	_end()
	return true
