## «Гарпун» (rules §8яу.32): a hook along the aim, stopped by a wall; it goes past everyone to the one on the line nearest
## to the aim's point (`module/harpoon/hooks` of them), who is bitten and pulled to the hero (a brute and its kin at
## HEAVY_PULL; a pit on the way and it falls), stunned there and splashes those round him. One no pull moves (Traits.NO_PULL) takes the damage and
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
	&"module/harpoon/splash_push": 10.0,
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
## killed it; for so many s after they are by him F throws the hooked ones.
const SPLASH_THERE := &"splash_there"
const SLING := &"sling"
## The word of a second press (again) for each one it throws.
const SLUNG := &"slung"
## Drawn to one no pull moves, the hero stops this short of its body; within this more he has come to it.
const DRAWN_GAP := 0.2
const CAME_NEAR := 0.6
## The mark on whom it would take is this wider than his body, m.
const MARK_GAP := 0.2
## The hook bit and pulls: its cable taut and reeled in (SfxPlayer; the shot's own - its ModuleDb row's `sound`).
const PULL_SOUND := &"harpoon_pull"


## What F may throw: one of each shot still open, the player's own and a repeat's («Дублёр») side by side.
var _slings: Array[Sling] = []


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func new_room() -> void:
	_slings.clear()


func advance(delta: float) -> void:
	for sling in _slings:
		sling.left -= delta
	_slings = _slings.filter(func(sling: Sling) -> bool: return sling.is_open())


func again() -> bool:
	var went := false
	for sling in _slings:
		went = sling.throw_all() or went
	return went


func cast(shot: Shot) -> void:
	var sling := Sling.new(shot) if shot.shaped(SLING) > 0.0 else null
	if sling != null:
		_slings.append(sling)
	var from := shot.from()
	var hooked := aimed_at(shot)
	if hooked.is_empty():
		var line := aim_form(shot)
		_hook(shot, from, from + line.aim * line.length, null, true, null)
	for index in hooked.size():
		_hook(shot, from, Shot.flat(hooked[index].global_position), hooked[index], index == 0, sling).hooked = hooked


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
## a shot); `sling` - what F may throw after, null: nothing.
static func _hook(shot: Shot, from: Vector3, point: Vector3, enemy: Actor, loud: bool, sling: Sling) -> Pull:
	var pull := Pull.new()
	pull.name = "HarpoonPull"
	pull.shot = shot
	pull.enemy = enemy
	pull.loud = loud
	pull.sling = sling
	if sling != null:
		sling.coming += 1
	pull.stun = Tuning.f(&"module/harpoon/stun", TUNING[&"module/harpoon/stun"]) * (OVERCLOCK.scale(&"overclock/duration", shot.id) if shot.overclocked else 1.0)
	pull.splash_radius = shot.tune(&"module/harpoon/splash_radius", TUNING[&"module/harpoon/splash_radius"])
	pull.wait = HARPOON_LOOK.flight_sec(from, point)
	pull.look = HARPOON_LOOK.fire(shot.hero, point + Vector3(0.0, shot.hero.global_position.y, 0.0), shot.stage)
	shot.stage.add_child(pull)
	return pull


## What F pressed again throws (SLING): the hooked ones of one shot as they come to the hero, each once.
class Sling:
	extends RefCounted

	var shot: Shot
	## Hooks still at work; s left to press since the last of theirs came.
	var coming: int = 0
	var left: float = 0.0
	## F was pressed: whoever comes yet is thrown as it comes.
	var _pressed: bool = false
	## Those by the hero (instance ids).
	var _held: Array[int] = []

	func _init(p_shot: Shot) -> void:
		shot = p_shot

	## Somebody is on the way or may still be thrown.
	func is_open() -> bool:
		return coming > 0 or left > 0.0

	func take(enemy: Actor) -> void:
		if _pressed:
			_throw(enemy)
			return
		_held.append(enemy.get_instance_id())
		left = shot.shaped(SLING)

	## False - there is nobody to throw and nobody on the way: the press is the drum's.
	func throw_all() -> bool:
		if not shot.is_live() or (coming <= 0 and left <= 0.0):
			return false
		var thrown := 0
		for enemy in shot.targets():
			if _held.has(enemy.get_instance_id()):
				_throw(enemy)
				thrown += 1
		_held.clear()
		_pressed = _pressed or coming > 0 or thrown > 0
		return thrown > 0 or coming > 0

	func _throw(enemy: Actor) -> void:
		Events.sfx.emit(PULL_SOUND, Vector3.INF)
		shot.say(SLUNG, Shot.flat(enemy.global_position), enemy)


## The hook's flight, its bite and the pull to the hero (one shot's; frees itself).
class Pull:
	extends Node
	var shot: Shot
	var enemy: Actor
	var look: HARPOON_LOOK
	var stun := 0.0
	var splash_radius := 0.0
	var wait := 0.0
	## Its pull's sound (the shot's first hook; a second one quiet).
	var loud := true
	var sling: Sling
	## All its shot hooked: one brings the other no blow.
	var hooked: Array[Actor] = []
	var _pulling := false
	## The hero flies along the cable to the one it holds.
	var _drawing := false
	var _left := 0.0
	## Whom it is drawn through: their bodies are no stop to it on its cable.
	var _passed: Array[Enemy] = []

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(shot.stage) or not is_instance_valid(shot.hero):
			_end()
			return
		if not _pulling:
			wait -= delta
			if wait <= 0.0:
				_bite()
			return
		_left -= delta
		if not _alive() or _left <= 0.0 or (_drawing and not shot.hero.is_launching()):
			if _drawing and _alive() and _gap_to_it() <= CAME_NEAR:
				_meet()
			_end()
			return
		if _drawing:
			return
		var hero := shot.from()
		var at := Shot.flat(enemy.global_position)
		var stop := Tuning.f(&"module/harpoon/stop", TUNING[&"module/harpoon/stop"])
		var goal := hero + (at - hero).normalized() * stop
		if at.distance_to(hero) <= stop + ARRIVED or at.distance_to(goal) <= ARRIVED:
			_arrive()
			return
		(enemy as Enemy).pull((goal - at).normalized() * _speed())

	## The hook got there: a bite (its damage), then the pull - or, for one no pull moves, a short stun and the hero
	## drawn to it. Nobody hooked: it comes back.
	func _bite() -> void:
		if not _alive():
			_end()
			return
		shot.say(BITES, Shot.flat(enemy.global_position), enemy)
		_struck(enemy, Tuning.f(&"module/harpoon/damage", TUNING[&"module/harpoon/damage"]), 0.0)
		shot.say(HOOKED, Shot.flat(enemy.global_position), enemy)
		if is_instance_valid(look):
			look.attach(enemy)
		if not _alive():
			_bitten_to_death()
			_end()
			return
		if enemy.has_trait(Traits.NO_PULL) or enemy is not Enemy:
			shot.stun(enemy, Tuning.f(&"module/harpoon/held_stun", TUNING[&"module/harpoon/held_stun"]))
			if enemy.has_trait(Traits.NO_PULL):
				_draw_hero()
			if not _drawing:
				_end()
			return
		_pulling = true
		_go_through()
		if loud:
			Events.sfx.emit(PULL_SOUND, Vector3.INF)
		var way := Shot.flat(enemy.global_position).distance_to(shot.from())
		_left = way / maxf(_speed(), 0.1) + PULL_SLACK

	## The bite killed it: with the passive of it a splash goes off where it fell; the hook comes back along its line.
	func _bitten_to_death() -> void:
		if shot.shaped(SPLASH_THERE) > 0.0:
			_splash(Shot.flat(enemy.global_position))
		if is_instance_valid(look):
			look.reel_in()
			look = null

	## The floor between the hero and the body of the one no pull moves.
	func _gap_to_it() -> float:
		return Shot.flat(enemy.global_position).distance_to(shot.from()) - Shot.body_of(enemy) - Hero.BODY_RADIUS - DRAWN_GAP

	## The hero off to the one no pull moves, to its body; not from a step away, not out of a flight he is in.
	func _draw_hero() -> void:
		var aim := (Shot.flat(enemy.global_position) - shot.from()).normalized()
		var metres := WAY.reach(shot, shot.from(), aim, maxf(_gap_to_it(), 0.0))
		if _gap_to_it() < WAY.least():
			_meet()
		if metres < WAY.least() or shot.hero.is_launching():
			return
		var sec := metres / maxf(Tuning.f(&"module/harpoon/pull_speed", TUNING[&"module/harpoon/pull_speed"]), 0.1)
		shot.hero.launch(aim, metres, sec, Hero.Flight.AS_DASH)
		_pulling = true
		_drawing = true
		_left = sec + PULL_SLACK
		Events.sfx.emit(PULL_SOUND, Vector3.INF)

	## The hero and the one no pull moves are together: he slams into it.
	func _meet() -> void:
		_struck(enemy, Tuning.f(&"module/harpoon/slam", TUNING[&"module/harpoon/slam"]), 0.0)
		if _alive():
			shot.say(MET, Shot.flat(enemy.global_position), enemy)
		if sling != null and _alive():
			sling.take(enemy)

	func _speed() -> float:
		var speed := Tuning.f(&"module/harpoon/pull_speed", TUNING[&"module/harpoon/pull_speed"])
		return speed * HEAVY_PULL if enemy.has_trait(Traits.HALF_PULL) else speed

	## Before him: its stun, and the splash on those round it.
	func _arrive() -> void:
		enemy.clear_knockback()
		shot.stun(enemy, stun)
		var at := Shot.flat(enemy.global_position)
		_splash(at)
		shot.say(PULLED, at, enemy)
		if sling != null and _alive():
			sling.take(enemy)
		_end()

	## The one aimed at stands behind others: its body goes through theirs till it is let go.
	func _go_through() -> void:
		for other in shot.targets():
			if other != enemy and other is Enemy:
				(enemy as Enemy).add_collision_exception_with(other)
				_passed.append(other as Enemy)

	## Those round `at` but the hooked ones thrown off it, a ring on the floor as wide as it reaches.
	func _splash(at: Vector3) -> void:
		shot.traces.ring(at, splash_radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
		for other in shot.targets():
			if other == enemy or hooked.has(other):
				continue
			var off := Shot.flat(other.global_position) - at
			if off.length() <= splash_radius + Shot.body_of(other):
				var away := off.normalized() if off.length() > 0.01 else (at - shot.from()).normalized()
				_struck(other, Tuning.f(&"module/harpoon/splash", TUNING[&"module/harpoon/splash"]), Tuning.f(&"module/harpoon/splash_push", TUNING[&"module/harpoon/splash_push"]), away)

	## A hit of the shot's scale (its overclock, «Накал»'s) as the cast's.
	func _struck(who: Actor, amount: float, push: float, direction: Vector3 = Vector3.ZERO) -> void:
		var way := direction if direction != Vector3.ZERO else (shot.from() - Shot.flat(who.global_position)).normalized()
		shot.strike(who, amount, way, push)

	func _alive() -> bool:
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			return false
		# The Actor's own Health (§11.2): a live target's (Shot.live_targets) is its Health child.
		var health := enemy.health
		return health != null and not health.is_dead()

	func _end() -> void:
		if sling != null:
			sling.coming -= 1
		if is_instance_valid(enemy):
			for other: Variant in _passed:
				if is_instance_valid(other):
					(enemy as Enemy).remove_collision_exception_with(other as Enemy)
		if is_instance_valid(look):
			look.release()
		if loud and is_instance_valid(shot.hero):
			shot.finish(shot.from())
		queue_free()
