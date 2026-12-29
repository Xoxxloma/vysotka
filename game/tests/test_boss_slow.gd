## Rules §8яя.2: a slow takes everyone, an elite and a boss too, for its own seconds, and a boss's fight stays in step with
## itself - its red and its blow, the Brigade's formation and chain, what the Kadrovik laid, the orchestra and its waltz.
extends "res://tests/boss_case.gd"

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const RIG := preload("res://tests/stubs/chamber_rig.gd")
const CREEP := preload("res://enemies/creep.tscn")
const KADROVIK := preload("res://enemies/kadrovik.tscn")
const CORE := preload("res://enemies/house_core.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const FIGURES := preload("res://art/conductor_figures.gd")
const FRAME := 1.0 / 60.0
## The slow laid here: the strongest a passive has.
const SHARE := 0.7
const LONG := 30.0

var _room: FIGHT
var _rig: RIG


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"kadr/intro_sec": 0.05,  # the entrance's length is no rule of the slow's
		&"conductor/intro_sec": 0.2,  # nor the orchestra's
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	if _room != null:
		_room.close()
		_room = null
	if _rig != null:
		_rig.close()
		_rig = null
	super()


func _pin() -> void:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])


## Physics steps till `done`, `limit` seconds at most.
func _steps_till(done: Callable, limit: float = 10.0) -> int:
	var steps := 0
	while not done.call() and steps * FRAME < limit:
		await physics_frames(1)
		steps += 1
	return steps


func test_a_slow_takes_an_elite_for_its_seconds() -> bool:
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 6.0), Vector2(24.0, 18.0))
	var elite := _room.enemy(CREEP, Vector3(0.0, 0.0, -6.0))
	elite.make_elite()
	await physics_frames(2)
	elite.slow(0.5, SHARE)
	check(elite.is_slowed() and elite.is_weakened(), "slowed, weakened for the cards that pay for it")
	check_near(WorldTime.of(elite), SHARE, "at its share")
	var steps := await _steps_till(func() -> bool: return not elite.is_slowed())
	check_near(steps * FRAME, 0.5, "for its seconds", FRAME * 2.0)
	check_near(WorldTime.of(elite), 1.0, "as ever after it")
	return true


## Her red is whole till the blow, both as much longer.
func test_the_trio_s_red_and_blow_go_together() -> bool:
	var steps: Array[int] = []
	for slowed: bool in [false, true]:
		var boss := _begin()
		if slowed:
			boss.slow(LONG, SHARE)
		boss.become(Boss.CLEANER)
		boss.global_position = HERO + Vector3(0.0, 0.0, -1.2)
		boss.perform(Boss.MOP)
		var blind: Array[int] = [0]
		steps.append(await _steps_till(func() -> bool:
			blind[0] += 0 if boss.telegraph.visible or not _taken.is_empty() else 1
			return not _taken.is_empty()))
		check(not _taken.is_empty(), "control: the mop lands")
		check(blind[0] <= 2, "its red all the way to it: %d steps without" % blind[0])
		_end()
		boss.free()
	check_near(float(steps[0]) / steps[1], SHARE, "the windup and its red: %d steps, %d slowed" % [steps[0], steps[1]], 0.06)
	return true


## One worker slowed - the whole formation, by the strongest slow on any; the line keeps its shape and is let go at once.
func test_one_worker_slowed_slows_the_formation() -> bool:
	_room = FIGHT.new(self, Vector3(6.0, 0.0, 2.0), Vector2(22.0, 16.0))
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.setup(_room.hero, _room.arena.nav)
	_room.arena.add_child(brigade)
	brigade.next_override = Brigade.Form.LINE
	brigade.end_break()
	await _steps_till(func() -> bool: return brigade.running and brigade.form == Brigade.Form.LINE, 15.0)
	check(brigade.running, "control: the line runs")
	var ways: Array[float] = [await _way(brigade, 12)]
	var worst := _off_places(brigade)
	brigade.workers[0].slow(1.0, SHARE)
	brigade.workers[3].slow(0.5, 0.9)
	for worker in brigade.workers:
		check(worker.is_slowed(), "%s slowed with the rest" % worker.name)
		check_near(WorldTime.of(worker), SHARE, "by the strongest")
	check_near(WorldTime.of(brigade), SHARE, "the formation with them")
	ways.append(await _way(brigade, 12))
	check_near(ways[1] / maxf(ways[0], 0.001), SHARE, "the line's way: %.2f m, %.2f slowed" % [ways[0], ways[1]], 0.05)
	check(_off_places(brigade) <= worst + 0.1, "in its shape: %.2f m off, %.2f before" % [_off_places(brigade), worst])
	var steps := await _steps_till(func() -> bool: return WorldTime.of(brigade) >= 1.0)
	check_near((steps + 12) * FRAME, 1.0, "for its seconds", FRAME * 3.0)
	check(brigade.workers.all(func(w: BrigadeWorker) -> bool: return not w.is_slowed()), "all let go at once")
	return true


## The way of the formation's middle in `steps` (m).
func _way(brigade: Brigade, steps: int) -> float:
	var from := brigade.foreman().global_position
	await physics_frames(steps)
	return Flat.distance(from, brigade.foreman().global_position)


## The farthest a worker is from its place in the formation (m).
func _off_places(brigade: Brigade) -> float:
	var places := brigade.form_places()
	var worst := 0.0
	for i in mini(places.size(), brigade.workers.size()):
		worst = maxf(worst, Flat.distance(places[i], brigade.workers[i].global_position))
	return worst


## The shot of «Импульс» with «Контузия» that takes its bar out slows no fall: they lie as soon as after any other blow.
func test_the_blow_that_fells_the_brigade_slows_no_fall() -> bool:
	_rig = RIG.new(self, &"wave", [&"wave_slow"])
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.setup(_rig.hero, null)
	brigade.position = Vector3(0.0, 0.0, -2.5)
	add_node(brigade)
	brigade.held = true
	var fell: Array[bool] = [false]
	brigade.fell.connect(func() -> void: fell[0] = true)
	await physics_frames(3)
	_rig.fire(&"wave")
	await _steps_till(func() -> bool: return brigade.foreman().is_slowed(), 1.0)
	check(brigade.is_active() and brigade.foreman().is_slowed(), "control: standing, it is slowed by the shot")
	await _steps_till(func() -> bool: return not brigade.foreman().is_slowed())
	brigade.health.restore_to(0.001)
	_rig.fire(&"wave")
	await _steps_till(brigade.is_falling, 1.0)
	check(brigade.is_falling(), "control: the shot fells it")
	var steps := await _steps_till(func() -> bool: return fell[0])
	check_near(WorldTime.of(brigade), 1.0, "down, its time is as ever")
	check_near(steps * FRAME, Brigade.Fall.SEC, "its fall as long as ever", FRAME * 3.0)
	return true


func _kadrovik() -> Kadrovik:
	_pin()
	_room = FIGHT.new(self, Vector3(-9.0, 0.0, 7.6), Vector2.ZERO, RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504))
	var kadr := _room.enemy(KADROVIK, Vector3.ZERO) as Kadrovik
	kadr.seed_with(5)
	await _steps_till(func() -> bool: return not kadr.waves.is_empty(), 2.0)
	kadr.moves.cancel()
	kadr.queue.clear()
	return kadr


## The stamp on the floor goes at his time, laid before the slow or in it; the seal on the hero's drum - at the hero's.
func test_the_kadrovik_s_stamps_go_at_his_time() -> bool:
	var kadr := await _kadrovik()
	var warned: Array[int] = []
	for slowed: bool in [false, true]:
		var stamp := kadr.moves.stamp_at(_room.hero.global_position, 1.0) as STAMP
		if slowed:
			kadr.slow(LONG, SHARE)
		warned.append(await _steps_till(func() -> bool: return not stamp.is_warning()))
		check(stamp.struck_hero, "control: it strikes whoever stands in its red")
		stamp.free()
	check_near(float(warned[0]) / warned[1], SHARE, "its red: %d steps, %d slowed" % [warned[0], warned[1]], 0.04)
	KadrSeal.seal(kadr, 2.0)
	await physics_frames(60)
	check_near(KadrSeal.left, 1.0, "the drum's seal is no longer for it", FRAME * 3.0)
	return true


## His ride slowed is the same way at his share, to its end.
func test_the_kadrovik_s_ride_ends_at_a_desk() -> bool:
	var kadr := await _kadrovik()
	kadr.slow(LONG, SHARE)
	kadr.open_window(Kadrovik.PAD, FRAME)
	await _steps_till(func() -> bool: return kadr.window == Kadrovik.RIDE, 1.0)
	check_eq(kadr.window, Kadrovik.RIDE, "control: he rides")
	await _steps_till(func() -> bool: return kadr.window != Kadrovik.RIDE, 12.0)
	check(Flat.distance(kadr.global_position, kadr.desks.his().at) < 0.1, "he sits at his desk")
	check(kadr.glass_up, "behind his glass, the next wave begun")
	return true


## A slow on a group is the waltz's: every blow on its beat, none lost, and as quick as ever once it ends.
func test_the_orchestra_slows_with_its_waltz() -> bool:
	_pin()
	var stage := STAGE.new(self, Vector3(0.0, 0.0, 5.0))
	_room = stage
	stage.seat()
	var him := stage.him
	await _steps_till(func() -> bool: return not him.blows.shown().is_empty(), 10.0)
	him.music.place = 20.0
	# The jump to a place of the track costs the fight up to a bar, whatever the attack on: no part of the count.
	await _play(him, ceili(CLOCK.BEATS * CLOCK.BEAT / FRAME))
	var beats: Array[float] = []
	var off: Array[float] = [0.0]
	him.blows.landed.connect(func(_blow: Object) -> void: off[0] = maxf(off[0], _off_beat(him.music.place)))
	for slowed: bool in [false, true]:
		if slowed:
			var group: OrchestraSection = stage.sections.values()[0]
			group.slow(LONG, SHARE)
			check(him.is_slowed(), "he is slowed with his group")
			check(stage.sections.values().all(func(s: OrchestraSection) -> bool: return s.is_slowed()), "and so are the others")
		var from := him.clock.count
		await _play(him, 480)
		beats.append(float(him.clock.count - from))
	check_near(beats[1] / beats[0], SHARE, "beats: %d, %d slowed" % [beats[0], beats[1]], 0.08)
	check(off[0] <= FRAME * 2.5, "each blow on the waltz's beat: %.3f s off" % off[0])
	him.daze.clear()
	check_near(him.music.pace_now() if him.music.place < 0.0 else him.music.drag, 1.0, "the waltz let go")
	return true


## A slowed warning is still the bar he is owed, of a waltz so much slower: no red is on the floor for less.
func test_a_slowed_warning_is_a_bar_of_the_waltz() -> bool:
	_pin()
	var stage := STAGE.new(self, Vector3(0.0, 0.0, 5.0))
	_room = stage
	stage.seat()
	var him := stage.him
	him.slow(LONG, SHARE)
	await _steps_till(func() -> bool: return him.state == Conductor.State.PLAY)
	him.music.place = 20.0
	var since: Dictionary[Object, int] = {}
	var shortest: Dictionary[StringName, int] = {}
	var step: Array[int] = [0]
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void:
		if since.has(blow):
			var before: int = shortest.get(blow.tag, step[0])
			shortest[blow.tag] = mini(before, step[0] - since[blow]))
	for _step in 720:
		step[0] += 1
		await _play(him, 1)
		for blow in him.blows.under_way():
			if him.clock.count >= blow.shows and not since.has(blow):
				since[blow] = step[0]
	check(shortest.size() >= 3, "control: he plays on: %s" % [shortest])
	var bar := CLOCK.BEATS * CLOCK.BEAT / SHARE
	for tag: StringName in shortest:
		check(shortest[tag] * FRAME >= bar - CLOCK.SLACK - FRAME * 2.0, "%s warns for %.2f s of %.2f" % [tag, shortest[tag] * FRAME, bar])
	return true


## The fight's music by hand, as MusicDirector tells it: its place at its pace now.
func _play(him: Conductor, steps: int) -> void:
	for _step in steps:
		him.music.pace_heard = him.music.pace * him.music.drag
		him.music.place += FRAME * him.music.pace_heard
		await physics_frames(1)


func _off_beat(place: float) -> float:
	var past := fposmod(place - FIGURES.FIRST_BAR, CLOCK.BEAT)
	return minf(past, CLOCK.BEAT - past)


## The Conductor alone with no group left is slowed as with them.
func test_the_conductor_alone_is_slowed() -> bool:
	_pin()
	var stage := STAGE.new(self, Vector3(0.0, 0.0, 5.0))
	_room = stage
	stage.seat()
	await physics_frames(2)
	for section: OrchestraSection in stage.sections.values():
		section.hurtbox.take_hit(HitInfo.make(section.health.max_hp * 2.0, HitInfo.KIND_MELEE, stage.hero))
	await physics_frames(2)
	stage.him.slow(0.5, SHARE)
	check_near(stage.him.music.drag, SHARE, "the waltz slower with him alone")
	await seconds(0.6)
	check(not stage.him.is_slowed(), "for its seconds")
	check_near(stage.him.music.drag, 1.0, "and as ever after it")
	return true


## The roof's beam goes at its core's time.
func test_the_core_s_beam_goes_with_it() -> bool:
	_pin()
	_room = FIGHT.new(self, Vector3(0.0, 0.0, -1.9), Vector2.ZERO, RoomTemplates.make(RoomTemplates.ROOF))
	var core := _room.enemy(CORE, Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y)) as HouseCore
	var beam: Node = null
	await _steps_till(func() -> bool: return tree.get_first_node_in_group(RoofBeam.GROUP) != null, 20.0)
	beam = tree.get_first_node_in_group(RoofBeam.GROUP)
	check(beam != null, "control: the beam fired")
	core.slow(LONG, SHARE)
	check_near(WorldTime.of(core), SHARE, "the core slowed")
	check_near(WorldTime.of(beam), SHARE, "its beam with it")
	return true


## A broken group plays nothing: what lies by its stand slows no waltz, till he calls it back.
func test_a_broken_group_slows_no_waltz() -> bool:
	_pin()
	var stage := STAGE.new(self, Vector3(0.0, 0.0, 5.0))
	_room = stage
	stage.seat()
	await physics_frames(2)
	var group: OrchestraSection = stage.sections.values()[0]
	group.hurtbox.take_hit(HitInfo.make(group.health.max_hp * 2.0, HitInfo.KIND_MELEE, stage.hero))
	await physics_frames(2)
	check(group.is_broken(), "control: it is broken")
	group.slow(LONG, SHARE)
	check(not stage.him.is_slowed(), "he is not slowed by it")
	check_near(stage.him.music.drag, 1.0, "nor is the waltz")
	group.revive()
	group.slow(LONG, SHARE)
	check(stage.him.is_slowed(), "playing again, it slows him with it")
	return true
