## The loop of task 10 on the hero (rules §8в.5, §8в.10): each swing of the
## fists that hit someone (a strike out of a dash too) charges the drum
## (DrumController.charge_by_fists), and the fists show the charge. Rules §8яд.1
## (the author's task 25, «в той же палитре»): in the next chamber's family's
## colour (ChamberMark.family_color: teal, amber; an overclocked one, §8яу.6, in
## the glitch's static - its ball static in a white contour, its halo and light
## the static's white: task 57, was violet), dim
## while the drum recharges, bright and flaring with the cock's sound once
## charged; a passive or an empty chamber next never lights them (a misfire
## ahead: ChamberMark's crossed mark says it). Brighter than task 10's (the
## author: «заметно ярче»). Out of the loop it does nothing and nothing glows;
## it puts ChamberMark over the hero, and the look of «Рассинхрон» (desync_look.gd)
## beside itself.
class_name DrumLoop
extends Node

## What the fists show (glow_of); DIM (§8яд.1): the family's colour, recharging.
## PASSIVE no longer shown (§8яд: a passive or empty chamber never lights them).
enum Glow { NONE, CHARGED, OVERCLOCKED, PASSIVE, DIM }

## Rules §8в.10 (the critic's review): charged with a passive under the hammer -
## «ready, but a misfire», grey steel, not the dark of «not ready».
const COLOR_STEEL := Palette.GREY

## The fists of the hero's model; a hero with no model wears the glow at HAND_OFFSETS.
const HANDS: Array[String] = ["mixamorig_LeftHand", "mixamorig_RightHand"]
const HAND_OFFSETS: Array[Vector3] = [Vector3(0.35, 0.9, -0.2), Vector3(-0.35, 0.9, -0.2)]
## Along the hand bone (its +Y) to the knuckles.
const ALONG_HAND := 0.08
## A ball of light round the fist and its light on the floor, read from the
## game's camera 24 m off.
const GLOW_RADIUS := 0.17
const GLOW_ENERGY := 6.0
const LIGHT_RANGE := 1.8
const LIGHT_ENERGY := 4.5
## §8яд.1: recharging, the glow this much of its light.
const DIM_SHARE := 0.3
## The ball's core is the colour lightened this much, so it reads over the
## hero's own teal spot.
const CORE_LIGHTEN := 0.35
## Rules §8в.16г (the eye's pass): a halo round each fist, HALO_RADIUS m, that
## reads from the game's camera past the flash of a wound; the steel's too. As
## the drum is charged (Events.drum_ready in the loop) it flares FLARE_SCALE
## times as big for FLARE_SEC.
const HALO_RADIUS := 0.35
const HALO_ALPHA := 0.9
const FLARE_SCALE := 2.2
const FLARE_SEC := 0.3
## Frames to wait for the hero's model before the glow goes on his fists.
const MODEL_WAIT_FRAMES := 30
const FISTS_PATH := ^"WeaponMount/Fists"
const STATIC := preload("res://art/static_look.gd")
## «Рассинхрон» (§8яф.18): the enemies out of sync wear the glitch's static.
const DESYNC_LOOK := preload("res://drum/desync_look.gd")

var _controller: DrumController
var _player: Node3D
var _fists: Fists
var _glows: Array[Node3D] = []
var _materials: Array[StandardMaterial3D] = []
var _halos: Array[MeshInstance3D] = []
var _halo_materials: Array[StandardMaterial3D] = []
var _flare_left: float = 0.0
var _lights: Array[OmniLight3D] = []
var _waited: int = 0
var _shown: int = -1
var _shown_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var _mark: ChamberMark
var _desync_look: Node


## The loop of `controller` on `player`: his fists charge it and glow.
func setup(controller: DrumController, player: Node3D) -> void:
	_controller = controller
	_player = player
	_fists = player.get_node_or_null(FISTS_PATH) as Fists if player != null else null
	if _fists != null and not _fists.swing_resolved.is_connected(_on_swing_resolved):
		_fists.swing_resolved.connect(_on_swing_resolved)
	if not Events.drum_ready.is_connected(_on_drum_ready):
		Events.drum_ready.connect(_on_drum_ready)


func _ready() -> void:
	name = "DrumLoop"
	if not is_instance_valid(_player):
		return
	for i in HANDS.size():
		var glow := Node3D.new()
		glow.name = "FistGlow%d" % i
		glow.position = HAND_OFFSETS[i]
		var ball := MeshInstance3D.new()
		ball.name = "Ball"
		var sphere := SphereMesh.new()
		sphere.radius = GLOW_RADIUS
		sphere.height = GLOW_RADIUS * 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.emission_enabled = true
		material.emission_energy_multiplier = GLOW_ENERGY
		sphere.material = material
		ball.mesh = sphere
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.add_child(ball)
		var halo := MeshInstance3D.new()
		halo.name = "Halo"
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * HALO_RADIUS * 2.0
		var halo_material := StandardMaterial3D.new()
		halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		halo_material.no_depth_test = true
		halo_material.albedo_texture = _halo_texture()
		quad.material = halo_material
		halo.mesh = quad
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.add_child(halo)
		_halos.append(halo)
		_halo_materials.append(halo_material)
		var light := OmniLight3D.new()
		light.name = "Light"
		light.omni_range = LIGHT_RANGE
		light.light_energy = LIGHT_ENERGY
		light.shadow_enabled = false
		# Rules §8яе.3 (the lead): the Host's copies are never lit by his teal (CopyLook.LAYER).
		light.light_cull_mask = 0xFFFFF & ~(1 << (CopyLook.LAYER - 1))
		glow.add_child(light)
		glow.visible = false
		_player.add_child.call_deferred(glow)
		_glows.append(glow)
		_materials.append(material)
		_lights.append(light)


func _exit_tree() -> void:
	for glow in _glows:
		if is_instance_valid(glow):
			glow.queue_free()
	_glows.clear()


func _process(delta: float) -> void:
	if _flare_left > 0.0:
		_flare_left = maxf(_flare_left - delta, 0.0)
		var size := 1.0 + (FLARE_SCALE - 1.0) * (_flare_left / FLARE_SEC)
		for halo in _halos:
			if is_instance_valid(halo):
				halo.scale = Vector3.ONE * size
	if _waited < MODEL_WAIT_FRAMES:
		_waited += 1
		_to_hands()
	_show(glow_of(_controller), glow_color(_controller))
	# §8яд: what fires next over his head, once the drum is the loop's.
	if _mark == null and is_instance_valid(_player) and is_instance_valid(_controller) and _controller.is_enabled():
		_mark = ChamberMark.attach(_controller, _player)
	if _desync_look == null and is_instance_valid(_controller) and _controller.is_enabled():
		_desync_look = DESYNC_LOOK.attach(self, _controller)


## What the fists show now (§8яд.1): CHARGED - the strike fires a module;
## OVERCLOCKED (§8яу.6) - it fires an overclocked one; DIM - one of them next, the drum
## recharging; NONE - out of the loop or a fight, or a passive or an empty
## chamber next (never lit).
## §8ям.10: the fists' glow while a roulette's draw hides the next chamber (no signal colour).
const DRAWN_GLOW := Color(0.92, 0.92, 0.9)


static func glow_of(controller: DrumController) -> Glow:
	var next := ChamberMark.next_of(controller)
	if next.is_empty() or next["crossed"]:
		return Glow.NONE
	if not controller.can_act():
		return Glow.DIM
	return Glow.OVERCLOCKED if bool(next.get("overclocked", false)) else Glow.CHARGED


## The colour the fists glow in now: the next chamber's family's (§8яд.1).
static func glow_color(controller: DrumController) -> Color:
	var next := ChamberMark.next_of(controller)
	# §8ям.10: a roulette's draw - no family known before the shot: white.
	if bool(next.get("drawn", false)):
		return DRAWN_GLOW
	# Task 30 (question 44): the fist glows in §8яд.1's family colours whatever
	# chamber/mark_colors says - the shots' palette, as ChamberFx's.
	# §8яу.6: an overclocked one next - the glitch's white (its ball static, task 57).
	if not next.is_empty() and not next["crossed"] and bool(next.get("overclocked", false)):
		return Palette.GLITCH
	if not next.is_empty() and not next["crossed"]:
		return ChamberMark.family_color(StringName(next.get("module", &"")))
	return next.get("color", Color(0.0, 0.0, 0.0, 0.0))


## The colour of a glow; transparent for NONE.
static func color_of(glow: Glow) -> Color:
	match glow:
		Glow.CHARGED:
			return Palette.HERO
		Glow.OVERCLOCKED:
			return Palette.GLITCH
		Glow.PASSIVE:
			return COLOR_STEEL
	return Color(0.0, 0.0, 0.0, 0.0)


## What the fists show now (glow_of, as last drawn).
func shown() -> Glow:
	return maxi(_shown, 0) as Glow


## The glows on the fists (for the tests).
func glows() -> Array[Node3D]:
	return _glows.duplicate()


func _show(glow: Glow, color: Color) -> void:
	if glow == _shown and color.is_equal_approx(_shown_color):
		return
	_shown = glow
	_shown_color = color
	var share := DIM_SHARE if glow == Glow.DIM else 1.0
	for i in _glows.size():
		if not is_instance_valid(_glows[i]):
			continue
		_glows[i].visible = glow != Glow.NONE
		var ball := _glows[i].get_node_or_null(^"Ball") as MeshInstance3D
		if ball != null:
			ball.material_override = STATIC.body_material() if glow == Glow.OVERCLOCKED else null
		_materials[i].albedo_color = Color(color.lerp(Color.WHITE, CORE_LIGHTEN), 0.85 * share)
		_materials[i].emission_energy_multiplier = GLOW_ENERGY * share
		if i < _halo_materials.size():
			_halo_materials[i].albedo_color = Color(color, HALO_ALPHA * share)
		_materials[i].emission = color
		_lights[i].light_color = color
		_lights[i].light_energy = LIGHT_ENERGY * share


## Rules §8в.16г: the drum charged - the fists' halo flares with the sound of «барабан готов».
func _on_drum_ready() -> void:
	if is_instance_valid(_controller) and _controller.is_enabled():
		_flare_left = FLARE_SEC


## True while the halo flares (the drum just charged).
func is_flaring() -> bool:
	return _flare_left > 0.0


## The halos round the fists (for the tests).
func halos() -> Array[MeshInstance3D]:
	return _halos.duplicate()


## A soft disc: full in the middle, gone at its edge (made once).
static var _halo_picture: GradientTexture2D


static func _halo_texture() -> GradientTexture2D:
	if _halo_picture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.set_offset(0, 0.15)
		_halo_picture = GradientTexture2D.new()
		_halo_picture.gradient = gradient
		_halo_picture.fill = GradientTexture2D.FILL_RADIAL
		_halo_picture.fill_from = Vector2(0.5, 0.5)
		_halo_picture.fill_to = Vector2(1.0, 0.5)
		_halo_picture.width = 64
		_halo_picture.height = 64
	return _halo_picture


func _on_swing_resolved(hits: int, _kills: int) -> void:
	if is_instance_valid(_controller):
		_controller.charge_by_fists(hits)


## Moves the glows onto the fists of the hero's model once it is there.
func _to_hands() -> void:
	if not is_instance_valid(_player):
		return
	for skeleton: Skeleton3D in _player.find_children("*", "Skeleton3D", true, false):
		for i in HANDS.size():
			var bone := skeleton.find_bone(HANDS[i])
			if bone < 0 or i >= _glows.size() or not is_instance_valid(_glows[i]) or not _glows[i].is_inside_tree():
				continue
			if _glows[i].get_parent() is BoneAttachment3D:
				continue
			var attachment := BoneAttachment3D.new()
			attachment.name = "FistGlowBone%d" % i
			attachment.bone_name = HANDS[i]
			skeleton.add_child(attachment)
			_glows[i].reparent(attachment, false)
			_glows[i].transform = Transform3D(Basis.IDENTITY, Vector3(0.0, ALONG_HAND, 0.0))
		if _glows.all(func(glow: Node3D) -> bool: return is_instance_valid(glow) and glow.get_parent() is BoneAttachment3D):
			_waited = MODEL_WAIT_FRAMES
		return
