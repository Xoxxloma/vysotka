## A group of the Conductor's orchestra (docs/tasks/121_conductor_rework.md): one target with one health for its
## musicians - fists, the drum, an enemy thrown into it (half its health); broken it is silent and tells so once, it
## comes back whole, it falls for good.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const CORPS := preload("res://enemies/corps_ballet.tscn")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const GRID := preload("res://tests/stubs/stage_grid.gd")
const WAYS := preload("res://enemies/conductor_ways.gd")
const SHOVE_CARDS := preload("res://run/shove_cards.gd")
const SOURCE := &"test_orchestra_section"
## So much free floor before each group (m); farther than any way on the stage.
const FRONT := 3.0
const INF_WAY := 60.0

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


func _hit(section: OrchestraSection, amount: float, kind: StringName, shot: StringName = &"") -> void:
	section.hurtbox.take_hit(HitInfo.make(amount, kind, _stage.hero, Vector3.ZERO, 0.0, shot))


func test_fists_and_the_drum_hurt_it() -> bool:
	await _seated()
	for section: OrchestraSection in _stage.sections.values():
		var whole := section.health.hp
		_hit(section, 40.0, HitInfo.KIND_MELEE)
		_hit(section, 60.0, HitInfo.KIND_DRUM, section.kind)
		check(absf(whole - section.health.hp - 100.0) < 0.5, "%s: %.1f gone" % [section.kind, whole - section.health.hp])
		# Each its own swing and its own shot: of one over several the others lose a share (test_orchestra_shared.gd).
		await physics_frames(2)
	return true


## The hero's own fists reach every group from the floor beside it.
func test_the_hero_s_punch_reaches_each() -> bool:
	await _seated()
	var from: Dictionary[StringName, Vector3] = {
		PHRASES.STRINGS: Vector3(-7.7, 0.0, -1.2), PHRASES.BRASS: Vector3(7.7, 0.0, -4.6), PHRASES.DRUMS: Vector3(2.8, 0.0, -5.6),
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
	var section := _stage.sections[PHRASES.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_MELEE)
	await physics_frames(2)
	check_eq(_broken, [PHRASES.BRASS] as Array[StringName], "told once")
	check(section.is_broken() and not section.health.is_dead(), "silent, not dead")
	check(not section.is_active(), "no target any more")
	_hit(section, 50.0, HitInfo.KIND_MELEE)
	await physics_frames(2)
	check_eq(_broken.size(), 1, "nothing breaks it twice")
	check_eq(_stage.him.orchestra.live(), [PHRASES.STRINGS, PHRASES.DRUMS] as Array[StringName], "the rest play")
	section.revive()
	check(not section.is_broken() and section.health.hp == section.health.max_hp, "called back: whole")
	return true


## Two blows of one tick, the first breaks it: the second does not kill what has to be called back.
func test_a_blow_beside_the_breaking_one_does_not_kill_it() -> bool:
	await _seated()
	var section := _stage.sections[PHRASES.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_DRUM)
	_hit(section, 5.0, HitInfo.KIND_MELEE)
	await physics_frames(3)
	check(is_instance_valid(section), "still on its stand")
	if is_instance_valid(section):
		check(section.is_broken() and not section.health.is_dead(), "silent, not dead")
		check_eq(_broken, [PHRASES.BRASS] as Array[StringName], "told once")
	return true


## Called back in the tick of the breaking blow (a stage begins), it plays: the old blow does not reach the new round.
func test_called_back_as_it_breaks_it_plays() -> bool:
	await _seated()
	var section := _stage.sections[PHRASES.BRASS]
	_hit(section, section.health.max_hp * 3.0, HitInfo.KIND_DRUM)
	section.revive()
	await physics_frames(3)
	check(not section.is_broken() and section.health.hp == section.health.max_hp, "whole")
	check(_broken.is_empty(), "nothing told")
	return true


func test_an_enemy_thrown_into_it_takes_half() -> bool:
	await _seated()
	var section := _stage.sections[PHRASES.STRINGS]
	var share := section.tune(&"orchestra/ram_share")
	var body := _stage.enemy(CORPS, Vector3(-5.0, 0.0, -3.0))
	await physics_frames(3)
	body.apply_knockback(Vector3(-24.0, 0.0, 0.0))
	await physics_frames(60)
	check(absf(section.health.hp / section.health.max_hp - (1.0 - share)) < 0.02, "one flight - one ram: %.2f left" % (section.health.hp / section.health.max_hp))
	return true


## «Чапаев»'s blow of a body flying by is no crash: what it says, twice in a row.
func test_a_blow_of_one_flying_by_is_no_ram() -> bool:
	await _seated()
	var section := _stage.sections[PHRASES.STRINGS]
	for i in 2:
		_hit(section, 40.0, HitInfo.KIND_THROW, SHOVE_CARDS.CHAPAEV)
		await physics_frames(2)
	check_near(section.health.max_hp - section.health.hp, 80.0, "two blows of 40", 0.5)
	return true


func test_a_ram_breaks_what_is_left() -> bool:
	await _seated()
	var section := _stage.sections[PHRASES.DRUMS]
	section.ram()
	var left := section.health.hp
	section.ram()
	check(not section.is_broken() and section.health.hp == left, "half, a second crash at once takes nothing")
	await physics_frames(60)
	section.ram()
	await physics_frames(2)
	check(section.is_broken(), "the other half")
	return true


## Its stand holds the hero on foot; nothing pushes it.
func test_it_stands_where_it_is() -> bool:
	await _seated(Vector3(-6.0, 0.0, -3.0))
	var section := _stage.sections[PHRASES.STRINGS]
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
	check(hero.global_position.x > PalaceRooms.ORCHESTRA[PHRASES.STRINGS].end.x, "he stops at its edge: %.2f" % hero.global_position.x)
	return true


## The hero comes up to a group from its front, the side it plays out to: along the whole of it he can stand within a
## fist of its stand, and past that the floor is his for three metres more - no stand, no podium in the way.
func test_each_group_is_come_up_to_from_its_front() -> bool:
	await _seated()
	var him := _stage.him
	var grid := GRID.new(_stage.arena.layout.bounds(), him.steps.blocks, him.global_position, him.body_radius)
	var ways := grid.ways_from(grid.nearest(_stage.hero.global_position), INF_WAY)
	for section: OrchestraSection in _stage.sections.values():
		var front := section.mouth()
		var out := (front - Flat.of(section.global_position)).normalized()
		var along := Vector3(absf(out.z), 0.0, absf(out.x))
		var half := (section.size.x if along.x > 0.0 else section.size.y) * 0.5
		var least := INF
		var shut := 0
		for step in range(ceili(-half / GRID.CELL), floori(half / GRID.CELL) + 1):
			var at := front + along * step * GRID.CELL
			shut += 0 if ways[grid.nearest(at + out * (GRID.BODY + GRID.CELL))] < INF else 1
			least = minf(least, _free_ahead(at, out))
		check(shut == 0, "%s: %d places of its front he cannot come up to" % [section.kind, shut])
		check(least >= FRONT, "%s: %.2f m of floor before it" % [section.kind, least])
	return true


## A dash of a hero nobody has made longer goes through each stand and through the Conductor, from either side: the whole
## of its length, unhurt all the way, and he is on free floor past it. On foot he is held.
func test_a_dash_goes_through_each_stand_and_the_conductor() -> bool:
	await _seated()
	var hero := _stage.hero
	hero.control_enabled = true
	for section: OrchestraSection in _stage.sections.values():
		var out := (section.mouth() - Flat.of(section.global_position)).normalized()
		var deep := minf(section.size.x, section.size.y) * 0.5
		for side: float in [1.0, -1.0]:
			await _crosses(String(section.kind), Flat.of(section.global_position), out * side, deep)
	for way: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		await _crosses("the Conductor", _stage.him.steps.podium, way, _stage.him.body_radius)
	return true


## He walks at what is `deep` m to each side of `middle` from its `side` and is held, then dashes through.
func _crosses(what: String, middle: Vector3, side: Vector3, deep: float) -> void:
	var hero := _stage.hero
	var from := middle + side * (deep + Hero.BODY_RADIUS + 0.1)
	hero.global_position = from
	for _tick in 40:
		hero.velocity = -side * Tuning.f(&"player/speed", 7.0)
		hero.move_and_slide()
		await physics_frames(1)
	check((hero.global_position - middle).dot(side) > deep, "%s: on foot he is held" % what)
	hero.global_position = from
	while hero.get_dash_charges() < hero.get_max_dash_charges():
		await physics_frames(1)
	check(hero.dash_toward(-side), "control: a dash")
	var open := 0
	while hero.is_dashing():
		await physics_frames(1)
		open += 0 if hero.health.invulnerable or not hero.is_dashing() else 1
	await physics_frames(2)
	var whole := Tuning.f(&"player/dash_speed", 17.5) * Tuning.f(&"player/dash_duration", 0.2)
	var gone := (from - hero.global_position).dot(side)
	check(gone >= whole - 0.05, "%s, from %s: %.2f m of %.2f" % [what, side, gone, whole])
	check(open == 0, "%s: %d ticks of it he can be struck" % [what, open])
	check(WAYS.new(_stage.him.steps).is_floor(hero.global_position), "%s: on free floor past it, %s" % [what, hero.global_position])


## The metres of floor from `at` along `out` till a stand or the podium's round.
func _free_ahead(at: Vector3, out: Vector3) -> float:
	var gone := 0.0
	while gone < FRONT:
		var spot := at + out * (gone + GRID.CELL)
		var past := Flat.distance(spot, _stage.him.steps.podium) > PalaceRooms.PODIUM_RADIUS
		if not past or _stage.him.steps.blocks.any(func(block: Rect2) -> bool: return block.has_point(Vector2(spot.x, spot.z))):
			break
		gone += GRID.CELL
	return gone
