## The look of the phantom creep: the creep's own states and clips (CreepLook) on the phantom's long body. Its model
## brings a bare skeleton; the clips are the creep's, borrowed off its model (MixamoClip), and its walk and run are
## paced by its own longer stride.
class_name PhantomLook
extends CreepLook

const LENDER := &"creep_blades"
## The creep's clips it borrows, and what of the hips' way each keeps.
const BORROWED: Dictionary[String, int] = {
	"Sneaky_Walk": MixamoClip.HIPS_HEIGHT, OWN_RUN: MixamoClip.HIPS_HEIGHT,
	ATTACK: MixamoClip.HIPS_HEIGHT, HIT: MixamoClip.HIPS_ALL,
}
## Of the creep's runs those whose stride on this body is the creep's speed: in the others its feet slid.
const STRIDES: Array[String] = [OWN_RUN, "run_fast"]
## How high its model lies in the fall (m): its elbow, longer than the creep's, else sinks in the floor.
const FALL_LIFT := 0.05
## How fast an action's own lift comes (m/s).
const ACTION_LIFT_SPEED := 1.0
## A clip's pace over the floor (planted_pace, model units a second), once a process.
static var _paces: Dictionary[String, float] = {}


func _ready() -> void:
	super._ready()
	if not has_model():
		return
	natural_walk_speed = _pace_of(walk_animation, natural_walk_speed)
	natural_run_speed = _pace_of(run_animation, natural_run_speed * run_pace) / run_pace
	_apply_movement(true)


func _own_runs() -> Array[String]:
	return STRIDES.duplicate()


func _take_model(scene: Node3D) -> void:
	_borrow(scene)
	super._take_model(scene)


## The creep's clips put into the library of `scene` (shared by the model's every instance: done once).
func _borrow(scene: Node3D) -> void:
	if scene == null:
		return
	var player := ArtModel.animation_player_of(scene)
	var bones := ArtModel.skeleton_of(scene)
	var lender := ArtModel.character_path(LENDER)
	if player == null or bones == null or not ResourceLoader.exists(lender):
		return
	var library := player.get_animation_library(&"")
	for clip_name: String in BORROWED:
		if library.has_animation(clip_name):
			continue
		var to_skeleton := player.get_node(player.root_node).get_path_to(bones)
		var clip := MixamoClip.retarget(load(lender) as PackedScene, bones, ArtModel.to_root(bones, scene), to_skeleton, BORROWED[clip_name], clip_name)
		if clip != null:
			library.add_animation(clip_name, clip)


## The speed `clip_name`'s planted foot goes at on this body (m/s); `fallback` where the clip has no such foot.
func _pace_of(clip_name: String, fallback: float) -> float:
	if not animation_player.has_animation(clip_name):
		return fallback
	if not _paces.has(clip_name):
		_paces[clip_name] = MixamoClip.planted_pace(animation_player.get_animation(clip_name), skeleton, ArtModel.to_root(skeleton, model))
	return _paces[clip_name] * model_scale if _paces[clip_name] > 0.05 else fallback


## On its long legs an attack stands on the floor by its own lift, not by the run's it broke off.
func _follow_ground(delta: float) -> void:
	if _action.is_empty() or _flinch == null:
		super._follow_ground(delta)
		return
	ground_lift = move_toward(ground_lift, FALL_LIFT if _action == HIT else lift_of(_action), ACTION_LIFT_SPEED * delta)
	if _flinch_left < 0.0:
		_flinch.position.y = ground_lift


func _gaits() -> Array[String]:
	var out := super._gaits()
	out.append_array([swing_clip, ATTACK])
	return out


## The corpse takes the model's place as it is: lifted for the fall first.
func _on_died(hit: HitInfo) -> void:
	if _flinch != null:
		_flinch.position.y = FALL_LIFT
	super._on_died(hit)
