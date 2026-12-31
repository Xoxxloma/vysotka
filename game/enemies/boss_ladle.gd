## The cook's ladle and knives (§7а.4, §8яд.7): her series of quick blows in an arc before her, each with a step
## on to the hero, the blow from above in a circle before her, the fan of knives. The Boss holds it (ladle) and
## gives it her aim; it sees her as an Enemy (her body, her knobs, her target) (engineering §14, П1). No class_name.
extends RefCounted

## The cook (§7а.3-4) - quick, presses close: the ladle's series (3-4 blows in an arc before her) and its blow from
## above (a circle before her; the ladle stuck in the floor after: the window); the fan of knives.
const TUNING: Dictionary[StringName, float] = {
	&"boss/cook/ladle_hits_min": 3.0,
	&"boss/cook/ladle_hits_max": 4.0,
	## §8яд.7: the series' first blow after 0.3 s, the rest 0.2 s apart, each with a step of 0.7 m on to the hero
	## (she turns to him between).
	&"boss/cook/ladle_windup": 0.3,
	&"boss/cook/ladle_between": 0.2,
	&"boss/cook/ladle_step": 0.7,
	&"boss/cook/ladle_damage": 5.0,
	&"boss/cook/ladle_arc": 90.0,
	&"boss/cook/ladle_range": 1.9,  # §8ян.8: to the x1.5 ladle's end (2.75 m from her middle)
	## §8ян.8: the ladle's model this many times, not her.
	&"boss/cook/ladle_scale": 1.5,
	&"boss/cook/slam_windup": 0.5,
	&"boss/cook/slam_damage": 10.0,
	&"boss/cook/slam_radius": 1.2,
	&"boss/cook/slam_stuck": 1.0,
	&"boss/cook/knives_windup": 0.5,
	&"boss/cook/knives_count": 7.0,
	&"boss/cook/knives_fan": 70.0,
	&"boss/cook/knives_damage": 6.0,
	&"boss/cook/knives_speed": 18.0,
	&"boss/cook/knives_recover": 0.8,
}
const LADLE_TAG := &"ladle"
const SLAM_TAG := &"slam"
## Not closer to the hero than this past their bodies (m): the ladle's step.
const STEP_GAP := 0.35
## The knives fly from her front, this far beyond her body, each along its line of the fan - not from the
## ladle's hand, which her walk may hold behind her back (the edge knives were lost in a block behind her) - at
## this height.
const KNIFE_FRONT := 0.2
const KNIFE_HEIGHT := 1.3

var _body: Enemy
var _rng: RandomNumberGenerator
## Blows of the series still to come before the blow from above.
var _series_left: int = 0
## What is left of the ladle's step in this windup (m) and its speed.
var _step_left: float = 0.0
var _step_speed: float = 0.0


func _init(body: Enemy, rng: RandomNumberGenerator) -> void:
	_body = body
	_rng = rng


## Blows of the ladle's series still to come.
func series_left() -> int:
	return _series_left


## The windup of a blow of the series: the full one before its first only (§8яд.7), its count drawn then.
func ladle_windup() -> float:
	if _series_left > 0:
		return _body.tune(&"boss/cook/ladle_between")
	_series_left = _rng.randi_range(roundi(_body.tune(&"boss/cook/ladle_hits_min")), roundi(_body.tune(&"boss/cook/ladle_hits_max")))
	return _body.tune(&"boss/cook/ladle_windup")


## §8яд.7: each blow of the series a step of `boss/cook/ladle_step` (a combo's first blow `length`, §7а.12) on to
## the hero over `seconds` of its windup - never into him (STEP_GAP past bodies).
func step(seconds: float, length: float = -1.0) -> void:
	if not _body.has_live_target():
		_step_left = 0.0
		return
	var room_left := _body.distance_to_target() - _body.body_radius - Hero.BODY_RADIUS - STEP_GAP
	_step_left = clampf(minf(_body.tune(&"boss/cook/ladle_step") if length < 0.0 else length, room_left), 0.0, 10.0)
	_step_speed = _step_left / maxf(seconds, 0.05)


func stepping() -> bool:
	return _step_left > 0.0


## Her velocity this tick of the step, along `aim`.
func tick_step(delta: float, aim: Vector3) -> Vector3:
	var move := minf(_step_speed * delta, _step_left)
	_step_left -= move
	return aim * (move / maxf(delta, 0.0001))


## The arc of a blow of the ladle before her along `aim`.
func draw_ladle(telegraph: Telegraph, aim: Vector3) -> void:
	var half := deg_to_rad(_body.tune(&"boss/cook/ladle_arc") * 0.5)
	telegraph.show_polygon(Telegraph.sweep_outline(Flat.of(_body.global_position), aim, _body.tune(&"boss/cook/ladle_range") + _body.body_radius, half, 0.0), Telegraph.ALPHA_ZONE)


## A blow of the series along `aim`: whom its arc finds; one blow fewer to come.
func strike_ladle(aim: Vector3) -> void:
	var here := Flat.of(_body.global_position)
	var half := deg_to_rad(_body.tune(&"boss/cook/ladle_arc") * 0.5)
	for found in _body.player_hurtboxes_near(here, _body.tune(&"boss/cook/ladle_range") + _body.body_radius):
		var to := Flat.of(found.global_position) - here
		if to.length_squared() < 0.0001 or absf(aim.angle_to(to.normalized())) <= half:
			found.take_hit(HitInfo.make(_body.tune(&"boss/cook/ladle_damage"), HitInfo.KIND_MELEE, _body, to.normalized(), 0.0, LADLE_TAG))
	_series_left -= 1


## The circle the blow from above lands in, before her along `aim`.
func slam_centre(aim: Vector3) -> Vector3:
	return Flat.of(_body.global_position) + aim * (_body.body_radius + _body.tune(&"boss/cook/slam_radius"))


func draw_slam(telegraph: Telegraph, aim: Vector3) -> void:
	telegraph.show_circle(slam_centre(aim), _body.tune(&"boss/cook/slam_radius"), 0.0)


func strike_slam(aim: Vector3) -> void:
	var centre := slam_centre(aim)
	for found in _body.player_hurtboxes_near(centre, _body.tune(&"boss/cook/slam_radius")):
		var to := Flat.of(found.global_position) - centre
		found.take_hit(HitInfo.make(_body.tune(&"boss/cook/slam_damage"), HitInfo.KIND_MELEE, _body, to.normalized() if to.length() > 0.01 else aim, 0.0, SLAM_TAG))


## The knives' lines of the fan along `aim`.
func knife_directions(aim: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(_body.tune(&"boss/cook/knives_count")), 1)
	var fan := deg_to_rad(_body.tune(&"boss/cook/knives_fan"))
	for i in count:
		var share := 0.5 if count == 1 else float(i) / (count - 1)
		out.append(aim.rotated(Vector3.UP, lerpf(-fan * 0.5, fan * 0.5, share)))
	return out


## Where on the floor the knife thrown along `direction` starts: in
## front of her, KNIFE_FRONT beyond her body, on its own line of the fan.
func knife_start(direction: Vector3) -> Vector3:
	return Flat.of(_body.global_position) + direction * (_body.body_radius + KNIFE_FRONT)


func draw_knives(telegraph: Telegraph, aim: Vector3) -> void:
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for direction in knife_directions(aim):
		var start := knife_start(direction)
		starts.append(start)
		ends.append(start + direction * 8.0)
	telegraph.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)


## The fan of knives along `aim`, snatched from her belt with her free hand, thrown out of her front.
func throw_knives(aim: Vector3) -> void:
	var exclude: Array[RID] = [_body.get_rid()]
	if _body.hurtbox != null:
		exclude.append(_body.hurtbox.get_rid())
	for direction in knife_directions(aim):
		var knife := BossKnife.new()
		knife.setup(_body, knife_start(direction) + Vector3(0.0, KNIFE_HEIGHT, 0.0), direction, _body.tune(&"boss/cook/knives_speed"), _body.tune(&"boss/cook/knives_damage"), exclude, Rivet.room_of(_body))
		_body.get_parent().add_child(knife)
