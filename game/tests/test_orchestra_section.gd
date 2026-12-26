## A group of the Conductor's orchestra (docs/tasks/121_conductor_rework.md): one target with one health for its
## musicians - fists, the drum, an enemy thrown into it (half its health); broken it is silent and tells so once, it
## comes back whole, it falls for good.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const CORPS := preload("res://enemies/corps_ballet.tscn")
const LINKS := preload("res://enemies/conductor_links.gd")
const SOURCE := &"test_orchestra_section"

var _stage: STAGE
var _broken: Array[StringName] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _seated(hero_at: Vector3 = Vector3(0.0, 0.0, 3.0)) -> void:
	_broken.clear()
	_stage = STAGE.new(self, hero_at)
	_stage.seat()
	_stage.hold()
	for section: OrchestraSection in _stage.sections.values():
		section.broken.connect(func(who: OrchestraSection) -> void: _broken.append(who.kind))
	await physics_frames(3)


func _hit(section: OrchestraSection, amount: float, kind: StringName) -> void:
	section.hurtbox.take_hit(HitInfo.make(amount, kind, _stage.hero))


func test_fists_and_the_drum_hurt_it() -> bool:
	await _seated()
	for section: OrchestraSection in _stage.sections.values():
		var whole := section.health.hp
		_hit(section, 40.0, HitInfo.KIND_MELEE)
		_hit(section, 60.0, HitInfo.KIND_DRUM)
		check(absf(whole - section.health.hp - 100.0) < 0.5, "%s: %.1f gone" % [section.kind, whole - section.health.hp])
	return true


## The hero's own fists reach every group from the floor beside it.
func test_the_hero_s_punch_reaches_each() -> bool:
	await _seated()
	var from: Dictionary[StringName, Vector3] = {
		LINKS.STRINGS: Vector3(-7.7, 0.0, -1.2), LINKS.BRASS: Vector3(7.7, 0.0, -4.6), LINKS.DRUMS: Vector3(2.8, 0.0, -5.6),
	}
	for kind: StringName in from:
		var section := _stage.sections[kind]
		var hero := _stage.hero
		hero.global_position = from[kind]
		await physics_frames(3)
		var way := section.hurtbox.global_position - hero.global_position
		check(Flat.of(way).length() < 2.0, "%s: its near edge is by him: %.1f m" % [kind, Flat.of(way).length()])
	return true


func test_broken_it_is_silent_and_says_so_once() -> bool:
	await _seated()
	var section := _stage.sections[LINKS.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_MELEE)
	await physics_frames(2)
	check_eq(_broken, [LINKS.BRASS] as Array[StringName], "told once")
	check(section.is_broken() and not section.health.is_dead(), "silent, not dead")
	check(not section.is_active(), "no target any more")
	_hit(section, 50.0, HitInfo.KIND_MELEE)
	await physics_frames(2)
	check_eq(_broken.size(), 1, "nothing breaks it twice")
	check_eq(_stage.him.orchestra.live(), [LINKS.STRINGS, LINKS.DRUMS] as Array[StringName], "the rest play")
	section.revive()
	check(not section.is_broken() and section.health.hp == section.health.max_hp, "called back: whole")
	return true


## Two blows of one tick, the first breaks it: the second does not kill what has to be called back.
func test_a_blow_beside_the_breaking_one_does_not_kill_it() -> bool:
	await _seated()
	var section := _stage.sections[LINKS.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_DRUM)
	_hit(section, 5.0, HitInfo.KIND_MELEE)
	await physics_frames(3)
	check(is_instance_valid(section), "still on its stand")
	if is_instance_valid(section):
		check(section.is_broken() and not section.health.is_dead(), "silent, not dead")
		check_eq(_broken, [LINKS.BRASS] as Array[StringName], "told once")
	return true


## Called back in the tick of the breaking blow (a stage begins), it plays: the old blow does not reach the new round.
func test_called_back_as_it_breaks_it_plays() -> bool:
	await _seated()
	var section := _stage.sections[LINKS.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_DRUM)
	section.revive()
	await physics_frames(3)
	check(not section.is_broken() and section.health.hp == section.health.max_hp, "whole")
	check(_broken.is_empty(), "nothing told")
	return true


func test_an_enemy_thrown_into_it_takes_half() -> bool:
	await _seated()
	var section := _stage.sections[LINKS.STRINGS]
	var share := section.tune(&"orchestra/ram_share")
	var body := _stage.enemy(CORPS, Vector3(-5.0, 0.0, -3.0))
	await physics_frames(3)
	body.apply_knockback(Vector3(-24.0, 0.0, 0.0))
	await physics_frames(60)
	check(absf(section.health.hp / section.health.max_hp - (1.0 - share)) < 0.02, "one flight - one ram: %.2f left" % (section.health.hp / section.health.max_hp))
	return true


func test_a_ram_breaks_what_is_left() -> bool:
	await _seated()
	var section := _stage.sections[LINKS.DRUMS]
	section.ram()
	check(not section.is_broken(), "half")
	await physics_frames(60)
	section.ram()
	await physics_frames(2)
	check(section.is_broken(), "the other half")
	return true


## Its stand holds the hero, in a dash too; nothing pushes it.
func test_it_stands_where_it_is() -> bool:
	await _seated(Vector3(-6.0, 0.0, -3.0))
	var section := _stage.sections[LINKS.STRINGS]
	var was := section.global_position
	section.apply_knockback(Vector3(30.0, 0.0, 0.0))
	section.strike_push(Vector3(30.0, 0.0, 0.0), _stage.hero)
	section.stun(3.0)
	await physics_frames(20)
	check(Flat.distance(was, section.global_position) < 0.01, "not moved")
	var hero := _stage.hero
	for _step in 60:
		hero.velocity = Vector3(-14.0, 0.0, 0.0)
		hero.move_and_slide()
		await physics_frames(1)
	check(hero.global_position.x > PalaceRooms.ORCHESTRA[LINKS.STRINGS].end.x, "he stops at its edge: %.2f" % hero.global_position.x)
	return true
