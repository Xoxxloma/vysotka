## Task 89 (the author on the test build: «заготовки, которые перк бригады, летят без
## анимации, просто какими-то кривыми кирпичами»): how «Горячий цех»'s billet (HotBillet)
## looks and leaves the phantom's hand.
## - The billet: a square bar of steel with its long edges and its ends chamfered (as the
##   billets on the lathe hall's rack, assets/props/tier2/blank_rack - none of the Meshy
##   rack's pieces is a whole bar, so it is made here). Its faces glow brighter than its
##   chamfers (an emission ramp by face, `u` of its UV): from above, as it tumbles, its
##   edges read and it does not go flat white. White-hot, no red and no orange.
## - The throw: the killed phantom's body (its corpse, CharacterVisual) turns to the
##   billet's target and throws it overarm - the shooter's Crouch_Pull_and_Throw, put on
##   a skeleton that has no throw of its own (MixamoClip.retarget, once a model, drawn
##   up by warm()) - its death played on after. The billet rides in its right hand till
##   the release (HotBillet.HOLD_SEC), then flies.
extends RefCounted

## The bar (m): its length, its square's side, its long edges' and its ends' chamfers.
const LENGTH := 0.72
const SIDE := 0.2
const CHAMFER := 0.045
const END_CHAMFER := 0.035
## The emission ramp's place (`u`) of each kind of face: the four sides (two and two,
## so its turn reads), the long chamfers, the ends' chamfers, the ends.
const U_SIDE := 1.0
const U_SIDE_TWO := 0.82
const U_CHAMFER := 0.15
const U_END_CHAMFER := 0.3
const U_END := 0.75
## The ramp: its dull end (a chamfer's glow under the white-hot faces, the glow's
## energy on it) and its middle - pale, no red; white at its top.
const DULL := Color(0.07, 0.065, 0.055)
const MIDDLE := Color(0.3, 0.28, 0.24)

## The throw: Crouch_Pull_and_Throw (the shooter's own), from the arm drawn back behind
## (SWING_FROM) through the release, hand high in front (RELEASE_AT), to the follow
## through (SWING_TO) - seconds of the clip (measured on the creep's and the shooter's
## skeletons: the right hand from 1.1 m behind to 1.6 m in front, 3.3 -> 3.65).
const THROW := "Crouch_Pull_and_Throw"
const THROW_FROM_MODEL := &"shooter"
const THROW_LIBRARY := &"hot_billet"
const SWING_FROM := 3.3
const RELEASE_AT := 3.65
const SWING_TO := 4.4
const BLEND := 0.05
const HAND := "mixamorig_RightHand"
const HAND_MIDDLE := "mixamorig_RightHandMiddle1"
## Its corpse is the one this near where it died (m).
const CORPSE_NEAR := 0.3

## The throw put on each model with none of its own (model name -> Animation), kept.
static var _throws: Dictionary = {}
static var _ramp: GradientTexture1D
static var _mesh: ArrayMesh

## The body throwing (the corpse's skeleton) and its hand; none: the billet's own wind-up.
var skeleton: Skeleton3D
var hand: int = -1


## The bar's mesh, made once.
static func bar_mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = _make_bar()
	return _mesh


## The glow by face (dull to white-hot): its albedo and its emission, the same texture.
static func ramp() -> GradientTexture1D:
	if _ramp == null:
		var gradient := Gradient.new()
		gradient.set_color(0, DULL)
		gradient.set_color(1, Color.WHITE)
		gradient.add_point(0.5, MIDDLE)
		_ramp = GradientTexture1D.new()
		_ramp.gradient = gradient
		_ramp.width = 64
	return _ramp


## A chamfered square bar along X: its octagon's long faces, its ends' chamfers and caps,
## flat shaded, each face's `u` its glow.
static func _make_bar() -> ArrayMesh:
	var half := SIDE * 0.5
	var body := LENGTH * 0.5 - END_CHAMFER
	var section := _octagon(half, CHAMFER)
	var inner := _octagon(half - END_CHAMFER, maxf(CHAMFER - END_CHAMFER * 0.4, 0.01))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := section.size()
	for index in count:
		var next := (index + 1) % count
		var u := U_CHAMFER if index % 2 == 1 else (U_SIDE if index % 4 == 0 else U_SIDE_TWO)
		var a := Vector3(-body, section[index].x, section[index].y)
		var b := Vector3(body, section[index].x, section[index].y)
		var c := Vector3(body, section[next].x, section[next].y)
		var d := Vector3(-body, section[next].x, section[next].y)
		_quad(tool, a, b, c, d, u)
		for side: float in [-1.0, 1.0]:
			var x0 := body * side
			var x1 := LENGTH * 0.5 * side
			_quad(tool, Vector3(x0, section[index].x, section[index].y), Vector3(x1, inner[index].x, inner[index].y),
				Vector3(x1, inner[next].x, inner[next].y), Vector3(x0, section[next].x, section[next].y), U_END_CHAMFER)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(LENGTH * 0.5 * side, 0.0, 0.0)
		for index in count:
			var next := (index + 1) % count
			_triangle(tool, middle, Vector3(middle.x, inner[index].x, inner[index].y), Vector3(middle.x, inner[next].x, inner[next].y), U_END)
	return tool.commit()


## The square of `half` with its corners cut by `cut`, round from +Y: (y, z) points,
## the sides at the even edges, the chamfers at the odd.
static func _octagon(half: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(half, -half + cut), Vector2(half, half - cut), Vector2(half - cut, half),
		Vector2(-half + cut, half), Vector2(-half, half - cut), Vector2(-half, -half + cut),
		Vector2(-half + cut, -half), Vector2(half - cut, -half)])


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float) -> void:
	_triangle(tool, a, b, c, u)
	_triangle(tool, a, c, d, u)


## One flat face, wound clockwise seen from outside (Godot's front), its normal out of
## the bar's middle.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, u: float) -> void:
	var out := (a + b + c) / 3.0
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = -normal
	for point: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(u, 0.5))
		tool.add_vertex(point)


## The throw on the corpse of `model` (named `model_name`): it turns to `toward` and
## throws, its hand at the release in `hold` s, its death played on after. False: no
## corpse or no skeleton (the billet winds up on its own).
func swing(model: Node3D, model_name: StringName, toward: Vector3, hold: float) -> bool:
	if model == null or not is_instance_valid(model) or not model.is_inside_tree() or model.is_queued_for_deletion():
		return false
	var corpse := model.get_parent() as Node3D
	if corpse == null or not corpse.is_in_group(CharacterVisual.CORPSES_GROUP):
		return false
	var bones := ArtModel.skeleton_of(model)
	var player := ArtModel.animation_player_of(model)
	if bones == null or player == null:
		return false
	var throw := _throw_on(player, model, bones, model_name)
	if throw.is_empty():
		return false
	hand = bones.find_bone(HAND_MIDDLE)
	if hand < 0:
		hand = bones.find_bone(HAND)
	if hand < 0:
		return false
	skeleton = bones
	# Facing its target: the model's front is its +Z.
	var front := model.global_basis.z
	var want := toward - corpse.global_position
	front.y = 0.0
	want.y = 0.0
	if front.length_squared() > 0.0001 and want.length_squared() > 0.0001:
		corpse.global_basis = Basis(Vector3.UP, front.signed_angle_to(want, Vector3.UP)) * corpse.global_basis
	# Its death as CharacterVisual began it, played on after the throw.
	var death := player.current_animation
	var death_at := player.current_animation_position
	var death_speed := player.get_playing_speed()
	var death_end := player.get_section_end_time() if player.has_section() else -1.0
	var speed := (RELEASE_AT - SWING_FROM) / maxf(hold, 0.01)
	player.speed_scale = 1.0
	player.play_section(throw, SWING_FROM, SWING_TO, BLEND, speed)
	player.seek(SWING_FROM, true)
	if not death.is_empty():
		corpse.create_tween().tween_callback(func() -> void:
			if is_instance_valid(player) and player.has_animation(death):
				player.play_section(death, death_at, death_end, BLEND * 2.0, death_speed)
				player.seek(death_at, true)).set_delay((SWING_TO - SWING_FROM) / speed)
	return true


## The model of the corpse `enemy` has just left where it stands (CharacterVisual: the
## newest corpse beside it); null: none.
static func corpse_model_of(enemy: Node3D) -> Node3D:
	var place := enemy.get_parent() if is_instance_valid(enemy) else null
	if place == null:
		return null
	for index in range(place.get_child_count() - 1, -1, -1):
		var corpse := place.get_child(index) as Node3D
		if corpse == null or not corpse.is_in_group(CharacterVisual.CORPSES_GROUP) or corpse.get_child_count() == 0:
			continue
		if Enemy.flat_distance(corpse.global_position, enemy.global_position) < CORPSE_NEAR:
			return corpse.get_child(0) as Node3D
		return null
	return null


## Where the throwing hand is now; its grip on the bar (none: Vector3.INF).
func hand_point() -> Vector3:
	if skeleton == null or not is_instance_valid(skeleton) or hand < 0:
		return Vector3.INF
	return skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin


## The throw's name on `player`: the model's own, or the shooter's put on its skeleton
## (kept for the model; a library on this player). "": none.
static func _throw_on(player: AnimationPlayer, model: Node3D, bones: Skeleton3D, model_name: StringName) -> String:
	if player.has_animation(THROW):
		return THROW
	var name := String(THROW_LIBRARY) + "/" + THROW
	if player.has_animation(name):
		return name
	var clip := throw_for(model, bones, player, model_name)
	if clip == null:
		return ""
	var library := AnimationLibrary.new()
	library.add_animation(THROW, clip)
	player.add_animation_library(THROW_LIBRARY, library)
	return name


## The shooter's throw put on `bones` of `model` (kept by `model_name`); null: no clip.
static func throw_for(model: Node3D, bones: Skeleton3D, player: AnimationPlayer, model_name: StringName) -> Animation:
	if _throws.has(model_name):
		return _throws[model_name]
	var path := ArtModel.character_path(THROW_FROM_MODEL)
	var clip: Animation = null
	if ResourceLoader.exists(path):
		var to_skeleton := player.get_node(player.root_node).get_path_to(bones)
		clip = MixamoClip.retarget(load(path) as PackedScene, bones, ArtModel.to_root(bones, model), to_skeleton, MixamoClip.HIPS_HEIGHT, THROW)
	if clip != null:
		clip.loop_mode = Animation.LOOP_NONE
	_throws[model_name] = clip
	return clip


## Engineering §7: the phantoms' throws put on their skeletons at a room's build, not at
## the first throw (~20 ms a model): the creep's and the shooter's phantoms' models.
static func warm_throws() -> void:
	for shooter: bool in [false, true]:
		var scene := Phantom.scene(shooter)
		if scene == null:
			continue
		var enemy := scene.instantiate()
		var look := enemy.find_child("Look", true, false) as CharacterVisual
		var model_name: StringName = look.model_name if look != null else &""
		enemy.free()
		if model_name.is_empty() or _throws.has(model_name):
			continue
		var model := ArtModel.load_scene(ArtModel.character_path(model_name))
		if model == null:
			continue
		var bones := ArtModel.skeleton_of(model)
		var player := ArtModel.animation_player_of(model)
		if bones != null and player != null and not player.has_animation(THROW):
			throw_for(model, bones, player, model_name)
		model.free()
