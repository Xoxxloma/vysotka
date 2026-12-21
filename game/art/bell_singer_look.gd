## Task 105.2: a singer of «Колокол» (tier 4's support, task 103: three singers in bell
## robes back to back, a slow walk to 4.5 m of the hero, the dome round them) on her
## model (assets/characters/bell_singer). She stands breathing (the hero's idle), goes
## on Mixamo's «Singing While Walking On Stage» (her slow walk, singing), and sings it
## as her attack (the upper body only, the feet where they stand).
##
## Her robe parted in front and showed the legs (the lead: close the bell in Godot if it
## is cheap): a cone of the robe's dark from her waist to the floor round her legs,
## riding her hips' height and place but upright - a bell, as the concept.
extends Tier4Look

const SING := "singing_walk"
## Her slow walk (task 103: the three go at 2.5 m/s).
const WALK := 2.5
## The bell (m): its top's radius at the waist, its foot's, how far over the floor its
## top sits (a share of her height), its paint (the robe's graphite).
const BELL_TOP := 0.2
const BELL_FOOT := 0.62
const BELL_TOP_SHARE := 0.55
const ROBE := Color(0.26, 0.26, 0.28)

var bell: MeshInstance3D
var _hips: int = -1


func _run_path() -> String:
	return _own_anim(SING)


func _attack_path() -> String:
	return _own_anim(SING)


func _hit_at(clip: Animation) -> float:
	return clip.length * 0.5 if clip != null else 0.0


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model():
		return
	_hips = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Hips") if skeleton != null else -1
	var top := height * BELL_TOP_SHARE
	var cone := CylinderMesh.new()
	cone.top_radius = BELL_TOP
	cone.bottom_radius = BELL_FOOT
	cone.height = top
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	bell = MeshInstance3D.new()
	bell.name = "Bell"
	bell.mesh = cone
	bell.material_override = paint(ROBE)
	var holder := Node3D.new()
	holder.name = "BellHolder"
	model.add_child(holder)
	holder.add_child(bell)
	# In metres, upright: the model is drawn model_scale times its file.
	holder.scale = Vector3.ONE / model_scale
	bell.position = Vector3(0.0, top * 0.5, 0.0)
	dress_things([holder])


## The bell under her hips, upright, its foot on the floor.
func _drive(delta: float) -> void:
	super._drive(delta)
	if bell == null or _hips < 0:
		return
	var hips := ArtModel.to_root(skeleton, model) * skeleton.get_bone_global_pose(_hips).origin
	var holder := bell.get_parent() as Node3D
	holder.position = Vector3(hips.x, -model.position.y / model_scale, hips.z)


## Her walk is slow and the bell hides her feet: its clip plays at its own pace at her
## walk's speed (WALK, m/s) - the clip's own pace (its stage walk barely moves) would
## have it spin at the base's cap.
func _pace(_run: Variant, _to_model: Transform3D) -> float:
	return WALK / maxf(model_scale, 0.0001)
