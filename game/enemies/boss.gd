## The boss of tier 1, the Triple-Faced (rules §7а, D-043): a woman of the Bottom
## whose botched augmentation fused three people in her - the cook, the cleaner,
## the concierge. She cannot be killed: at 0 % she glitches and falls down the
## rubbish chute (Events.boss_fell), and waits for the next run.
##
## A stand-in for now with the design of the author (§7а.6): a capsule larger
## than the brute, her head a drum of the three faces that turns 120 degrees in
## the glitch (the active face forward, its eyes lit red), the tool of the active
## persona in her hand, the other two at her belt and on her back, the word over her.
##
## Her persona changes at 75, 50 and 25 % of her health (which also sets the
## timer back) and every `boss/switch_sec`, to one of the other two at random.
## Before it, the violet glitch of psychosis, on her body alone (§7а.3): for
## `boss/glitch_sec` she is stunned and takes `boss/glitch_damage` times the
## damage. A stun (the drum's stun and discharge, a body thrown at her) does not
## stun her: it takes `boss/stun_cut` off the time to her next change.
##
## Her blows (§7а.4), each with its red telegraph on the floor and a pause after
## it (`boss/recover_*`); hitting her in her windup does not break it:
## - the cook: boiling water in a cone; a fan of knives; a hazard near the hero
##   set off (it goes off as when broken, §2а);
## - the cleaner: a wide sweep of the mop round her; water spilt in puddles; a
##   blow on the switchboard - the current through every puddle, on anyone in it;
## - the concierge: the tenants called through the room's doors (a scream first,
##   §7а: the alarm is only its sound), once a persona; a third of the room locked
##   off by a grate.
class_name Boss
extends Enemy

signal persona_changed(persona: StringName, reason: StringName)
signal glitch_started
## The scream before the tenants come (§7а: the alarm is a sound only).
signal alarm_raised
signal fell

enum State { IDLE, CHASE, WINDUP, RECOVERY, GLITCH, FALLING }

const ROLE := &"boss"
const COOK := &"cook"
const CLEANER := &"cleaner"
const CONCIERGE := &"concierge"
const PERSONAS: Array[StringName] = [COOK, CLEANER, CONCIERGE]
const TITLES: Dictionary[StringName, String] = {COOK: "КУХАРКА", CLEANER: "УБОРЩИЦА", CONCIERGE: "КОНСЬЕРЖ"}
const BOIL := &"boil"
const KNIVES := &"knives"
const IGNITE := &"ignite"
const MOP := &"mop"
const WATER := &"water"
const PANEL := &"panel"
const TENANTS := &"tenants"
const LOCK := &"lock"
const ATTACKS: Dictionary[StringName, Array] = {
	COOK: [BOIL, KNIVES, IGNITE], CLEANER: [MOP, WATER, PANEL], CONCIERGE: [TENANTS, LOCK],
}
const THRESHOLDS: Array[float] = [0.75, 0.5, 0.25]
const REASON_START := &"start"
const REASON_HEALTH := &"health"
const REASON_TIMER := &"timer"
const BOIL_TAG := &"boil"
const MOP_TAG := &"mop"
const SHOCK_TAG := &"shock"
const TENANT_META := &"tenant"

const TUNING: Dictionary[StringName, float] = {
	&"boss/hp": 900.0,
	&"boss/speed": 3.2,
	&"boss/switch_sec": 25.0,
	&"boss/glitch_sec": 1.75,
	&"boss/glitch_damage": 1.5,
	&"boss/stun_cut": 5.0,
	&"boss/recover_boil": 0.8,
	&"boss/recover_knives": 0.8,
	&"boss/recover_mop": 1.2,
	&"boss/recover": 1.0,
	&"boss/boil_angle": 70.0,
	&"boss/boil_range": 5.0,
	&"boss/boil_windup": 0.8,
	&"boss/boil_damage": 18.0,
	&"boss/knife_count": 5.0,
	&"boss/knife_fan": 60.0,
	&"boss/knife_windup": 0.6,
	&"boss/knife_damage": 8.0,
	&"boss/knife_speed": 14.0,
	&"boss/ignite_range": 4.0,
	&"boss/ignite_windup": 1.2,
	&"boss/mop_radius": 3.5,
	&"boss/mop_windup": 0.9,
	&"boss/mop_damage": 20.0,
	&"boss/mop_push": 12.0,
	&"boss/water_min": 3.0,
	&"boss/water_max": 4.0,
	&"boss/water_radius": 2.0,
	&"boss/water_sec": 12.0,
	&"boss/water_windup": 0.8,
	&"boss/shock_windup": 1.0,
	&"boss/shock_damage": 15.0,
	&"boss/shock_stun": 0.5,
	&"boss/tenants_min": 4.0,
	&"boss/tenants_max": 6.0,
	&"boss/alarm_sec": 1.0,
	&"boss/lock_windup": 1.0,
	&"boss/lock_sec": 8.0,
	&"boss/fall_glitch": 1.5,
	## §7а.7, the change of persona within the glitch (1.75 s): the shudder of
	## the drum, its turn with an overshoot, the new eyes lighting; the finale.
	&"boss/anim_shudder_end": 0.3,
	&"boss/anim_shudder_deg": 8.0,
	&"boss/anim_shudder_count": 4.0,
	&"boss/anim_turn_end": 0.9,
	&"boss/anim_overshoot_deg": 135.0,
	&"boss/anim_eyes_end": 1.4,
	&"boss/anim_blink": 0.2,
	&"boss/anim_bend_deg": 14.0,
	&"boss/anim_spins": 2.5,
}
## The finale: how fast she is dragged to the chute, how long she sinks.
const FALL_SPEED := 7.0
const SINK_SEC := 0.8
## She comes this near the hero for a blow at hand.
const NEAR_SHARE := 0.8
## The tenants come in this long (EntryPoint's walk in).
const TENANT_ENTRY_SEC := 1.2
const COLOR_GLITCH := Palette.GLITCH
const COLOR_WORD := Color(0.95, 0.95, 0.95)
const COLOR_THING := Color(0.55, 0.55, 0.58)
const KNIFE_HEIGHT := 1.3
const GRATE_THICKNESS := 0.3

var state: State = State.IDLE
var persona: StringName = COOK
var attack: StringName = &""
var telegraph: Telegraph
var tenants_called: bool = false

var _state_left: float = 0.0
var _switch_left: float = 0.0
var _thresholds_passed: int = 0
var _aim: Vector3 = Vector3.FORWARD
var _ignite_target: EnvTarget
var _puddle_spots: Array[Vector3] = []
var _grate_rect: Rect2 = Rect2()
var _fall_to: Vector3 = Vector3.INF
var _sinking: float = 0.0
var _body_material: StandardMaterial3D
var _word: Label3D
var _rng := RandomNumberGenerator.new()
var _glitch_reason: StringName = REASON_TIMER
var _next_persona: StringName = &""
## The third of the room the grate closes (drawn in its windup).
var _closed_rect: Rect2 = Rect2()


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	telegraph = make_telegraph()
	health.pre_hit = _pre_hit
	_rng.randomize()
	var mesh := get_node_or_null(^"Visual/Mesh") as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		_body_material = (mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() if mesh.mesh.surface_get_material(0) != null else StandardMaterial3D.new()
		mesh.material_override = _body_material
		# After a hit flash Enemy puts back the material it found at its _ready:
		# hers, so her paint (and the glitch's violet) stays.
		_normal_material = _body_material
	_word = Label3D.new()
	_word.name = "Word"
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	_word.font_size = 64
	_word.outline_size = 12
	_word.pixel_size = 0.01
	_word.position = Vector3(0.0, 3.9, 0.0)
	add_child(_word)
	_build_look()
	var first := PERSONAS[_rng.randi_range(0, PERSONAS.size() - 1)]
	_turn_head(first, true)
	_become(first, REASON_START)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"boss/hp")


func _knockback_scale() -> float:
	return 0.0


func can_be_grabbed() -> bool:
	return false


func stops_thrown() -> bool:
	return true


## Her weapon, the tool in her hand (§7а.6): where it is on the floor. Each blow
## comes from it.
func weapon_point() -> Vector3:
	var tool: Node3D = _tools.get(persona)
	if tool == null or not tool.is_inside_tree():
		return flat(global_position)
	return flat(tool.global_position)


## Seconds to her next change by the timer.
func switch_left() -> float:
	return maxf(_switch_left, 0.0)


func is_glitching() -> bool:
	return state == State.GLITCH


func glitch_left() -> float:
	return maxf(_state_left, 0.0) if state == State.GLITCH else 0.0


func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func is_falling() -> bool:
	return state == State.FALLING


## Starts blow `blow` now, its windup first (for the tests and the F1 panel).
func perform(blow: StringName) -> void:
	attack = blow
	_windup(blow)


## Becomes persona `who` now, no glitch (for the tests and the F1 panel).
func become(who: StringName) -> void:
	_become(who, REASON_START)
	_enter(State.RECOVERY, tune(&"boss/recover"))


## A stun does not stun her: it brings her next change nearer (§7а.3).
func stun(seconds: float) -> void:
	if seconds <= 0.0 or health == null or health.is_dead() or state == State.FALLING or state == State.GLITCH:
		return
	_switch_left -= tune(&"boss/stun_cut")


## Her say before damage: x`boss/glitch_damage` in the glitch; at 0 % she
## does not die but falls (the finale); nothing while she falls.
func _pre_hit(hit: HitInfo) -> bool:
	if state == State.FALLING:
		return false
	if state == State.GLITCH:
		hit.amount *= tune(&"boss/glitch_damage")
	if hit.amount >= health.hp:
		hit.amount = maxf(health.hp - 0.01, 0.0)
		_begin_fall()
		return hit.amount > 0.0
	return true


func _on_hit_taken(_hit: HitInfo) -> void:
	# A threshold of her health crossed: the glitch, then the change.
	if state == State.GLITCH or state == State.FALLING:
		return
	var share := health.hp / maxf(health.max_hp, 1.0)
	if _thresholds_passed < THRESHOLDS.size() and share <= THRESHOLDS[_thresholds_passed]:
		while _thresholds_passed < THRESHOLDS.size() and share <= THRESHOLDS[_thresholds_passed]:
			_thresholds_passed += 1
		_glitch(REASON_HEALTH)



func _tick(delta: float) -> void:
	_state_left -= delta
	_fly_keys(delta)
	match state:
		State.FALLING:
			_tick_fall(delta)
			return
		State.GLITCH:
			stop()
			_animate_change(tune(&"boss/glitch_sec") - _state_left)
			_switch_left -= delta
			if _state_left <= 0.0:
				_become(_next_persona, _glitch_reason)
				_enter(State.RECOVERY, tune(&"boss/recover"))
			return
	_switch_left -= delta
	# The change comes every `boss/switch_sec`; its glitch is the last
	# `boss/glitch_sec` of that time.
	if _switch_left <= tune(&"boss/glitch_sec"):
		_glitch(REASON_TIMER)
		return
	if not has_live_target():
		stop()
		return
	match state:
		State.IDLE, State.RECOVERY:
			stop()
			face(direction_to_target())
			if _state_left <= 0.0:
				attack = _choose()
				_enter(State.CHASE, 0.0)
		State.CHASE:
			if _in_reach(attack):
				stop()
				_windup(attack)
			else:
				walk_to(target.global_position, tune(&"boss/speed") * pace(), delta)
				if move_velocity.length_squared() > 0.0001:
					face(move_velocity)
		State.WINDUP:
			stop()
			_draw_windup()
			if _state_left <= 0.0:
				_strike(attack)


func _enter(next: State, seconds: float) -> void:
	state = next
	_state_left = seconds
	if next != State.WINDUP:
		telegraph.clear()


## The persona `next`, from now on: its word, its thing, its timer.
func _become(next: StringName, reason: StringName) -> void:
	persona = next
	tenants_called = false
	_switch_left = tune(&"boss/switch_sec")
	_paint(false)
	_word.text = TITLES[persona]
	_hold(persona)
	_light_eyes(persona)
	if state != State.GLITCH:
		_turn_head(persona, true)
	elif _head != null:
		_head.rotation.y = _head_to
	if visual != null:
		visual.rotation.x = 0.0
	if _sparks != null:
		_sparks.emitting = false
	persona_changed.emit(persona, reason)


func _glitch(reason: StringName) -> void:
	_glitch_reason = reason
	attack = &""
	stop()
	_enter(State.GLITCH, tune(&"boss/glitch_sec"))
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != persona)
	_next_persona = others[_rng.randi_range(0, others.size() - 1)]
	_turn_head(_next_persona, false)
	_anim_old_place = _tools[_next_persona].position
	_anim_old_turn = _tools[_next_persona].rotation
	_paint(true)
	_sound(&"drum_glitch")
	_anim_cues = 0
	glitch_started.emit()


## Violet on her body alone in the glitch (§7а.3), the enemy's red else.
func _paint(glitching: bool) -> void:
	if _body_material != null:
		_body_material.emission_enabled = true
		_body_material.emission = COLOR_GLITCH if glitching else Palette.DANGER.darkened(0.6)
		_body_material.emission_energy_multiplier = 0.9 if glitching else 0.4
	if _word != null:
		_word.modulate = COLOR_GLITCH if glitching else COLOR_WORD
		_word.text = "СБОЙ" if glitching else TITLES.get(persona, "")


# --- her choice of blow -------------------------------------------------------

func _choose() -> StringName:
	var distance := distance_to_target()
	match persona:
		COOK:
			if _hazard_near_target() != null and _rng.randf() < 0.45:
				return IGNITE
			return BOIL if distance <= tune(&"boss/boil_range") + 1.5 and _rng.randf() < 0.65 else KNIVES
		CLEANER:
			var puddles := WaterPuddle.all(self)
			if not puddles.is_empty() and _anyone_in(puddles) and _rng.randf() < 0.6:
				return PANEL
			if puddles.is_empty() or (distance > tune(&"boss/mop_radius") + 2.0 and _rng.randf() < 0.5):
				return WATER
			return MOP
		_:
			if not tenants_called and not _doors().is_empty():
				return TENANTS
			if _grates().is_empty():
				return LOCK
			# The grate still stands and the tenants are in: a beat of nothing.
			return &""
	return KNIVES


func _in_reach(blow: StringName) -> bool:
	match blow:
		BOIL:
			return distance_to_target() <= tune(&"boss/boil_range") * NEAR_SHARE
		MOP:
			return distance_to_target() <= tune(&"boss/mop_radius") * NEAR_SHARE
	return true


func _windup(blow: StringName) -> void:
	_aim = direction_to_target()
	face(_aim)
	var seconds := 1.0
	match blow:
		BOIL:
			seconds = tune(&"boss/boil_windup")
		KNIVES:
			seconds = tune(&"boss/knife_windup")
		IGNITE:
			_ignite_target = _hazard_near_target()
			seconds = tune(&"boss/ignite_windup")
		MOP:
			seconds = tune(&"boss/mop_windup")
		WATER:
			_puddle_spots = _spill_spots()
			seconds = tune(&"boss/water_windup")
		PANEL:
			seconds = tune(&"boss/shock_windup")
		TENANTS:
			seconds = tune(&"boss/alarm_sec")
			alarm_raised.emit()
		LOCK:
			_grate_rect = _grate_place()
			seconds = tune(&"boss/lock_windup")
	_enter(State.WINDUP, seconds)


func _draw_windup() -> void:
	var here := flat(global_position)
	match attack:
		BOIL:
			telegraph.show_polygon(_boil_outline(), Telegraph.ALPHA_ZONE)
		KNIVES:
			var starts := PackedVector3Array()
			var ends := PackedVector3Array()
			var hand := weapon_point()
			for direction in _knife_directions():
				starts.append(hand)
				ends.append(hand + direction * 8.0)
			telegraph.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)
		IGNITE:
			if _ignite_target != null and is_instance_valid(_ignite_target):
				var hand := weapon_point()
				var at := flat(_ignite_target.global_position)
				var share := 1.0 - _state_left / maxf(tune(&"boss/ignite_windup"), 0.01)
				telegraph.show_path(hand, at, hand.lerp(at, clampf(share, 0.0, 1.0)), 0.3, [[at, 1.6]])
		MOP:
			telegraph.show_circle(here, tune(&"boss/mop_radius"), 1.0 - _state_left / maxf(tune(&"boss/mop_windup"), 0.01))
		WATER:
			var spots: Array = []
			for spot in _puddle_spots:
				spots.append([spot, tune(&"boss/water_radius")])
			telegraph.show_circles(spots, Telegraph.ALPHA_ZONE * 0.5)
		PANEL:
			var wet: Array = []
			for puddle in WaterPuddle.all(self):
				wet.append([puddle.centre, puddle.radius])
			telegraph.show_circles(wet)
		TENANTS:
			telegraph.show_circle(here, 2.5, 1.0 - _state_left / maxf(tune(&"boss/alarm_sec"), 0.01))
		LOCK:
			telegraph.show_polygon(_rect_points(_closed_rect), Telegraph.ALPHA_ZONE)


func _strike(blow: StringName) -> void:
	var recover := tune(&"boss/recover")
	match blow:
		BOIL:
			_boil()
			recover = tune(&"boss/recover_boil")
		KNIVES:
			_throw_knives()
			recover = tune(&"boss/recover_knives")
		IGNITE:
			if _ignite_target != null and is_instance_valid(_ignite_target) and _ignite_target.is_breakable():
				_ignite_target.go_off(ROLE)
		MOP:
			_sweep()
			recover = tune(&"boss/recover_mop")
		WATER:
			# The puddles belong to the room: they go with it.
			var room := Rivet.room_of(self)
			for spot in _puddle_spots:
				var puddle := WaterPuddle.new().setup(self, spot, tune(&"boss/water_radius"), tune(&"boss/water_sec"))
				(room if room != null else get_parent()).add_child(puddle)
		PANEL:
			_shock()
		TENANTS:
			_call_tenants()
		LOCK:
			_lock(_grate_rect)
			_keys_left = KEYS_FLIGHT
			_keys_to = Vector3(_grate_rect.get_center().x, 1.2, _grate_rect.get_center().y)
	attack = &""
	_enter(State.RECOVERY, recover * rest_scale())


# --- the cook -------------------------------------------------------------------

func _boil_outline() -> PackedVector3Array:
	var half := deg_to_rad(tune(&"boss/boil_angle") * 0.5)
	return Telegraph.sweep_outline(weapon_point(), _aim, tune(&"boss/boil_range"), half, 0.0)


func _boil() -> void:
	var here := weapon_point()
	var half := deg_to_rad(tune(&"boss/boil_angle") * 0.5)
	for found in player_hurtboxes_near(here, tune(&"boss/boil_range")):
		var to := flat(found.global_position) - here
		if to.length_squared() < 0.0001 or absf(_aim.angle_to(to.normalized())) <= half:
			found.take_hit(HitInfo.make(tune(&"boss/boil_damage"), HitInfo.KIND_AREA, self, to.normalized(), 0.0, BOIL_TAG))
	for other in enemies_in(_boil_outline(), here + Vector3(0.0, EYE_HEIGHT, 0.0)):
		other.hurtbox.take_hit(HitInfo.make(tune(&"boss/boil_damage"), HitInfo.KIND_AREA, self, _aim, 0.0, BOIL_TAG))


func _knife_directions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(tune(&"boss/knife_count")), 1)
	var fan := deg_to_rad(tune(&"boss/knife_fan"))
	for i in count:
		var share := 0.5 if count == 1 else float(i) / (count - 1)
		out.append(_aim.rotated(Vector3.UP, lerpf(-fan * 0.5, fan * 0.5, share)))
	return out


func _throw_knives() -> void:
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	# Snatched from her belt with her free hand, thrown from beside the ladle.
	var from := weapon_point() + Vector3(0.0, KNIFE_HEIGHT, 0.0)
	for direction in _knife_directions():
		var knife := BossKnife.new()
		knife.setup(self, from + direction * 0.2, direction, tune(&"boss/knife_speed"), tune(&"boss/knife_damage"), exclude, Rivet.room_of(self))
		get_parent().add_child(knife)


## The nearest hazard (a gas cylinder, a pipe, a switchboard) ready to go off
## within `boss/ignite_range` of the hero; null when none.
func _hazard_near_target() -> EnvTarget:
	if not has_live_target():
		return null
	var best: EnvTarget = null
	var best_distance := tune(&"boss/ignite_range")
	for node in get_tree().get_nodes_in_group(EnvTarget.GROUP):
		var hazard := node as EnvTarget
		if hazard == null or not hazard.is_breakable():
			continue
		var distance := flat_distance(hazard.global_position, target.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = hazard
	return best


# --- the cleaner ----------------------------------------------------------------

func _sweep() -> void:
	var here := flat(global_position)
	var radius := tune(&"boss/mop_radius")
	for found in player_hurtboxes_near(here, radius):
		var away := (flat(found.global_position) - here)
		var direction := away.normalized() if away.length_squared() > 0.0001 else facing
		found.take_hit(HitInfo.make(tune(&"boss/mop_damage"), HitInfo.KIND_AREA, self, direction, tune(&"boss/mop_push"), MOP_TAG))
	for other in enemies_in(blast_outline(here, radius), here + Vector3(0.0, EYE_HEIGHT, 0.0)):
		var away := flat(other.global_position) - here
		other.hurtbox.take_hit(HitInfo.make(tune(&"boss/mop_damage"), HitInfo.KIND_AREA, self, away.normalized(), tune(&"boss/mop_push"), MOP_TAG))


## Where the water goes: one puddle between her and the hero, the rest round
## the hero, inside the room.
func _spill_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := _rng.randi_range(roundi(tune(&"boss/water_min")), roundi(tune(&"boss/water_max")))
	var at := flat(target.global_position)
	out.append(_inside((flat(global_position) + at) * 0.5))
	for i in count - 1:
		var angle := _rng.randf_range(0.0, TAU)
		out.append(_inside(at + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(1.5, 4.5)))
	return out


func _inside(point: Vector3) -> Vector3:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null or arena.layout == null:
		return point
	var room := arena.layout.bounds().grow(-1.0)
	return Vector3(clampf(point.x, room.position.x, room.end.x), 0.0, clampf(point.z, room.position.y, room.end.y))


func _anyone_in(puddles: Array[WaterPuddle]) -> bool:
	for puddle in puddles:
		if has_live_target() and puddle.holds(target.global_position):
			return true
	return false


## The current through every puddle: `boss/shock_damage` and a stun of
## `boss/shock_stun` on anyone in one - the hero, the tenants, not her.
func _shock() -> void:
	var puddles := WaterPuddle.all(self)
	if puddles.is_empty():
		return
	var struck: Dictionary[int, bool] = {}
	for puddle in puddles:
		for found in player_hurtboxes_near(puddle.centre, puddle.radius):
			var id := found.get_instance_id()
			if struck.has(id):
				continue
			struck[id] = true
			found.take_hit(HitInfo.make(tune(&"boss/shock_damage"), HitInfo.KIND_AREA, self, Vector3.ZERO, 0.0, SHOCK_TAG))
			var owner_node := found.get_parent()
			if owner_node != null and owner_node.has_method(&"stun"):
				owner_node.call(&"stun", tune(&"boss/shock_stun"))
		for node in get_tree().get_nodes_in_group(GROUP):
			var other := node as Enemy
			if other == null or other == self or struck.has(other.get_instance_id()) or not other.is_active():
				continue
			if not puddle.holds(other.global_position):
				continue
			struck[other.get_instance_id()] = true
			other.hurtbox.take_hit(HitInfo.make(tune(&"boss/shock_damage"), HitInfo.KIND_AREA, self, Vector3.ZERO, 0.0, SHOCK_TAG))
			other.stun(tune(&"boss/shock_stun"))


# --- the concierge --------------------------------------------------------------

## The room's doors of flats (EntryPoint doors): where the tenants come in.
func _doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null:
		return out
	for entry in arena.entry_points():
		if entry.get("kind", &"") == EntryPoint.KIND_DOOR:
			out.append(entry)
	return out


## `boss/tenants_min`-`boss/tenants_max` creeps through two of the room's doors.
func _call_tenants() -> void:
	tenants_called = true
	var doors := _doors()
	if doors.is_empty():
		return
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	var creep_scene := load("res://enemies/creep.tscn") as PackedScene
	var count := _rng.randi_range(roundi(tune(&"boss/tenants_min")), roundi(tune(&"boss/tenants_max")))
	var first := _rng.randi_range(0, doors.size() - 1)
	var second := (first + 1 + _rng.randi_range(0, maxi(doors.size() - 2, 0))) % doors.size()
	for i in count:
		var door: Dictionary = doors[first if i % 2 == 0 else second]
		var tenant := creep_scene.instantiate() as Enemy
		tenant.setup(target, arena.nav if arena != null else null)
		tenant.set_meta(TENANT_META, true)
		get_parent().add_child(tenant)
		tenant.enter_from(door, TENANT_ENTRY_SEC + 0.3 * floori(i / 2.0))


## Which third of the room the grate closes: of the two the hero is not in,
## the one farther from him; the grate stands on its border, across the room.
func _grate_place() -> Rect2:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null or arena.layout == null or not has_live_target():
		return Rect2()
	var room := arena.layout.bounds()
	var third := room.size.x / 3.0
	var hero := target.global_position.x
	var hero_third := clampi(floori((hero - room.position.x) / third), 0, 2)
	# Of the two outer thirds, the one the hero is not in; from the middle, the farther one.
	var closed := 2
	if hero_third == 2:
		closed = 0
	elif hero_third == 1 and hero - room.position.x > room.size.x * 0.5:
		closed = 0
	var x := room.position.x + third * (1 if closed == 0 else 2)
	_closed_rect = Rect2(room.position.x + third * closed, room.position.y, third, room.size.y)
	return Rect2(x - GRATE_THICKNESS * 0.5, room.position.y, GRATE_THICKNESS, room.size.y)


func _lock(rect: Rect2) -> void:
	if rect.size == Vector2.ZERO:
		return
	var grate := BossGrate.new().setup(rect, tune(&"boss/lock_sec"))
	# The grate belongs to the room: it goes with it.
	var room := Rivet.room_of(self)
	(room if room != null else get_parent()).add_child(grate)


func _grates() -> Array[Node]:
	return get_tree().get_nodes_in_group(BossGrate.GROUP)


static func _rect_points(rect: Rect2) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.end.x, 0.0, rect.position.y),
		Vector3(rect.end.x, 0.0, rect.end.y), Vector3(rect.position.x, 0.0, rect.end.y),
	])


# --- her head-drum and her tools (§7а.6, the design of the author) ------------

## The head: a drum of the three faces on her neck (HeadDrum: the bone of that
## name of the model takes its place), the active one forward; the eyes lit red
## on the active face alone (a material the code switches). In her hand the tool
## of the active persona, the other two at her belt and on her back (Tool_Ladle,
## Tool_Mop, Tool_Keys: the models take their places).
const HEAD_Y := 3.15
const FACE_OUT := 0.3
const PLACE_HAND := Vector3(0.6, 1.25, -0.45)
const MOP_LENGTH := 1.8
## The keys thrown at the lock fly there and back in this long.
const KEYS_FLIGHT := 0.6
const SPARK_SIZE := 0.07
const PLACE_BELT := Vector3(-0.75, 1.1, 0.0)
const PLACE_BACK := Vector3(0.0, 1.7, 0.85)
const TOOLS: Dictionary[StringName, String] = {COOK: "Tool_Ladle", CLEANER: "Tool_Mop", CONCIERGE: "Tool_Keys"}
const COLOR_FACE := Color(0.62, 0.55, 0.5)
const COLOR_EYE_OFF := Color(0.12, 0.08, 0.08)

var _head: Node3D
var _eyes: Dictionary[StringName, StandardMaterial3D] = {}
var _tools: Dictionary[StringName, Node3D] = {}
var _head_from: float = 0.0
var _head_to: float = 0.0


## The angle the drum turns to so the face of `who` looks forward (-Z).
static func _face_turn(who: StringName) -> float:
	return -deg_to_rad(120.0) * PERSONAS.find(who)


func _build_look() -> void:
	var holder := visual if visual != null else self
	_head = Node3D.new()
	_head.name = "HeadDrum"
	_head.position = Vector3(0.0, HEAD_Y, 0.0)
	holder.add_child(_head)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_THING
	steel.metallic = 0.6
	steel.roughness = 0.45
	_head.add_child(_part(_cylinder(0.28, 0.5), steel, Vector3.ZERO, Vector3.ZERO))
	var skin := StandardMaterial3D.new()
	skin.albedo_color = COLOR_FACE
	for index in PERSONAS.size():
		var who := PERSONAS[index]
		var face := Node3D.new()
		face.name = "Face_%s" % String(who).capitalize()
		face.rotation.y = deg_to_rad(120.0) * index
		_head.add_child(face)
		face.add_child(_part(_box(Vector3(0.34, 0.42, 0.06)), skin, Vector3(0.0, 0.0, -FACE_OUT), Vector3.ZERO))
		var eye := StandardMaterial3D.new()
		eye.albedo_color = COLOR_EYE_OFF
		_eyes[who] = eye
		for side: float in [-1.0, 1.0]:
			face.add_child(_part(_sphere(0.035), eye, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.04), Vector3.ZERO))
		match who:
			COOK:
				# The cap of the cook.
				face.add_child(_part(_cylinder(0.14, 0.22), skin, Vector3(0.0, 0.3, -FACE_OUT + 0.05), Vector3.ZERO))
			CLEANER:
				# The kerchief of the cleaner.
				face.add_child(_part(_box(Vector3(0.38, 0.14, 0.12)), steel, Vector3(0.0, 0.2, -FACE_OUT + 0.02), Vector3.ZERO))
			_:
				# The glasses of the old concierge.
				for side: float in [-1.0, 1.0]:
					face.add_child(_part(_torus(0.06), steel, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.05), Vector3(PI * 0.5, 0.0, 0.0)))
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_THING
	material.roughness = 0.6
	for who in PERSONAS:
		var tool := Node3D.new()
		tool.name = TOOLS[who]
		match who:
			COOK:
				# A short ladle with a big bowl: seen from above.
				tool.add_child(_part(_cylinder(0.045, 0.7), material, Vector3(0.0, 0.3, 0.0), Vector3.ZERO))
				tool.add_child(_part(_sphere(0.27), steel, Vector3(0.0, -0.15, 0.0), Vector3.ZERO))
			CLEANER:
				# The mop: the model of the props when it is there.
				var mop := ObstacleLook.scene_of("mop")
				if mop != null:
					var model := mop.instantiate() as Node3D
					var box := ObstacleLook.bounds_of("mop")
					var scale := MOP_LENGTH / maxf(box.size.y, 0.001)
					model.scale = Vector3.ONE * scale
					model.position = Vector3(-box.get_center().x, -box.position.y - box.size.y * 0.5, -box.get_center().z) * scale
					tool.add_child(model)
				else:
					tool.add_child(_part(_cylinder(0.04, MOP_LENGTH), material, Vector3.ZERO, Vector3.ZERO))
					tool.add_child(_part(_box(Vector3(0.55, 0.16, 0.26)), material, Vector3(0.0, -MOP_LENGTH * 0.5, 0.0), Vector3.ZERO))
			_:
				# A big bunch of keys with its whistle.
				tool.add_child(_part(_torus(0.22), steel, Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0)))
				for i in 5:
					tool.add_child(_part(_box(Vector3(0.05, 0.3, 0.03)), material, Vector3(-0.16 + i * 0.08, -0.3, 0.0), Vector3(0.0, 0.0, -0.35 + i * 0.17)))
				tool.add_child(_part(_cylinder(0.05, 0.22), steel, Vector3(0.26, -0.12, 0.0), Vector3(0.0, 0.0, PI * 0.5)))
		holder.add_child(tool)
		_tools[who] = tool


## The tool of `who` in her hand, the other two at her belt and on her back.
func _hold(who: StringName) -> void:
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != who)
	_tools[who].position = PLACE_HAND
	_tools[who].rotation = Vector3.ZERO
	_tools[others[0]].position = PLACE_BELT
	_tools[others[0]].rotation = Vector3(0.0, 0.0, 0.4)
	_tools[others[1]].position = PLACE_BACK
	_tools[others[1]].rotation = Vector3(0.0, 0.0, 0.8)


## Red eyes on the active face only.
func _light_eyes(who: StringName) -> void:
	for face: StringName in _eyes:
		var eye := _eyes[face]
		eye.emission_enabled = face == who
		eye.emission = Palette.DANGER
		eye.emission_energy_multiplier = 3.0
		eye.albedo_color = Palette.DANGER if face == who else COLOR_EYE_OFF


## The turn of the drum: to the face of `who`, over the glitch (or at once).
func _turn_head(who: StringName, at_once: bool) -> void:
	if _head == null:
		return
	_head_from = _head.rotation.y
	_head_to = _face_turn(who)
	if at_once:
		_head.rotation.y = _head_to


var _keys_left: float = 0.0
var _keys_to: Vector3 = Vector3.ZERO
var _anim_old_place: Vector3 = Vector3.ZERO
var _anim_old_turn: Vector3 = Vector3.ZERO
var _anim_cues: int = 0
var _sparks: CPUParticles3D
var _audio: Node


## §7а.7, the change of persona `t` seconds into the glitch:
## - to anim_shudder_end the drum shudders on its place (+-anim_shudder_deg,
##   anim_shudder_count times), the old eyes blink out, violet sparks on her
##   body, she bends; a crackle;
## - to anim_turn_end it turns 120 degrees past to anim_overshoot_deg and back,
##   slowing at the end, all eyes dark, the old tool goes where the new one was;
##   a clank, the click of the lock;
## - to anim_eyes_end the new eyes light, blinking for anim_blink, the new tool
##   comes to her hand;
## - to the end she straightens up.
func _animate_change(t: float) -> void:
	if _head == null:
		return
	var shudder_end := tune(&"boss/anim_shudder_end")
	var turn_end := tune(&"boss/anim_turn_end")
	var eyes_end := tune(&"boss/anim_eyes_end")
	var glitch := tune(&"boss/glitch_sec")
	var turn := wrapf(_head_to - _head_from, -PI, PI)
	var over := deg_to_rad(tune(&"boss/anim_overshoot_deg")) / deg_to_rad(120.0)
	_sparks_on(t < turn_end)
	var bend := deg_to_rad(tune(&"boss/anim_bend_deg"))
	if visual != null:
		var leaning := clampf(t / maxf(shudder_end, 0.01), 0.0, 1.0)
		if t > eyes_end:
			leaning = 1.0 - clampf((t - eyes_end) / maxf(glitch - eyes_end, 0.01), 0.0, 1.0)
		visual.rotation.x = -bend * leaning
	if t < shudder_end:
		var count := maxf(tune(&"boss/anim_shudder_count"), 1.0)
		var phase := t / maxf(shudder_end, 0.01) * count * TAU
		_head.rotation.y = _head_from + deg_to_rad(tune(&"boss/anim_shudder_deg")) * sin(phase)
		var blinking := int(t / 0.06) % 2 == 0 and t < shudder_end * 0.7
		_eyes_lit(persona if blinking else &"")
		return
	if t < turn_end:
		_cue(1, &"drum_spin")
		var share := (t - shudder_end) / maxf(turn_end - shudder_end, 0.01)
		var reach := 0.0
		if share < 0.7:
			var a := share / 0.7
			reach = over * (a * a * (3.0 - 2.0 * a))
		else:
			var b := (share - 0.7) / 0.3
			reach = lerpf(over, 1.0, 1.0 - (1.0 - b) * (1.0 - b))
		_head.rotation.y = _head_from + turn * reach
		_eyes_lit(&"")
		var old_tool := _tools[persona]
		old_tool.position = PLACE_HAND.lerp(_anim_old_place, clampf(share * 1.3, 0.0, 1.0))
		old_tool.rotation = Vector3.ZERO.lerp(_anim_old_turn, clampf(share * 1.3, 0.0, 1.0))
		return
	_cue(2, &"drum_skip")
	_head.rotation.y = _head_from + turn
	var lit := t - turn_end
	var blink := tune(&"boss/anim_blink")
	_eyes_lit(_next_persona if lit >= blink or int(lit / 0.05) % 2 == 0 else &"")
	if t < eyes_end:
		var share := (t - turn_end) / maxf(eyes_end - turn_end, 0.01)
		var new_tool := _tools[_next_persona]
		new_tool.position = _anim_old_place.lerp(PLACE_HAND, share)
		new_tool.rotation = _anim_old_turn.lerp(Vector3.ZERO, share)
		var old_tool := _tools[persona]
		old_tool.position = _anim_old_place
		old_tool.rotation = _anim_old_turn


## §7а.7, the finale: the drum spins on without a stop, anim_spins turns over
## the glitch, the eyes blink on the three faces in turn, the scream of all three.
func _animate_finale(t: float) -> void:
	if _head == null:
		return
	var share := clampf(t / maxf(tune(&"boss/fall_glitch"), 0.01), 0.0, 1.0)
	_head.rotation.y = _head_from + TAU * tune(&"boss/anim_spins") * share
	_sparks_on(true)
	_eyes_lit(PERSONAS[int(t / 0.12) % PERSONAS.size()])
	if visual != null:
		visual.rotation.x = -deg_to_rad(tune(&"boss/anim_bend_deg")) * minf(share * 3.0, 1.0)


## The bunch of keys thrown at the lock of the grate flies there and back to
## her hand (§7а.6).
func _fly_keys(delta: float) -> void:
	if _keys_left <= 0.0:
		return
	_keys_left = maxf(_keys_left - delta, 0.0)
	var keys: Node3D = _tools.get(CONCIERGE)
	if keys == null or not keys.is_inside_tree() or persona != CONCIERGE:
		_keys_left = 0.0
		return
	var share := 1.0 - _keys_left / KEYS_FLIGHT
	var out := sin(share * PI)
	var lock := (keys.get_parent() as Node3D).to_local(arena_point(_keys_to))
	keys.position = PLACE_HAND.lerp(lock, out)
	if _keys_left <= 0.0:
		keys.position = PLACE_HAND


## A point of the room frame in the world (the arena may be moved).
func arena_point(local: Vector3) -> Vector3:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Node3D
	return arena.to_global(local) if arena != null else local


## The eyes of `who` lit, the others dark (none for &"").
func _eyes_lit(who: StringName) -> void:
	for face: StringName in _eyes:
		var on := face == who
		var eye := _eyes[face]
		eye.emission_enabled = on
		eye.emission = Palette.DANGER
		eye.emission_energy_multiplier = 3.0
		eye.albedo_color = Palette.DANGER if on else COLOR_EYE_OFF


## The `index`-th sound of the change, once a glitch.
func _cue(index: int, sound: StringName) -> void:
	if _anim_cues >= index:
		return
	_anim_cues = index
	_sound(sound)


## A sound of the room's AudioDirector (stand-ins of sfx_synth, §7а.7).
func _sound(sound: StringName) -> void:
	if _audio == null or not is_instance_valid(_audio):
		_audio = null
		for node in get_tree().root.find_children("*", "Node", true, false):
			if node is AudioDirector:
				_audio = node
				break
	if _audio != null:
		(_audio as AudioDirector).play(sound)


## Violet sparks on her body alone (§7а.3).
func _sparks_on(on: bool) -> void:
	if _sparks == null:
		_sparks = CPUParticles3D.new()
		_sparks.name = "GlitchSparks"
		_sparks.amount = 40
		_sparks.lifetime = 0.35
		_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_sparks.emission_sphere_radius = 0.9
		_sparks.direction = Vector3.UP
		_sparks.spread = 180.0
		_sparks.initial_velocity_min = 0.6
		_sparks.initial_velocity_max = 2.0
		_sparks.gravity = Vector3.ZERO
		var spark := QuadMesh.new()
		# Small of itself: the particles' own scale is not to be trusted with a billboard.
		spark.size = Vector2(SPARK_SIZE, SPARK_SIZE)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		glow.albedo_color = COLOR_GLITCH
		spark.material = glow
		_sparks.mesh = spark
		_sparks.position = Vector3(0.0, 1.6, 0.0)
		_sparks.emitting = false
		(visual if visual != null else self).add_child(_sparks)
	_sparks.emitting = on


static func _part(mesh: PrimitiveMesh, material: Material, at: Vector3, turn: Vector3) -> MeshInstance3D:
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	return node


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _torus(radius: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.8
	mesh.outer_radius = radius
	return mesh


# --- the finale -----------------------------------------------------------------

## At 0 %: the glitch and the scream of all three, then dragged to the rubbish
## chute (the room's hatch nearest to her; where she stands when there is none)
## and down it.
func _begin_fall() -> void:
	if state == State.FALLING:
		return
	attack = &""
	stop()
	_enter(State.FALLING, tune(&"boss/fall_glitch"))
	_paint(true)
	_word.text = "%s · %s · %s" % [TITLES[COOK], TITLES[CLEANER], TITLES[CONCIERGE]]
	_fall_to = _chute()
	_head_from = _head.rotation.y if _head != null else 0.0
	_sound(&"drum_glitch")
	# No body while she is dragged to the chute: the rail round it would hold her.
	var shape := get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred(&"disabled", true)
	glitch_started.emit()


func _chute() -> Vector3:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null or arena.layout == null or arena.layout.hatches.is_empty():
		return flat(global_position)
	var best := Vector3.INF
	for hatch in arena.layout.hatches:
		var at := arena.to_global(Vector3(hatch.get_center().x, 0.0, hatch.get_center().y))
		if best == Vector3.INF or flat_distance(at, global_position) < flat_distance(best, global_position):
			best = flat(at)
	return best


func _tick_fall(delta: float) -> void:
	if _state_left > 0.0:
		stop()
		_animate_finale(tune(&"boss/fall_glitch") - _state_left)
		return
	stop()
	var to := _fall_to - flat(global_position)
	if to.length() > 0.05 and _sinking <= 0.0:
		# Dragged there straight, through whatever stands in the way (the
		# chute's own rail too): moved, not walked.
		var step := minf(FALL_SPEED * delta, to.length())
		global_position += to.normalized() * step
		return
	_sinking += delta
	if visual != null:
		visual.position.y = -3.0 * clampf(_sinking / SINK_SEC, 0.0, 1.0)
	if _sinking >= SINK_SEC:
		_fall_done()


func _fall_done() -> void:
	if health.is_dead():
		return
	telegraph.clear()
	fell.emit()
	if Events.has_signal(&"boss_fell"):
		Events.emit_signal(&"boss_fell", self)
	var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, null)
	last.true_damage = true
	health.apply_hit(last)
