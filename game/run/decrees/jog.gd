## Rules §8ям.11 (task 31.16, the author's tasks/31_roomds.md): «Бег трусцой»,
## tier 2 on. While the room fights the hero must not stand idle:
## - idle - slower than IDLE_SPEED 0.5 m/s and doing nothing; idle longer than
##   `decree/jog_grace` 0.5 s (31.16b, question 46: was 1 s - a fighter's stands
##   are shorter, 22 rooms gave 0 harm) he takes `decree/jog_dps` 3 a second, a
##   hazard's harm (no source: never the mark's +25 %), in JOG_TICK ticks;
## - the trail (31.16b): where he stood burning (a circle of TRAIL_RADIUS) burns on
##   `decree/jog_trail_sec` 2 s after he left it - the same harm if he comes back
##   into it (not on his way off it), the same hot floor cooling;
## - not idle: the strong strike's windup and blow, the fists' series, the grab
##   (holding) and the throw, a shot of the drum, a stun, E (a pick-up, a talk) -
##   and BUSY_AFTER 0.3 s after each;
## - from HEAT_SHARE of the grace idle the floor under him heats: a spot from a
##   dark amber to the danger's red with a haze over it (HeatLook);
## - the enemies as ever;
## - its record: the harm of standing (§8ям.5: idle_damage), the trail's of it
##   (trail_damage).
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	&"decree/jog_grace": 0.5,
	&"decree/jog_dps": 3.0,
	&"decree/jog_trail_sec": 2.0,
}
const IDLE_SPEED := 0.5
const BUSY_AFTER := 0.3
## The floor under him warms from this share of the grace (it was 0.5 s of 1).
const HEAT_SHARE := 0.5
## The trail's circle (31.16b: «круг 1 м») and the most of them at once.
const TRAIL_RADIUS := 1.0
const TRAILS_MOST := 6
## The harm comes in ticks this long (a hazard's: the hurt's sound not every frame).
const JOG_TICK := 0.5
const TAG := &"jog"
const STRIKE_PATH := ^"WeaponMount/Strike"
const GRAB_PATH := ^"WeaponMount/Grab"
## The spot under him: its radius, its height over the floor, its colours (a
## dark amber, then the danger's red once it burns).
const SPOT_RADIUS := 0.65
const SPOT_LIFT := 0.03
const SPOT_WARM := Color(0.34, 0.16, 0.04, 0.7)
const SPOT_HOT := Color(Palette.DANGER, 0.8)
## The haze over the spot: its size, how high its middle stands.
const HAZE_SIZE := Vector2(1.3, 1.6)
const HAZE_HEIGHT := 0.85
const HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 centre = UV - vec2(0.5);
	float fall = clamp(1.0 - length(centre * vec2(1.6, 1.1)) * 1.6, 0.0, 1.0);
	float wave = sin(UV.y * 38.0 - TIME * 9.0) * 0.6 + sin(UV.x * 21.0 + TIME * 5.0) * 0.4;
	vec2 shift = vec2(wave, wave * 0.4) * 0.007 * strength * fall;
	ALBEDO = texture(screen, SCREEN_UV + shift).rgb;
	ALPHA = fall * strength;
}
"""

## Seconds he has stood idle now; of being busy still; the harm to give.
var idle: float = 0.0
var _busy_left: float = 0.0
var _harm_clock: float = 0.0
var _spot: MeshInstance3D
var _spot_paint: StandardMaterial3D
var _haze: MeshInstance3D
var _haze_paint: ShaderMaterial
## Where he stands burning now (INF: he does not); the trails left: {at, left,
## spot, paint} - their spots kept for the next ones.
var _burn_at: Vector3 = Vector3.INF
var _trails: Array[Dictionary] = []


static func own_tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func begin() -> void:
	counters["idle_damage"] = 0.0
	counters["trail_damage"] = 0.0
	for key: StringName in TUNING_OWN:
		own_tuned(key)
	_build_look()
	for pair: Array in [[Events.player_swung, _busy], [Events.player_dash_struck, _busy_one], [Events.grab_started, _busy_one],
			[Events.enemy_thrown, _busy_one], [Events.drum_fired, _busy_one], [Events.strike_struck, _busy_one],
			[Events.module_picked, _busy_one], [Events.player_stunned, _busy_one]]:
		var heard: Signal = pair[0]
		if not heard.is_connected(pair[1]):
			heard.connect(pair[1])


func end() -> void:
	for pair: Array in [[Events.player_swung, _busy], [Events.player_dash_struck, _busy_one], [Events.grab_started, _busy_one],
			[Events.enemy_thrown, _busy_one], [Events.drum_fired, _busy_one], [Events.strike_struck, _busy_one],
			[Events.module_picked, _busy_one], [Events.player_stunned, _busy_one]]:
		var heard: Signal = pair[0]
		if heard.is_connected(pair[1]):
			heard.disconnect(pair[1])
	super()


func tick(delta: float) -> void:
	var hero := player as Node3D
	if not is_instance_valid(hero):
		return
	_busy_left = maxf(_busy_left - delta, 0.0)
	if _acting(hero):
		_busy_left = BUSY_AFTER
	var body := hero as CharacterBody3D
	var speed := Vector2(body.velocity.x, body.velocity.z).length() if body != null else 0.0
	if speed > IDLE_SPEED or _busy_left > 0.0:
		idle = 0.0
	else:
		idle += delta
	var grace := maxf(own_tuned(&"decree/jog_grace"), 0.0)
	var burning := idle > grace
	if burning:
		_burn_at = Vector3(hero.global_position.x, 0.0, hero.global_position.z)
	elif _burn_at.is_finite():
		# He left the spot he burned on: it burns on.
		_leave_trail(_burn_at)
		_burn_at = Vector3.INF
	var on_trail := _tick_trails(hero, delta)
	if burning or on_trail:
		_harm_clock += delta
		while _harm_clock >= JOG_TICK:
			_harm_clock -= JOG_TICK
			_harm(hero, own_tuned(&"decree/jog_dps") * JOG_TICK, on_trail and not burning)
	elif idle <= 0.0:
		_harm_clock = 0.0
	_show_heat(hero, grace)


func cleared() -> void:
	idle = 0.0
	_burn_at = Vector3.INF
	for trail in _trails:
		trail["left"] = 0.0
		(trail["spot"] as MeshInstance3D).visible = false
	_show_heat(player as Node3D, 1.0)


## A trail at `at` for decree/jog_trail_sec (a spot of the gone ones reused).
func _leave_trail(at: Vector3) -> void:
	var seconds := maxf(own_tuned(&"decree/jog_trail_sec"), 0.0)
	if seconds <= 0.0:
		return
	var trail: Dictionary = {}
	for one in _trails:
		if float(one["left"]) <= 0.0:
			trail = one
			break
	if trail.is_empty():
		if _trails.size() >= TRAILS_MOST:
			trail = _trails[0]
			for one in _trails:
				if float(one["left"]) < float(trail["left"]):
					trail = one
		else:
			var made := _new_spot("JogTrail%d" % _trails.size(), TRAIL_RADIUS)
			trail = {"spot": made[0], "paint": made[1]}
			_trails.append(trail)
	trail["at"] = at
	trail["left"] = seconds
	trail["total"] = seconds
	# It burns him once he has come back: not on his way off it.
	trail["armed"] = false


## The trails cooling; true when he stands on one still hot.
func _tick_trails(hero: Node3D, delta: float) -> bool:
	var on := false
	var here := Vector2(hero.global_position.x, hero.global_position.z)
	for trail in _trails:
		var left := float(trail["left"])
		var spot := trail["spot"] as MeshInstance3D
		if left <= 0.0:
			spot.visible = false
			continue
		left = maxf(left - delta, 0.0)
		trail["left"] = left
		var at: Vector3 = trail["at"]
		var inside := here.distance_to(Vector2(at.x, at.z)) <= TRAIL_RADIUS
		if not inside:
			trail["armed"] = true
		elif left > 0.0 and bool(trail["armed"]):
			on = true
		var share := left / maxf(float(trail["total"]), 0.01)
		spot.visible = left > 0.0
		spot.global_position = Vector3(at.x, SPOT_LIFT, at.z)
		var colour := SPOT_WARM.lerp(SPOT_HOT, share)
		colour.a *= share
		(trail["paint"] as StandardMaterial3D).albedo_color = colour
	return on


## The trails' state (tests): [{at, left}] of the ones still hot.
func trails() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for trail in _trails:
		if float(trail["left"]) > 0.0:
			out.append({"at": trail["at"], "left": trail["left"]})
	return out


## True while he does something that counts (not idle) - the strike's windup,
## the grab held, a stun, E held.
func _acting(hero: Node3D) -> bool:
	var strike := hero.get_node_or_null(STRIKE_PATH) as Strike
	if strike != null and (strike.is_winding_up() or strike.is_aiming()):
		return true
	var grab := hero.get_node_or_null(GRAB_PATH)
	if grab != null and grab.has_method(&"is_holding") and bool(grab.call(&"is_holding")):
		return true
	if hero.has_method(&"is_stunned") and bool(hero.call(&"is_stunned")):
		return true
	return InputMap.has_action(&"interact") and Input.is_action_pressed(&"interact")


func _busy() -> void:
	_busy_left = BUSY_AFTER
	idle = 0.0


func _busy_one(_what: Variant = null) -> void:
	_busy()


func _harm(hero: Node3D, amount: float, of_trail: bool = false) -> void:
	var box := hero.get(&"hurtbox") as Hurtbox
	if box == null or amount <= 0.0:
		return
	var health := hero.get(&"health") as Health
	var before := health.hp if health != null else 0.0
	box.take_hit(HitInfo.make(amount, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, TAG))
	if health != null:
		count("idle_damage", maxf(before - health.hp, 0.0))
		if of_trail:
			count("trail_damage", maxf(before - health.hp, 0.0))


## The spot under him and the haze: from HEAT_SHARE of the grace idle warm, to the red at its end.
func _show_heat(hero: Node3D, grace: float) -> void:
	if _spot == null:
		return
	var heat := _heat_of(grace)
	_spot.visible = heat >= 0.0 and is_instance_valid(hero)
	_haze.visible = _spot.visible
	if not _spot.visible:
		return
	var at := Vector3(hero.global_position.x, SPOT_LIFT, hero.global_position.z)
	_spot.global_position = at
	_haze.global_position = at + Vector3(0.0, HAZE_HEIGHT, 0.0)
	var colour := SPOT_WARM.lerp(SPOT_HOT, heat)
	if idle > grace:
		colour.a *= 0.8 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 3.0)
	_spot_paint.albedo_color = colour
	_haze_paint.set_shader_parameter(&"strength", lerpf(0.35, 1.0, heat))


## The heat's share now (tests): -1 none, 0 warm .. 1 the red.
func heat() -> float:
	return _heat_of(maxf(own_tuned(&"decree/jog_grace"), 0.0))


func _heat_of(grace: float) -> float:
	var from := grace * HEAT_SHARE
	return clampf((idle - from) / maxf(grace - from, 0.01), 0.0, 1.0) if idle >= from else -1.0


func spot() -> MeshInstance3D:
	return _spot


func _build_look() -> void:
	var made := _new_spot("JogHeat", SPOT_RADIUS)
	_spot = made[0]
	_spot_paint = made[1]
	_haze = MeshInstance3D.new()
	_haze.name = "JogHaze"
	var quad := QuadMesh.new()
	quad.size = HAZE_SIZE
	_haze.mesh = quad
	var shader := Shader.new()
	shader.code = HAZE_SHADER
	_haze_paint = ShaderMaterial.new()
	_haze_paint.shader = shader
	_haze.material_override = _haze_paint
	_haze.top_level = true
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.visible = false
	own(_haze, self)


## A hot spot of the floor (the one under him, a trail's): [mesh, its paint].
func _new_spot(spot_name: String, radius: float) -> Array:
	var spot := MeshInstance3D.new()
	spot.name = spot_name
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 32
	spot.mesh = disc
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = SPOT_WARM
	spot.material_override = paint
	spot.top_level = true
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot.visible = false
	own(spot, self)
	return [spot, paint]
