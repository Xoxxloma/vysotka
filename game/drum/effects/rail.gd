## «Гиперболоид» (rules §8яу.32): a beam along the aim through every enemy and wall at once, `module/rail/damage`
## each, no push; a drum's hit, so armour and shield break. Those it struck are stunned for `module/rail/stun` s and burn: `module/rail/burn` a second for
## `module/rail/burn_sec` (§8яяг, drum/wounds.gd), struck again - anew. Overclocked (§8яу.3): its metres ×overclock/area.
## Its own passives turn its shape (§8яяг): it stands and follows the aim, goes in three, backward too, throws aside, burns
## harder. One a passive lets off (Shot.off_hand) leaves no burn and stuns nobody.
## Its look: rail_look.gd, standing - rail_hold_look.gd; its aim: the strip of the beam.
extends ModuleEffect

const SELF := preload("res://drum/effects/rail.gd")
const RAIL_LOOK := preload("res://drum/rail_look.gd")
const HOLD_LOOK := preload("res://drum/rail_hold_look.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const TUNING: Dictionary[StringName, float] = {
	&"module/rail/length": 18.0,
	&"module/rail/width": 1.2,
	&"module/rail/damage": 26.0,
	&"module/rail/stun": 1.2,
	&"module/rail/burn": 2.5,
	&"module/rail/burn_sec": 5.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"module/rail/length": Knob.REACH,
	&"module/rail/width": Knob.REACH,
}
## The words its passives turn its shape by (Shot.shape): it stands for HOLD s and deals BLOWS of BLOW each instead of
## the one, turning after the aim at TURN deg a second; two more beams FAN deg to each side, SIDE_BLOW each while the
## middle one's is `module/rail/damage` and the same share of it standing; its last blow throws aside at PUSH m/s; it
## burns BURN a second in place of `module/rail/burn`; one more beam goes backward, BACK its blow.
const HOLD := &"hold"
const BLOWS := &"blows"
const BLOW := &"blow"
const TURN := &"turn"
const FAN := &"fan"
const SIDE_BLOW := &"side_blow"
const PUSH := &"push"
const BURN := &"burn"
const BACK := &"back"
## The beam that stands, humming as long as it does.
const HUM_SOUND := &"rail_hum_loop"
## Its word for them (Shot.say): a beam of the shot has dealt its last blow, `at` its far end.
const SPENT := &"spent"


## One beam of a shot at a blow of it.
class Beam:
	extends RefCounted

	var aim: Vector3
	var damage: float


## The beams that stand now (HOLD), gone ones too till the next one.
var _standing: Array[Standing] = []


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func new_room() -> void:
	for standing: Standing in _standing:
		if is_instance_valid(standing):
			standing.queue_free()
	_standing.clear()


func cast(shot: Shot) -> void:
	var aim := shot.toward_aim_point()
	if shot.shaped(HOLD) > 0.0:
		var standing := Standing.new()
		standing.name = "RailStanding"
		standing.shot = shot
		standing.aim = aim
		_standing = _standing.filter(is_instance_valid)
		_standing.append(standing)
		shot.stage.add_child(standing)
		return
	var from := shot.from()
	for beam in beams(shot, aim):
		RAIL_LOOK.spawn(shot.stage, shot.hero.global_position, shot.hero.global_position + beam.aim * length_of(shot), width_of(shot))
	blow(shot, from, aim, true)
	shot.finish(from + aim * length_of(shot))


func aim_form(shot: Shot) -> Form:
	return Form.strip(shot.toward_aim_point(), length_of(shot), width_of(shot))


static func length_of(shot: Shot) -> float:
	return shot.tune(&"module/rail/length", TUNING[&"module/rail/length"])


static func width_of(shot: Shot) -> float:
	return shot.tune(&"module/rail/width", TUNING[&"module/rail/width"])


## The shot's beams along `aim`, the middle one first.
static func beams(shot: Shot, aim: Vector3) -> Array[Beam]:
	var whole := Tuning.f(&"module/rail/damage", TUNING[&"module/rail/damage"])
	var share := shot.shaped(BLOW) / whole if shot.shaped(BLOW) > 0.0 and whole > 0.0 else 1.0
	var out: Array[Beam] = [_beam(aim, whole * share)]
	if shot.shaped(FAN) > 0.0:
		for turn: float in [-1.0, 1.0]:
			out.append(_beam(aim.rotated(Vector3.UP, deg_to_rad(shot.shaped(FAN)) * turn), shot.shaped(SIDE_BLOW) * share))
	if shot.shaped(BACK) > 0.0:
		out.append(_beam(-aim, shot.shaped(BACK) * share))
	return out


## Somebody stands on a beam of the shot from `from` along `aim`.
static func any_on(shot: Shot, from: Vector3, aim: Vector3) -> bool:
	return shot.targets().any(func(enemy: Actor) -> bool: return Shot.off_line(from, aim, length_of(shot), enemy) <= width_of(shot) * 0.5)


static func _beam(aim: Vector3, damage: float) -> Beam:
	var beam := Beam.new()
	beam.aim = aim
	beam.damage = damage
	return beam


## One blow of the shot from `from` along `aim`: each on the line of a beam struck by the first of them; the `last` one
## throws aside.
static func blow(shot: Shot, from: Vector3, aim: Vector3, last: bool) -> void:
	var length := length_of(shot)
	var half := width_of(shot) * 0.5
	var all := beams(shot, aim)
	var push := shot.shaped(PUSH) if last else 0.0
	for enemy in shot.targets():
		for beam in all:
			if Shot.off_line(from, beam.aim, length, enemy) > half:
				continue
			RAIL_LOOK.pierce(shot.stage, enemy.global_position)
			if shot.strike(enemy, beam.damage, _aside(from, beam.aim, enemy) if push > 0.0 else beam.aim, push) and shot.off_hand.is_empty():
				_burn(shot, enemy)
				shot.stun(enemy, Tuning.f(&"module/rail/stun", TUNING[&"module/rail/stun"]))
			break
	if last:
		for beam in all:
			shot.say(SPENT, from + beam.aim * length)


static func _burn_per_sec(shot: Shot) -> float:
	return shot.shaped(BURN) if shot.shaped(BURN) > 0.0 else Tuning.f(&"module/rail/burn", TUNING[&"module/rail/burn"])


func blow_of(shot: Shot, _own: float) -> float:
	return beams(shot, Vector3.FORWARD)[0].damage


func says(number: StringName, shot: Shot) -> float:
	return _burn_per_sec(shot) * shot.scale * shot.damage * PlayerDamage.scale() if number == &"chamber_burn" else NAN


## The one burn of the shot's chamber on `enemy`: its passive's in the place of its own.
static func _burn(shot: Shot, enemy: Actor) -> void:
	WOUNDS.lay(enemy, shot.id, shot, _burn_per_sec(shot), Tuning.f(&"module/rail/burn_sec", TUNING[&"module/rail/burn_sec"]), WOUNDS.LOOK.Kind.FIRE)


## The way off the line for `enemy`: to the side it stands on; dead on it - its own.
static func _aside(from: Vector3, aim: Vector3, enemy: Actor) -> Vector3:
	var side := Vector3(-aim.z, 0.0, aim.x)
	var off := side.dot(Shot.flat(enemy.global_position) - from)
	if absf(off) < Shot.POINT_BLANK:
		return side if enemy.appearance % 2 == 0 else -side
	return side * signf(off)


## A beam that stands (HOLD): from the hero wherever he goes, after his aim; frees itself.
class Standing:
	extends Node

	var shot: Shot
	var aim: Vector3
	var _age := 0.0
	var _dealt := 0
	var _look: HOLD_LOOK

	func _ready() -> void:
		_look = HOLD_LOOK.new()
		add_child(_look)
		_look.begin(shot.hero)
		Events.sfx_loop.emit(HUM_SOUND, _look, true)  # Gone with it.
		_step(0.0)

	func _physics_process(delta: float) -> void:
		if not shot.is_live():
			queue_free()
			return
		_step(delta)

	func _step(delta: float) -> void:
		var hold := shot.shaped(HOLD)
		var blows := maxi(roundi(shot.shaped(BLOWS)), 1)
		var turn := deg_to_rad(shot.shaped(TURN)) * delta
		aim = aim.rotated(Vector3.UP, clampf(aim.signed_angle_to(shot.toward_aim_point(), Vector3.UP), -turn, turn)).normalized()
		_age += delta
		var ways: Array[Vector3] = []
		for beam in SELF.beams(shot, aim):
			ways.append(beam.aim)
		_look.point(ways, SELF.length_of(shot), SELF.width_of(shot))
		if _dealt < blows and _age >= hold * _dealt / blows:
			_dealt += 1
			_look.beat()
			SELF.blow(shot, shot.from(), aim, _dealt == blows)
		if _age >= hold:
			_look.go()
			shot.finish(shot.from() + aim * SELF.length_of(shot))
			queue_free()
