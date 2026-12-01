## The loop of task 10 on the hero (rules §8в.5, §8в.10): each swing of the
## fists that hit someone (a strike out of a dash too) charges the drum
## (DrumController.charge_by_fists), and the fists show the charge - teal while
## the drum is charged, violet with the cursed chamber under the hammer, grey
## steel with a passive one there (charged, but a misfire ahead: the critic's
## review), dark while it charges. Out of the loop it does nothing and nothing
## glows.
class_name DrumLoop
extends Node

## What the fists show (glow_of).
enum Glow { NONE, CHARGED, CURSED, PASSIVE }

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
const GLOW_ENERGY := 3.0
const LIGHT_RANGE := 1.6
const LIGHT_ENERGY := 2.4
## The ball's core is the colour lightened this much, so it reads over the
## hero's own teal spot.
const CORE_LIGHTEN := 0.35
## Frames to wait for the hero's model before the glow goes on his fists.
const MODEL_WAIT_FRAMES := 30
const FISTS_PATH := ^"WeaponMount/Fists"

var _controller: DrumController
var _player: Node3D
var _fists: Fists
var _glows: Array[Node3D] = []
var _materials: Array[StandardMaterial3D] = []
var _lights: Array[OmniLight3D] = []
var _waited: int = 0
var _shown: int = -1


## The loop of `controller` on `player`: his fists charge it and glow.
func setup(controller: DrumController, player: Node3D) -> void:
	_controller = controller
	_player = player
	_fists = player.get_node_or_null(FISTS_PATH) as Fists if player != null else null
	if _fists != null and not _fists.swing_resolved.is_connected(_on_swing_resolved):
		_fists.swing_resolved.connect(_on_swing_resolved)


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
		var light := OmniLight3D.new()
		light.name = "Light"
		light.omni_range = LIGHT_RANGE
		light.light_energy = LIGHT_ENERGY
		light.shadow_enabled = false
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


func _process(_delta: float) -> void:
	if _waited < MODEL_WAIT_FRAMES:
		_waited += 1
		_to_hands()
	_show(glow_of(_controller))


## What the fists show now (rules §8в.10): CHARGED - the strike fires a module;
## CURSED - it fires the cursed chamber; PASSIVE - charged, a passive under the
## hammer (a misfire); NONE - out of the loop, not charged or no fight.
static func glow_of(controller: DrumController) -> Glow:
	if not is_instance_valid(controller) or not controller.is_loop() or not controller.can_act():
		return Glow.NONE
	var chamber := controller.drum.shot_chamber(true)
	if chamber == controller.drum.black_chamber():
		return Glow.CURSED
	if controller.drum.is_passive_chamber(chamber):
		return Glow.PASSIVE
	if controller.drum.is_empty_chamber(chamber):
		return Glow.NONE
	return Glow.CHARGED


## The colour of a glow; transparent for NONE.
static func color_of(glow: Glow) -> Color:
	match glow:
		Glow.CHARGED:
			return Palette.HERO
		Glow.CURSED:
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


func _show(glow: Glow) -> void:
	if glow == _shown:
		return
	_shown = glow
	var color := color_of(glow)
	for i in _glows.size():
		if not is_instance_valid(_glows[i]):
			continue
		_glows[i].visible = glow != Glow.NONE
		_materials[i].albedo_color = Color(color.lerp(Color.WHITE, CORE_LIGHTEN), 0.85)
		_materials[i].emission = color
		_lights[i].light_color = color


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
