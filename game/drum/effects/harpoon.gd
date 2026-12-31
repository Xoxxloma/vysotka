## «Гарпун» (rules §8яу.32): a hook along the aim, stopped by a wall; it goes past everyone to the one on the line nearest
## to the aim's point (`module/harpoon/hooks` of them), who is bitten and pulled to the hero (a brute and its kin at
## HEAVY_PULL; a pit on the way and it falls), stunned there and splashes those round him, stunned `module/harpoon/splash_stun` s where they stand. One no pull moves (Traits.NO_PULL) takes the damage and
## `module/harpoon/held_stun` s, and the hook draws the hero to it instead: a flight that counts as a dash, short of a
## wall or a pit, to its body - there he slams into it for `module/harpoon/slam`. Overclocked (§8яу.3): its metres
## ×overclock/area, its stun ×overclock/duration. Its look: harpoon_look.gd; its aim: the strip to the wall and a mark
## on whom it would take.
extends ModuleEffect

const HARPOON_LOOK := preload("res://drum/harpoon_look.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const WAY := preload("res://drum/flight_way.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const TUNING: Dictionary[StringName, float] = {
	&"module/harpoon/reach": 14.0,
	&"module/harpoon/width": 1.0,
	&"module/harpoon/damage": 30.0,
	&"module/harpoon/pull_speed": 24.0,
	&"module/harpoon/stop": 1.5,
	&"module/harpoon/stun": 1.5,
	&"module/harpoon/splash": 40.0,
	&"module/harpoon/splash_radius": 2.6,
	&"module/harpoon/splash_stun": 0.8,
	&"module/harpoon/held_stun": 0.5,
	&"module/harpoon/slam": 15.0,
	## How many are hooked, the nearest to the aim's point first (raised by the module's level, ModuleLevels).
	&"module/harpoon/hooks": 1.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"module/harpoon/reach": Knob.REACH,
	&"module/harpoon/width": Knob.REACH,
	&"module/harpoon/splash_radius": Knob.REACH,
}
## One the pulls move at half (Traits.HALF_PULL: a brute and its kin) comes at this share of the pull's speed.
const HEAVY_PULL := 0.5
## A pull that never gets there (a body stuck on a wall's corner) ends after its way's time and this.
const PULL_SLACK := 1.0
## Within this of its stop the pull is over.
const ARRIVED := 0.1
## Its words for its own passives (Shot.say): the hook is about to bite an enemy; it has bitten it (perhaps to death); the
## pull brought it before him; he and the one no pull moves are together - he came along the cable or stood by it.
const BITES := &"bites"
const HOOKED := &"hooked"
const PULLED := &"pulled"
const MET := &"met"
## The words its passives turn its shape by (Shot.shape): its splash goes off where the hooked one fell when the bite
## killed it; for so many s after the hooked ones are by him F pulls them once more, those that cable has at least so many
## metres to bring.
const SPLASH_THERE := &"splash_there"
const AGAIN := &"again"
const AGAIN_FROM := &"again_from"
## The words of a second press (again) for each one it pulls: the cable takes him; he is by the hero, or the hero by him.
const TUGGED := &"tugged"
const TUG_OVER := &"tug_over"
## Drawn to one no pull moves, the hero stops this short of its body; within this more he has come to it.
const DRAWN_GAP := 0.2
const CAME_NEAR := 0.6
## The mark on whom it would take is this wider than his body, m.
const MARK_GAP := 0.2
## The hook bit and pulls: its cable taut and reeled in (SfxPlayer; the shot's own - its ModuleDb row's `sound`).
const PULL_SOUND := &"harpoon_pull"
## The cable pulling once more (F again): the same, a little higher.
const TUG_SOUND := &"harpoon_tug"
## The one it brings down before the hero; the hero into the one he was drawn to.
const SLAM_SOUND := &"kinetic_wave"


## What F may pull once more: one of each shot still open, the player's own and a repeat's («Дублёр») side by side.
var _seconds: Array[Second] = []


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func new_room() -> void:
	_seconds.clear()


func advance(delta: float) -> void:
	for second in _seconds:
		second.left -= delta
	_seconds = _seconds.filter(func(second: Second) -> bool: return second.is_open())


func again() -> bool:
	var went := false
	for second in _seconds:
		went = second.pull() or went
	return went


func cast(shot: Shot) -> void:
	var second := Second.new(shot) if shot.shaped(AGAIN) > 0.0 else null
	if second != null:
		_seconds.append(second)
	var from := shot.from()
	var hooked := aimed_at(shot)
	if hooked.is_empty():
		var line := aim_form(shot)
		_hook(shot, from, from + line.aim * line.length, null, true, null)
	for index in hooked.size():
		_hook(shot, from, Shot.flat(hooked[index].global_position), hooked[index], index == 0, second).hooked = hooked


func aim_form(shot: Shot) -> Form:
	var way := shot.toward_aim_point(_reach(shot))
	return Form.strip(way, hook_reach(shot, shot.from(), way, _reach(shot)), shot.tune(&"module/harpoon/width", TUNING[&"module/harpoon/width"]))


func aim_marks(shot: Shot) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enemy in aimed_at(shot):
		out.append({"kind": AIM_SHAPE.RING, "at": Shot.flat(enemy.global_position), "point": true, "size": Shot.body_of(enemy) + MARK_GAP})
	return out


static func _reach(shot: Shot) -> float:
	return shot.tune(&"module/harpoon/reach", TUNING[&"module/harpoon/reach"])


## The point he aims at, as far as the hook goes.
static func _point(shot: Shot) -> Vector3:
	return Shot.flat(shot.aim_point(_reach(shot)))


## How far along `aim` from `from` the hook flies: its reach, or the first wall.
static func hook_reach(shot: Shot, from: Vector3, aim: Vector3, reach: float) -> float:
	var up := Vector3(0.0, Shot.LINE_HEIGHT, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from + up, from + aim * reach + up, Layers.WORLD)
	var hit := shot.hero.get_world_3d().direct_space_state.intersect_ray(query)
	return reach if hit.is_empty() else Shot.flat(hit["position"] as Vector3).distance_to(from)


## Whom a shot now would hook: of those on its line the ones whose bodies are nearest to the aim's point, the nearest first.
func aimed_at(shot: Shot) -> Array[Actor]:
	var point := _point(shot)
	var line := aim_form(shot)
	var on_line := shot.targets().filter(func(enemy: Actor) -> bool:
		return Shot.off_line(shot.from(), line.aim, line.length, enemy) <= line.width * 0.5)
	var off := func(enemy: Actor) -> float: return Shot.flat(enemy.global_position).distance_to(point) - Shot.body_of(enemy)
	on_line.sort_custom(func(a: Actor, b: Actor) -> bool: return off.call(a) < off.call(b))
	return on_line.slice(0, hooks())


## The hooks the shot throws (`module/harpoon/hooks`, its level's): 1 at least.
static func hooks() -> int:
	return maxi(roundi(Tuning.f(&"module/harpoon/hooks", TUNING[&"module/harpoon/hooks"])), 1)


## One hook from `from` to `point` (`enemy` on it, null a miss): its look and its pull; `loud` - the pull's sound (one
## a shot); `second` - what F may pull after, null: nothing.
static func _hook(shot: Shot, from: Vector3, point: Vector3, enemy: Actor, loud: bool, second: Second) -> Pull:
	var pull := Pull.new()
	pull.name = "HarpoonPull"
	pull.shot = shot
	pull.enemy = enemy
	pull.loud = loud
	pull.second = second
	if second != null:
		second.coming += 1
	pull.stun = Tuning.f(&"module/harpoon/stun", TUNING[&"module/harpoon/stun"]) * (OVERCLOCK.scale(&"overclock/duration", shot.id) if shot.overclocked else 1.0)
	pull.splash_radius = shot.tune(&"module/harpoon/splash_radius", TUNING[&"module/harpoon/splash_radius"])
	pull.wait = HARPOON_LOOK.flight_sec(from, point)
	pull.look = HARPOON_LOOK.fire(shot.hero, point + Vector3(0.0, shot.hero.global_position.y, 0.0), shot.stage)
	shot.stage.add_child(pull)
	return pull


## The hooked ones of one shot F pressed again pulls once more (AGAIN): those off the hero by then, all by one press.
class Second:
	extends RefCounted

	var shot: Shot
	## Hooks still at work; s left to press since the last of theirs came.
	var coming: int = 0
	var left: float = 0.0
	var _spent: bool = false
	## Those that came (instance ids).
	var _held: Array[int] = []

	func _init(p_shot: Shot) -> void:
		shot = p_shot

	## Somebody is on the way or may still be pulled.
	func is_open() -> bool:
		return not _spent and (coming > 0 or left > 0.0)

	func take(enemy: Actor) -> void:
		_held.append(enemy.get_instance_id())
		left = shot.shaped(AGAIN)

	## False - nobody is far enough off to pull: the press is the drum's.
	func pull() -> bool:
		if not shot.is_live() or not is_open():
			return false
		for enemy in shot.targets():
			if _held.has(enemy.get_instance_id()) and Cable.way_left(shot, enemy) >= shot.shaped(AGAIN_FROM):
				var tug := Tug.new()
				tug.name = "HarpoonTug"
				tug.shot = shot
				tug.enemy = enemy
				tug.loud = not _spent
				_spent = true
				shot.stage.add_child(tug)
				tug.begin()
		return _spent


## One cable at work: it brings its enemy to the hero, or the hero to one no pull moves (frees itself).
class Cable:
	extends Node

	var shot: Shot
	var enemy: Actor
	var look: HARPOON_LOOK
	## Its pull's sound (the first cable of a press; the others quiet).
	var loud := true
	var sound := PULL_SOUND
	var _pulling := false
	## The hero flies along the cable to the one it holds.
	var _drawing := false
	var _left := 0.0
	## Whom it is drawn through: their bodies are no stop to it on its cable.
	var _passed: Array[Enemy] = []

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(shot.stage) or not is_instance_valid(shot.hero):
			_end()
		elif _pulling:
			_pull_on(delta)
		else:
			_wait(delta)

	## The metres a cable has to bring `whom` to the hero now - what his own flight to him leaves of them - or the hero to one
	## no pull moves.
	static func way_left(by: Shot, whom: Actor) -> float:
		if whom.has_trait(Traits.NO_PULL):
			return 0.0 if by.hero.is_launching() else _hero_way(by, whom)
		if whom is not Enemy:
			return 0.0
		var to := by.from() - Shot.flat(whom.global_position)
		var speed := maxf((whom as Enemy).knockback_velocity(true).dot(to.normalized()), 0.0)
		var flies := speed * speed / (2.0 * Tuning.f(&"enemy/knockback_friction", Enemy.BASE_TUNING[&"enemy/knockback_friction"]))
		return to.length() - Tuning.f(&"module/harpoon/stop", TUNING[&"module/harpoon/stop"]) - flies

	## The floor between the hero and the body of the one no pull moves.
	static func _gap_to(by: Shot, whom: Actor) -> float:
		return Shot.flat(whom.global_position).distance_to(by.from()) - Shot.body_of(whom) - Hero.BODY_RADIUS - DRAWN_GAP

	static func _way_to(by: Shot, whom: Actor) -> Vector3:
		return (Shot.flat(whom.global_position) - by.from()).normalized()

	## How much of it he may fly: short of a wall and of a pit.
	static func _hero_way(by: Shot, whom: Actor) -> float:
		return WAY.reach(by, by.from(), _way_to(by, whom), maxf(_gap_to(by, whom), 0.0))

	## A step before its pull.
	func _wait(_delta: float) -> void:
		pass

	## Its enemy is before the hero; the hero is by the one no pull moves.
	func _brought() -> void:
		pass

	func _met() -> void:
		pass

	func _pull_on(delta: float) -> void:
		_left -= delta
		if not _alive() or _left <= 0.0 or (_drawing and not shot.hero.is_launching()):
			if _drawing and _alive() and _gap_to(shot, enemy) <= CAME_NEAR:
				_met()
			_end()
			return
		if _drawing:
			return
		var hero := shot.from()
		var at := Shot.flat(enemy.global_position)
		var stop := Tuning.f(&"module/harpoon/stop", TUNING[&"module/harpoon/stop"])
		var goal := hero + (at - hero).normalized() * stop
		if at.distance_to(hero) <= stop + ARRIVED or at.distance_to(goal) <= ARRIVED:
			enemy.clear_knockback()
			_brought()
			_end()
			return
		(enemy as Enemy).pull((goal - at).normalized() * _speed())

	## The pull begins; false - it has nobody to bring: the hero is a step away, in another flight or behind a wall.
	func _start() -> bool:
		_drawing = enemy.has_trait(Traits.NO_PULL)
		if enemy is not Enemy and not _drawing:
			return false
		var metres := _hero_way(shot, enemy) if _drawing else Shot.flat(enemy.global_position).distance_to(shot.from())
		if _drawing:
			if metres < WAY.least() or shot.hero.is_launching():
				return false
			shot.hero.launch(_way_to(shot, enemy), metres, metres / _speed(), Hero.Flight.AS_DASH)
		else:
			_go_through()
		_pulling = true
		_left = metres / _speed() + PULL_SLACK
		if loud or _drawing:
			Events.sfx.emit(sound, Vector3.INF)
		return true

	## The one aimed at stands behind others: its body goes through theirs till it is let go.
	func _go_through() -> void:
		for other in shot.targets():
			if other != enemy and other is Enemy:
				(enemy as Enemy).add_collision_exception_with(other)
				_passed.append(other as Enemy)

	func _speed() -> float:
		var speed := maxf(Tuning.f(&"module/harpoon/pull_speed", TUNING[&"module/harpoon/pull_speed"]), 0.1)
		return speed * HEAVY_PULL if enemy.has_trait(Traits.HALF_PULL) else speed

	func _alive() -> bool:
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			return false
		# The Actor's own Health (§11.2): a live target's (Shot.live_targets) is its Health child.
		var health := enemy.health
		return health != null and not health.is_dead()

	## The hook back along its line: the one it held is dead.
	func _come_back() -> void:
		if is_instance_valid(look):
			look.reel_in()
		look = null

	func _end() -> void:
		if is_instance_valid(enemy):
			for other: Variant in _passed:
				if is_instance_valid(other):
					(enemy as Enemy).remove_collision_exception_with(other as Enemy)
		if is_instance_valid(look):
			look.release()
		queue_free()


## The second pull of one hooked (Second): no bite, no splash, no stun; what it strikes for is its passive's.
class Tug:
	extends Cable

	func _init() -> void:
		sound = TUG_SOUND

	func begin() -> void:
		look = HARPOON_LOOK.fire(shot.hero, enemy.global_position, shot.stage)
		look.attach(enemy)
		shot.say(TUGGED, Shot.flat(enemy.global_position), enemy)
		if not _alive():
			_come_back()
			_end()
		elif not _start():
			_end()

	func _brought() -> void:
		shot.say(TUG_OVER, Shot.flat(enemy.global_position), enemy)

	func _met() -> void:
		_brought()


## The hook's flight, its bite and the pull to the hero (one shot's).
class Pull:
	extends Cable

	var stun := 0.0
	var splash_radius := 0.0
	var wait := 0.0
	var second: Second
	## All its shot hooked: one brings the other no blow.
	var hooked: Array[Actor] = []

	func _wait(delta: float) -> void:
		wait -= delta
		if wait <= 0.0:
			_bite()

	## The hook got there: a bite (its damage), then the pull - or, for one no pull moves, a short stun and the hero
	## drawn to it. Nobody hooked: it comes back.
	func _bite() -> void:
		if not _alive():
			_end()
			return
		shot.say(BITES, Shot.flat(enemy.global_position), enemy)
		_struck(enemy, Tuning.f(&"module/harpoon/damage", TUNING[&"module/harpoon/damage"]))
		shot.say(HOOKED, Shot.flat(enemy.global_position), enemy)
		if is_instance_valid(look):
			look.attach(enemy)
		if not _alive():
			# With the passive of it a splash goes off where it fell.
			if shot.shaped(SPLASH_THERE) > 0.0:
				_splash(Shot.flat(enemy.global_position))
			_come_back()
			_end()
			return
		if enemy.has_trait(Traits.NO_PULL) or enemy is not Enemy:
			shot.stun(enemy, Tuning.f(&"module/harpoon/held_stun", TUNING[&"module/harpoon/held_stun"]))
			if enemy.has_trait(Traits.NO_PULL) and _gap_to(shot, enemy) < WAY.least():
				_met()
		if not _start():
			_end()

	## The hero and the one no pull moves are together: he slams into it.
	func _met() -> void:
		Events.sfx.emit(SLAM_SOUND, Vector3.INF)
		_struck(enemy, Tuning.f(&"module/harpoon/slam", TUNING[&"module/harpoon/slam"]))
		if _alive():
			shot.say(MET, Shot.flat(enemy.global_position), enemy)
		if second != null and _alive():
			second.take(enemy)

	## Before him: its stun, and the splash on those round it.
	func _brought() -> void:
		shot.stun(enemy, stun)
		var at := Shot.flat(enemy.global_position)
		_splash(at)
		shot.say(PULLED, at, enemy)
		if second != null and _alive():
			second.take(enemy)

	## Those round `at` but the hooked ones struck and stunned where they stand, a ring on the floor as wide as it reaches.
	func _splash(at: Vector3) -> void:
		Events.sfx.emit(SLAM_SOUND, Vector3.INF)
		shot.traces.ring(at, splash_radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
		for other in shot.targets():
			if other == enemy or hooked.has(other):
				continue
			var off := Shot.flat(other.global_position) - at
			if off.length() <= splash_radius + Shot.body_of(other):
				var away := off.normalized() if off.length() > 0.01 else (at - shot.from()).normalized()
				_struck(other, Tuning.f(&"module/harpoon/splash", TUNING[&"module/harpoon/splash"]), away)
				shot.stun(other, Tuning.f(&"module/harpoon/splash_stun", TUNING[&"module/harpoon/splash_stun"]))

	## A hit of the shot's scale (its overclock, «Накал»'s) as the cast's; it pushes nobody.
	func _struck(who: Actor, amount: float, direction: Vector3 = Vector3.ZERO) -> void:
		var way := direction if direction != Vector3.ZERO else (shot.from() - Shot.flat(who.global_position)).normalized()
		shot.strike(who, amount, way, 0.0)

	func _end() -> void:
		if second != null:
			second.coming -= 1
		super()
		if loud and is_instance_valid(shot.hero):
			shot.finish(shot.from())
