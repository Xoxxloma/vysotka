## Rules §8ф.3-4 with the critic's §8ф.7 (task 21, idea 6): the Housekeeper's
## core on the roof - three house terminals at the spire's foot (the room's kit
## roof_core) and its red eye (this node's: an enemy's). The roof's fight is
## its: while an antenna stands (RoofAntenna) nothing hurts it - a grey flash,
## «НЕТ УРОНА». Every `roof/wave_sec` 20 s it calls one wave of tier 2's horde
## (the director's call_wave: none while the roof has `roof/alive_max` 12 alive
## of the waves, the wave waiting); every `roof/beam_sec` 6 s its red beam
## sweeps an arc of the roof (RoofBeam). The antennas down, it is open: health
## `roof/core_hp` 1200, its damage kept; `roof/rebuild_sec` 25 s after the last
## antenna fell, if it lives, `roof/rebuild_count` 2 rise again with
## `roof/rebuild_share` ½ of their health (the director's raise_antenna, at the
## spots farthest from the hero). An enemy for the drum (in the room's count);
## never moves, pushed, grabbed, stunned or an elite. Its fall: `fell` (the
## director drops the roof's enemies, counts the pass, the city goes dark).
## Its amber links to the antennas show what shields it.
class_name HouseCore
extends Enemy

signal fell(core: HouseCore)
signal antennas_changed(standing: int)

const ROLE := &"house_core"
const SCENE := "res://enemies/house_core.tscn"
const TUNING: Dictionary[StringName, float] = {
	&"roof/core_hp": 1200.0,
	&"roof/antenna_hp": 400.0,
	&"roof/antenna_fist": 0.5,
	&"roof/antenna_ram": 100.0,
	&"roof/wave_sec": 20.0,
	&"roof/alive_max": 12.0,
	&"roof/beam_sec": 6.0,
	&"roof/beam_warn": 1.0,
	&"roof/beam_sweep": 3.0,
	&"roof/beam_arc": 90.0,
	&"roof/beam_width": 0.8,
	&"roof/beam_damage": 30.0,
	&"roof/rebuild_sec": 25.0,
	&"roof/rebuild_count": 2.0,
	&"roof/rebuild_share": 0.5,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"roof/beam_damage"]
## The tag of the blow its fall drops the roof's enemies with.
const FALL_TAG := &"core_fall"
const NO_DAMAGE_WORD := &"WORD_NO_DAMAGE"
## The scriptwriter's: the first time it says why («НЕТ УРОНА: ломай антенны»).
const NO_DAMAGE_FIRST := &"WORD_NO_DAMAGE_FIRST"
const BAR_TITLE := &"NAME_HOUSEKEEPER"
## §8ф.9: the shield's bar «Управдом · щит».
const BAR_SHIELD := &"ROOF_BAR_SHIELD"
## A wave refused (the roof full): asked again this soon.
const WAVE_RETRY := 0.5
## Its eye on the kit's housing (from this node, at the core's front).
const EYE_AT := Vector3(0.0, 2.7, -0.6)
const SHELL_SEC := 0.15
const COLOR_FLASH := Color(0.62, 0.64, 0.68, 0.4)
const COLOR_LINK := Color(1.0, 0.74, 0.5, 0.55)
const LINK_WIDTH := 0.035

## The roof's (the director's): call_wave() -> int (the enemies sent, 0: none,
## the roof full); raise_antenna(spot: Vector3, share: float) -> RoofAntenna.
var call_wave: Callable
var raise_antenna: Callable
## The antennas' spots (world, on the floor) and the ones standing.
var antenna_spots: Array[Vector3] = []
var antennas: Array[RoofAntenna] = []
## §8ф.5: still in its entrance - nothing called, no beam.
var held: bool = false
## What the fight did (the record, tests).
var waves_called: int = 0
var beams: int = 0
var rebuilds: int = 0
var blocked: int = 0
var opened_at: float = -1.0
var _wave_left: float = 0.0
var _beam_left: float = 0.0
var _rebuild_left: float = -1.0
var _shell_left: float = 0.0
var _word_left: float = 0.0
var _age: float = 0.0
var _eye: MeshInstance3D
var _shell: MeshInstance3D
var _word: Label3D
var _links: Node3D
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
var _down: bool = false


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	separation_enabled = false
	knockback_scale = 0.0
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	_wave_left = tune(&"roof/wave_sec")
	_beam_left = tune(&"roof/beam_sec") * 0.5
	_dress()
	_bar_told = true
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"roof/core_hp")


func _knockback_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func make_elite() -> void:
	pass


func stops_thrown() -> bool:
	return true


## §8яу.42: a boss's own body - the ladder's «Злые» only (Enemy.is_boss_body).
func is_boss_body() -> bool: return true


## Never put back out of walls (EnemyUnstuck): it stands where the room set it.
func is_fixed_body() -> bool: return true


func is_active() -> bool:
	return not _down and super.is_active()


## An antenna of it put up (the director's, the first three and the risen ones).
func add_antenna(antenna: RoofAntenna) -> void:
	if antenna == null or antennas.has(antenna):
		return
	antennas.append(antenna)
	antenna.tree_exiting.connect(func() -> void: _check_antennas.call_deferred())
	antenna.health.died.connect(func(_hit: HitInfo) -> void: _check_antennas())
	antenna.health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	_check_antennas()


## The antennas still standing.
func standing() -> Array[RoofAntenna]:
	var out: Array[RoofAntenna] = []
	for antenna in antennas:
		if is_instance_valid(antenna) and not antenna.broken and not antenna.health.is_dead():
			out.append(antenna)
	return out


## §8ф.3: shielded while an antenna stands.
func shielded() -> bool:
	return not standing().is_empty()


## Seconds till the antennas rise again; -1 while some stand.
func rebuild_left() -> float:
	return _rebuild_left


func _pre_hit(_hit: HitInfo) -> bool:
	if _down:
		return false
	if shielded():
		_no_damage()
		return false
	return true


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	_age += delta
	if held:
		return
	_wave_left -= delta
	if _wave_left <= 0.0:
		var sent := int(call_wave.call()) if call_wave.is_valid() else 0
		if sent > 0:
			waves_called += 1
		_wave_left = tune(&"roof/wave_sec") if sent > 0 else WAVE_RETRY
	_beam_left -= delta
	if _beam_left <= 0.0:
		_beam_left = tune(&"roof/beam_sec")
		_fire_beam()
	if _rebuild_left >= 0.0:
		_rebuild_left -= delta
		if _rebuild_left <= 0.0:
			_rebuild()


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _shell_left > 0.0:
		_shell_left -= delta
		if _shell != null:
			_shell.visible = _shell_left > 0.0
	if _word_left > 0.0:
		_word_left -= delta
		if is_instance_valid(_word):
			_word.visible = _word_left > 0.0


## §8ф.3: the grey flash «НЕТ УРОНА» over it.
func _no_damage() -> void:
	Events.sfx.emit(&"core_no_damage", global_position)  # Task 47.7, No. 128.
	blocked += 1
	_shell_left = SHELL_SEC
	if _shell != null:
		_shell.visible = true
	var text := Strings.of(NO_DAMAGE_FIRST if blocked == 1 else NO_DAMAGE_WORD)
	if not is_instance_valid(_word):
		_word = Guards.make_word(self, text)
	if is_instance_valid(_word):
		_word.text = text
		_word.visible = true
	_word_left = Guards.WORD_SEC


## §8ф.3: the beam - its sweep across the hero (from his side of it), the
## other way each time.
func _fire_beam() -> void:
	Events.sfx.emit(&"core_beam_charge", global_position)  # Task 47.7, No. 125.
	var beam := RoofBeam.new()
	var centre := Vector3(global_position.x, 0.0, global_position.z)
	var to_hero := Enemy.flat(target.global_position - centre) if has_live_target() else Vector3.BACK
	if to_hero.length_squared() < 0.0001:
		to_hero = Vector3.BACK
	var arc := deg_to_rad(tune(&"roof/beam_arc"))
	var turn := 1.0 if beams % 2 == 0 else -1.0
	var aim := atan2(to_hero.x, to_hero.z)
	beam.setup(self, centre, aim - turn * arc * 0.5, turn * arc)
	get_parent().add_child(beam)
	beams += 1


## §8ф.3: `roof/rebuild_count` antennas rise at the fallen ones' spots farthest
## from the hero, `roof/rebuild_share` of their health.
func _rebuild() -> void:
	_rebuild_left = -1.0
	if _down or not raise_antenna.is_valid():
		return
	Events.sfx.emit(&"antenna_rise", global_position)  # Task 47.7, No. 130.
	var spots := antenna_spots.duplicate()
	var hero := target.global_position if has_live_target() else global_position
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Enemy.flat_distance(a, hero) > Enemy.flat_distance(b, hero))
	for index in mini(roundi(tune(&"roof/rebuild_count")), spots.size()):
		# The wreck at its spot cleared away for it.
		for antenna in antennas:
			if is_instance_valid(antenna) and antenna.broken and Enemy.flat_distance(antenna.global_position, spots[index]) < 0.5:
				antenna.queue_free()
		var risen: Variant = raise_antenna.call(spots[index], tune(&"roof/rebuild_share"))
		if risen is RoofAntenna:
			add_antenna(risen as RoofAntenna)
	rebuilds += 1


func _check_antennas() -> void:
	if _down:
		return
	var up := standing()
	if up.is_empty():
		if _rebuild_left < 0.0:
			_rebuild_left = tune(&"roof/rebuild_sec")
			if opened_at < 0.0:
				opened_at = _age
	else:
		_rebuild_left = -1.0
	_draw_links(up)
	_tell_bar()
	antennas_changed.emit(up.size())


## Its fall (§8ф.4): the eye out, the links gone; it stays, a wreck. The director
## does the rest (fell).
func _die(_hit: HitInfo) -> void:
	_down = true
	_interrupt()
	stop()
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.set_deferred(&"monitorable", false)
	if _eye != null:
		_eye.visible = false
	_draw_links([] as Array[RoofAntenna])
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
	fell.emit(self)


func is_fallen() -> bool:
	return _down


## The HUD's bar: while an antenna stands, grey «Управдом · щит» - the standing
## antennas' health over their full (§8ф.9, the critic: half the fight it sat
## full); open, red, its own health; hidden once it is down.
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if _down:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	var up := standing()
	if up.is_empty():
		Events.boss_bar_changed.emit(Strings.of(BAR_TITLE), health.hp / maxf(health.max_hp, 1.0), false, PackedFloat32Array())
		return
	var hp := 0.0
	var full := 0.0
	for antenna in up:
		hp += antenna.health.hp
		full += antenna.health.max_hp
	Events.boss_bar_changed.emit(Strings.of(BAR_SHIELD) % Strings.of(BAR_TITLE), hp / maxf(full, 1.0), true, PackedFloat32Array())


## Its look: the red eye on the kit's housing, the grey shell of its flash, the
## links' holder.
func _dress() -> void:
	if visual == null:
		return
	_eye = MeshInstance3D.new()
	_eye.name = "Eye"
	var lens := SphereMesh.new()
	lens.radius = 0.2
	lens.height = 0.4
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Palette.DANGER
	lens.material = red
	_eye.mesh = lens
	_eye.position = EYE_AT
	visual.add_child(_eye)
	var glow := OmniLight3D.new()
	glow.name = "EyeLight"
	glow.light_color = Palette.DANGER
	glow.light_energy = 0.8
	glow.omni_range = 2.5
	glow.shadow_enabled = false
	_eye.add_child(glow)
	_shell = MeshInstance3D.new()
	_shell.name = "Flash"
	var ball := SphereMesh.new()
	ball.radius = 1.5
	ball.height = 3.0
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.albedo_color = COLOR_FLASH
	ball.material = grey
	_shell.mesh = ball
	_shell.position = Vector3(0.0, 1.5, 0.0)
	_shell.visible = false
	visual.add_child(_shell)
	_links = Node3D.new()
	_links.name = "Links"
	_links.top_level = true
	add_child(_links)


## The amber links from its eye to the antennas standing.
func _draw_links(up: Array[RoofAntenna]) -> void:
	if _links == null:
		return
	for child in _links.get_children():
		child.queue_free()
	if _eye == null or not is_inside_tree():
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = COLOR_LINK
	var from := _eye.global_position
	for antenna in up:
		var to := antenna.global_position + RoofAntenna.LIGHT_AT
		var length := from.distance_to(to)
		if length < 0.01:
			continue
		var link := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = LINK_WIDTH
		rod.bottom_radius = LINK_WIDTH
		rod.height = length
		rod.radial_segments = 6
		rod.material = material
		link.mesh = rod
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up_axis := (to - from) / length
		var side := up_axis.cross(Vector3.FORWARD if absf(up_axis.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
		link.transform = Transform3D(Basis(side, up_axis, side.cross(up_axis)).orthonormalized(), (from + to) * 0.5)
		_links.add_child(link)
