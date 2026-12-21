## Task 105.2: Рояль (tier 4; 84.1: the accompanist grown into his piano - the man a
## character on Meshy's rig, the piano on legs a prop, as the Nomenklatura's chair; the
## lid's bite at all before it; armoured in front) on two models: the pianist
## (assets/characters/piano/fixed.glb) sits in the socket of his piano
## (assets/characters/piano/piano_prop.glb; its four legs cut apart in Blender,
## art/characters/pianist/piano.glb: Body, LegFL, LegFR, LegBL, LegBR, each leg's
## origin at its top). He plays all the time (Mixamo's «Playing A Run On A Piano»,
## seated): it is his idle, his move and his attack; his hurts and his death move his
## upper body only. The piano's legs step as he goes - a trot, the diagonal pairs
## together, as far as his speed asks.
##
## The piano rides his model (its corpse takes it along): before him, its keys to him.
extends Tier4Look

const PLAY := "piano_play"
const PIANO_PATH := "res://art/characters/pianist/piano.glb"
## The piano: its longest side (m: its height, the lid up), its turn (its keys, +Z of its
## file, to the man), where his hips sit
## in its socket (m over the floor), how far before his hips its middle stands (m).
const PIANO_LENGTH := 2.0
const PIANO_YAW := PI
const SEAT_HEIGHT := 0.95
const PIANO_AHEAD := 0.95
## The legs' step: radians at a full stride, strides a metre, the speed of a full stride.
const STEP_SWING := 0.45
const STEPS_A_METRE := 0.9
const FULL_STRIDE_SPEED := 2.0
const LEGS: Dictionary[String, float] = {"LegFL": 0.0, "LegBR": 0.0, "LegFR": PI, "LegBL": PI}

var piano: Node3D
var _legs: Dictionary[Node3D, float] = {}
var _rests: Dictionary[Node3D, Vector3] = {}
var _step: float = 0.0
## How high his model is lifted for his seat (m), found from the clip's hips.
var seat_lift: float = 0.0


func _run_path() -> String:
	return _own_anim(PLAY)


func _idle_clip() -> String:
	return PLAY


func _attack_path() -> String:
	return _own_anim(PLAY)


func _upper_only() -> bool:
	return true


func _hit_at(clip: Animation) -> float:
	return clip.length * 0.5 if clip != null else 0.0


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or not ResourceLoader.exists(PIANO_PATH):
		return
	piano = (load(PIANO_PATH) as PackedScene).instantiate() as Node3D
	piano.name = "Piano"
	var box := ArtModel.bounds(piano)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var metres := PIANO_LENGTH / maxf(longest, 0.001)
	model.add_child(piano)
	piano.scale = Vector3.ONE * metres / model_scale
	piano.rotation.y = PIANO_YAW
	for leg_name: String in LEGS:
		var leg := piano.find_child(leg_name, true, false) as Node3D
		if leg != null:
			_legs[leg] = LEGS[leg_name]
			_rests[leg] = leg.rotation
	_place_piano()
	dress_things([piano])


## His hips on the seat: the model lifted from the clip's hips to SEAT_HEIGHT; the piano
## kept on the floor under him, PIANO_AHEAD before his hips.
func _ground() -> void:
	super._ground()
	if not has_model() or animation_player == null:
		return
	var hips := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Hips") if skeleton != null else -1
	var clip_name := _named(IDLE)
	if hips >= 0 and animation_player.has_animation(clip_name):
		var pose := MixamoClip.pose_at(animation_player.get_animation(clip_name), skeleton, 0.0)
		var seated := (ArtModel.to_root(skeleton, model) * (pose[hips] as Transform3D).origin) * model_scale
		seat_lift = SEAT_HEIGHT - seated.y
		model.position.y += seat_lift
	_place_piano()


func _place_piano() -> void:
	if piano == null:
		return
	var box := ArtModel.bounds(piano)
	var centre := box.get_center()
	# In the model's space (its +Z his front): the piano's middle PIANO_AHEAD before
	# him, its foot on the floor however he is lifted.
	var floor_y := -(model.position.y) / model_scale
	piano.position = Vector3(0.0, 0.0, 0.0)
	var scaled := piano.transform * centre
	var foot := piano.transform * box.position
	piano.position = Vector3(-scaled.x, floor_y - foot.y, PIANO_AHEAD / model_scale - scaled.z)


func _drive(delta: float) -> void:
	super._drive(delta)
	if _legs.is_empty():
		return
	var speed := 0.0
	if host != null:
		speed = Vector2(host.velocity.x, host.velocity.z).length()
	var stride := clampf(speed / FULL_STRIDE_SPEED, 0.0, 1.0)
	_step += delta * speed * STEPS_A_METRE * TAU
	for leg: Node3D in _legs:
		var swing := sin(_step + _legs[leg]) * STEP_SWING * stride
		leg.rotation = _rests[leg] + Vector3(swing, 0.0, 0.0)
