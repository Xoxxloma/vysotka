## Rules §8яц.6 (task 59, the author: «у легких атак кажется не хватает какого то
## заключительного удара или наскока на гг / тяжелая атака сильно предсказуема и она
## одна»; «П1 и П2 можно брать», the yank: «да можно добавить»; the critic's package
## П1, `.logs/critic/t59/trio59.md`): the cook finishes what she began.
## - Her ladle's series ends by where the hero is: within the blow from above and a
##   step of the series - that blow (its step taken over its windup); within
##   `boss/cook/lunge_len` - «Выпад»; further - the fan of knives.
## - «Выпад», her own lunge: a red strip `lunge_width` wide from her to him, no longer
##   than lunge_len, filling over `lunge_windup` and following him; at its end the way
##   is taken and she flies along it at `lunge_speed` to its end - a wall, a column or
##   an edge stop her, she never falls; `lunge_damage` and `lunge_push` to whoever is
##   on it (his dash passes, §1); then she stands open `lunge_open`, not stunned - the
##   window of the combo it ends (BossCombos.after).
## - After the blow from above her ladle comes out of the floor: `yank_at` into her
##   window a red arc of `yank_arc` on `yank_range` before her (where the ladle is
##   stuck, she does not turn) for `yank_windup`, then `yank_damage` and `yank_push`
##   to the one standing in it; open to the window's end.
## Each counted in her combos' tally (§7а.11, run_log_bosses). The Boss calls it; no
## class_name: preload("res://enemies/boss_cook.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"boss/cook/lunge_len": 7.0,
	&"boss/cook/lunge_windup": 0.5,
	&"boss/cook/lunge_width": 1.2,
	&"boss/cook/lunge_speed": 28.0,
	&"boss/cook/lunge_damage": 10.0,  # Task 85.3: x0.8 (was 12.0)
	&"boss/cook/lunge_push": 8.0,
	&"boss/cook/lunge_open": 1.2,
	&"boss/cook/yank_at": 0.6,
	&"boss/cook/yank_windup": 0.3,
	&"boss/cook/yank_arc": 120.0,
	&"boss/cook/yank_range": 2.2,
	&"boss/cook/yank_damage": 5.0,  # Task 85.3: x0.8 (was 6.0)
	&"boss/cook/yank_push": 6.0,
}
const LUNGE_TAG := &"lunge"
const YANK_TAG := &"yank"
## Their sounds (task 59, from the files there are: audio/enemy_sfx.gd): «Выпад» a
## whoosh as she flies, a body's ram on whom she hits; the ladle torn out of the floor.
const LUNGE_SOUND := &"cook_lunge"
const LUNGE_HIT_SOUND := &"cook_lunge_hit"
const YANK_SOUND := &"cook_yank"
## The tally's rows (BossCombos.note).
const ENDS := "series_end"
const LUNGE_ROW := "lunge"
const YANK_ROW := "yank"
## A lunge this short of its end is over (m); its time no longer than its way at its
## speed and this (s).
const LUNGE_LEFT := 0.05
const LUNGE_SLACK := 0.15
## Her body on the lunge's way: the bodies she passes through; and none of them is
## shoved off by hers (the hero pushed out of her body would leave the strip unhit).
const THROUGH := Layers.ENEMY_BODY | Layers.PLAYER_BODY

var b: Boss
var _from: Vector3 = Vector3.ZERO
var _length: float = 0.0
var _time: float = 0.0
var _hit: Dictionary[int, bool] = {}
## Whom this lunge hit (the tally's hits and misses).
var _landed: bool = false
## The yank: seconds to its windup, its windup left (-1: none).
var _yank_in: float = -1.0
var _yank_left: float = -1.0


func _init(host: Boss) -> void:
	b = host


# --- the series' end ------------------------------------------------------------

## The blow that ends her ladle's series by where the hero is (§8яц.6).
func series_end() -> StringName:
	var distance := b.distance_to_target()
	var end := Boss.KNIVES
	if distance <= slam_reach():
		end = Boss.SLAM
	elif distance <= b.tune(&"boss/cook/lunge_len"):
		end = Boss.LUNGE
	b.combos.note(ENDS, String(end))
	return end


## How far off her middle the blow from above reaches with a step of the series:
## its circle's far edge (body_radius + 2 slam_radius) and ladle_step.
func slam_reach() -> float:
	return b.body_radius + b.tune(&"boss/cook/slam_radius") * 2.0 + b.tune(&"boss/cook/ladle_step")


## The step of the blow from above over its windup: its circle's middle onto him,
## ladle_step at most (never into him: Boss._ladle_step).
func slam_step() -> float:
	if not b.has_live_target():
		return 0.0
	var short := b.distance_to_target() - (b.body_radius + b.tune(&"boss/cook/slam_radius"))
	return clampf(short, 0.0, b.tune(&"boss/cook/ladle_step"))


# --- «Выпад» ------------------------------------------------------------------------

## Where a lunge from `here` along her aim ends: at the hero (lunge_len at most), or
## short of the first wall, column or edge on its way.
func lunge_end(here: Vector3) -> Vector3:
	var reach := minf(b.distance_to_target(), b.tune(&"boss/cook/lunge_len")) if b.has_live_target() else 0.0
	var from := here + Vector3(0.0, 0.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + b._aim * (reach + b.body_radius), Layers.WORLD | Layers.RAIL)
	query.exclude = [b.get_rid()]
	var found := b.get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return here + b._aim * reach
	var stop := Enemy.flat(found["position"] as Vector3) - b._aim * b.body_radius
	return stop if (stop - here).dot(b._aim) > 0.0 else here


## Its windup: the strip follows him, its fill grows to the blow.
func draw_lunge() -> void:
	if b.has_live_target():
		b._aim = b.direction_to_target()
		b.face(b._aim)
	var here := Enemy.flat(b.global_position)
	var end := lunge_end(here)
	b.telegraph.show_path(here, end, here.lerp(end, b._windup_share()), b.tune(&"boss/cook/lunge_width"))


## The lunge now, along the way its windup ended on.
func start_lunge() -> void:
	_from = Enemy.flat(b.global_position)
	_length = _from.distance_to(lunge_end(_from))
	_time = 0.0
	_hit.clear()
	_landed = false
	b.collision_mask &= ~THROUGH
	b.collision_layer &= ~Layers.ENEMY_BODY
	Events.sfx.emit(LUNGE_SOUND, b.global_position)
	b._figure.lunge(_length / maxf(lunge_speed(), 0.1))
	b.combos.note(LUNGE_ROW, "count")
	b._enter(Boss.State.LUNGE, _length / maxf(lunge_speed(), 0.1) + LUNGE_SLACK)


func tick_lunge(delta: float) -> void:
	var here := Enemy.flat(b.global_position)
	_strike_on(here)
	_time += delta
	var left := _length - here.distance_to(_from)
	if left <= LUNGE_LEFT or b._state_left <= 0.0 or (_time > Boss.CHARGE_SETTLE and b._hit_ahead()):
		_land()
		return
	b.move_velocity = b._aim * minf(lunge_speed(), left / maxf(delta, 0.0001))
	b.face(b._aim)


## Whoever is on the strip where she is now: hit once a lunge, pushed off her way.
func _strike_on(here: Vector3) -> void:
	var half := b.tune(&"boss/cook/lunge_width") * 0.5
	for found in b.player_hurtboxes_near(here, half + Player.BODY_RADIUS):
		var id := found.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		var blow := HitInfo.make(b.tune(&"boss/cook/lunge_damage"), HitInfo.KIND_MELEE, b, b._off_path(found.global_position), b.tune(&"boss/cook/lunge_push"), LUNGE_TAG)
		if found.take_hit(blow):
			_landed = true
			Events.sfx.emit(LUNGE_HIT_SOUND, found.global_position)
			b.combos.note(LUNGE_ROW, "hero_damage", blow.amount)
	for other in b.enemies_in(Telegraph.circle_points(here, half + b.body_radius * 0.5), here + Vector3(0.0, Enemy.EYE_HEIGHT, 0.0)):
		var id := other.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		other.hurtbox.take_hit(HitInfo.make(b.tune(&"boss/cook/lunge_damage"), HitInfo.KIND_MELEE, b, b._off_path(other.global_position), b.tune(&"boss/cook/lunge_push"), LUNGE_TAG))


## Down at the lunge's end: open lunge_open (a combo's window or its next step).
func _land() -> void:
	b.stop()
	body_back()
	b.combos.note(LUNGE_ROW, "hits" if _landed else "misses")
	b.attack = &""
	b._enter(Boss.State.RECOVERY, b.combos.after(b, Boss.LUNGE, b.tune(&"boss/cook/lunge_open")))


## Her body solid again (her lunge over, or cut off by her change).
func body_back() -> void:
	b.collision_mask |= THROUGH
	b.collision_layer |= Layers.ENEMY_BODY


## «Выпад»'s speed now (§7а.5, task 60.4: phase 3 ×boss/phase_3_pace).
func lunge_speed() -> float:
	return b.tune(&"boss/cook/lunge_speed") * b.combos.phase_pace(b)


# --- the ladle's yank -----------------------------------------------------------

## The blow from above has landed: her yank comes yank_at into her window.
func arm_yank() -> void:
	_yank_in = b.tune(&"boss/cook/yank_at")
	_yank_left = -1.0


## Out of her window: no yank.
func cancel() -> void:
	_yank_in = -1.0
	_yank_left = -1.0


func yanking() -> bool:
	return _yank_left >= 0.0


## Each tick of her window (Boss: RECOVERY).
func tick_yank(delta: float) -> void:
	if _yank_in < 0.0 and _yank_left < 0.0:
		return
	# The ladle stuck before her: she stands as the blow left her.
	b.face(b._aim)
	if _yank_in >= 0.0:
		_yank_in -= delta
		if _yank_in > 0.0:
			return
		# The windup from the moment it was due (the tick's overshoot counted in).
		_yank_left = b.tune(&"boss/cook/yank_windup") / b.combos.phase_pace(b) + _yank_in
		_yank_in = -1.0
		Events.sfx.emit(&"boss_windup", b.global_position)
		b._figure._clip(Boss.CLIPS[Boss.LADLE], _yank_left + 0.4)
	else:
		_yank_left -= delta
	if _yank_left > 0.0:
		b.telegraph.show_polygon(_yank_outline(), Telegraph.ALPHA_ZONE)
		return
	_yank_left = -1.0
	b.telegraph.clear()
	_yank_hit()


func _yank_outline() -> PackedVector3Array:
	var half := deg_to_rad(b.tune(&"boss/cook/yank_arc") * 0.5)
	return Telegraph.sweep_outline(Enemy.flat(b.global_position), b._aim, b.tune(&"boss/cook/yank_range") + b.body_radius, half, 0.0)


func _yank_hit() -> void:
	var here := Enemy.flat(b.global_position)
	var half := deg_to_rad(b.tune(&"boss/cook/yank_arc") * 0.5)
	Events.sfx.emit(YANK_SOUND, b.global_position)
	b.combos.note(YANK_ROW, "count")
	for found in b.player_hurtboxes_near(here, b.tune(&"boss/cook/yank_range") + b.body_radius):
		var to := Enemy.flat(found.global_position) - here
		if to.length_squared() > 0.0001 and absf(b._aim.angle_to(to.normalized())) > half:
			continue
		var blow := HitInfo.make(b.tune(&"boss/cook/yank_damage"), HitInfo.KIND_MELEE, b, to.normalized() if to.length() > 0.01 else b._aim, b.tune(&"boss/cook/yank_push"), YANK_TAG)
		if found.take_hit(blow):
			b.combos.note(YANK_ROW, "hits")
			b.combos.note(YANK_ROW, "hero_damage", blow.amount)
