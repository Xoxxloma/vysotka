## The look of the hero (D-037): it walks and runs on its clips; the punches of a
## series are three parts of Punch_Combo_1 (it has four blows: left, right, then
## left and right together for the finisher), the dash is the dive and roll of
## Roll_Dodge_1, the strike out of a dash is the finisher's double blow. The grab
## holds a frame with the left arm out; letting go (the throw) shoves with the right.
## Punching, it faces where it aims; moving, where it goes.
class_name HeroLook
extends CharacterVisual

## The hero is never lost in a crowd (the critic's review of the run 1): where
## an enemy's body (anything) stands between him and the camera, his silhouette
## shows through in his teal (art bible §2: teal is his alone), drawn over the
## floor's red telegraphs too; where he is in plain sight nothing is added.
## A copy of each mesh of his model with XRAY_SHADER, which draws only where the
## scene's depth is nearer the camera than his body.
const XRAY_COLOR := Color(Palette.HERO, 0.9)
const XRAY_PRIORITY := 120
const XRAY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 0.75);
void fragment() {
	// Forward+ keeps a reversed depth: nearer is larger. Something nearer than his
	// body here hides him: only there the silhouette is drawn.
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.55 + 0.45 * rim);
}
"""
## His spot is larger and brighter than an enemy's: he is found in the crowd by it.
const HERO_SPOT_RADIUS := 1.0
const HERO_SPOT_STRENGTH := 0.85
const HERO_SPOT_GLOW := 1.4

var _xray: Array[MeshInstance3D] = []

const PUNCH := "Punch_Combo_1"
const ROLL := "Roll_Dodge_1"
## Seconds of Punch_Combo_1 for each punch of the series: from x to y. The blow
## lands near the start of each: the fists hit `fists/windup` after the press.
const PUNCHES: Array[Vector2] = [Vector2(0.50, 0.75), Vector2(0.82, 1.0), Vector2(1.02, 1.6)]
const PUNCH_SEC := 0.22
## The strike out of a dash: the double blow, quicker.
const DASH_STRIKE := Vector2(1.02, 1.45)
const DASH_STRIKE_SEC := 0.3
## The strong strike plays the same double blow over its windup and this after it.
const STRIKE_BLOW_SEC := 0.15
## The left arm stretched out (held while the hands are full), and the shove of the throw.
const ARM_OUT_AT := 0.62
const THROW := Vector2(1.25, 1.45)
const THROW_SEC := 0.18
## Roll_Dodge_1 from the dive to the end, over the dash and the moment after it.
const ROLL_FROM := 0.5
const ROLL_TO := 1.27
const ROLL_SEC := 0.36

var _fists: Fists
var _grab: Grab
var _strike: Strike
var _was_dashing: bool = false
var _was_holding: bool = false


func _ready() -> void:
	spot_radius = maxf(spot_radius, HERO_SPOT_RADIUS)
	spot_strength = maxf(spot_strength, HERO_SPOT_STRENGTH)
	spot_glow = maxf(spot_glow, HERO_SPOT_GLOW)
	super._ready()
	_build_xray()
	if host == null:
		return
	_fists = host.get_node_or_null(^"WeaponMount/Fists") as Fists
	_grab = host.get_node_or_null(^"WeaponMount/Grab") as Grab
	if _fists != null:
		_fists.swing_started.connect(_on_swing_started)
	_strike = host.get_node_or_null(^"WeaponMount/Strike") as Strike
	if _strike != null:
		_strike.windup_started.connect(_on_strike_windup)


func _drive(delta: float) -> void:
	var player := host as Player
	if player != null and has_model():
		var dashing := player.is_dashing()
		if dashing and not _was_dashing:
			face(player.velocity)
			play_action(ROLL, ROLL_SEC, ROLL_FROM, ROLL_TO)
		_was_dashing = dashing
		var holding := _grab != null and _grab.is_holding()
		if holding and not _was_holding:
			hold_pose(PUNCH, ARM_OUT_AT)
		elif _was_holding and not holding:
			play_action(PUNCH, THROW_SEC, THROW.x, THROW.y)
		_was_holding = holding
		if holding:
			face(_fists.aim_direction() if _fists != null else player.velocity)
	super._drive(delta)


func _on_swing_started() -> void:
	if not has_model():
		return
	if _fists.is_dash_striking():
		face(host.call(&"last_dash_direction"))
		play_action(PUNCH, DASH_STRIKE_SEC, DASH_STRIKE.x, DASH_STRIKE.y)
		return
	face(_fists.aim_direction())
	var step := clampi(_fists.combo_step(), 0, PUNCHES.size() - 1)
	var duration := _fists.tune(&"fists/finisher_recovery") if _fists.is_finisher() else PUNCH_SEC
	play_action(PUNCH, duration, PUNCHES[step].x, PUNCHES[step].y)


## The strong strike (rules §8в.1): the finisher's double blow over the windup
## and the blow, no clip of its own on the playtest.
func _on_strike_windup() -> void:
	if not has_model():
		return
	face(_strike.aim_direction())
	play_action(PUNCH, _strike.windup() + STRIKE_BLOW_SEC, DASH_STRIKE.x, DASH_STRIKE.y)


## The silhouette through the crowd: a copy of every mesh of the model, on the
## same skeleton, drawn only where something hides him.
func _build_xray() -> void:
	if not has_model():
		return
	var shader := Shader.new()
	shader.code = XRAY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"color", XRAY_COLOR)
	material.render_priority = XRAY_PRIORITY
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var ghost := mesh.duplicate() as MeshInstance3D
		ghost.name = "%sXray" % mesh.name
		ghost.material_override = material
		ghost.material_overlay = null
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.get_parent().add_child(ghost)
		ghost.transform = mesh.transform
		_xray.append(ghost)


## The copies that draw his silhouette through the crowd.
func xray_meshes() -> Array[MeshInstance3D]:
	return _xray
