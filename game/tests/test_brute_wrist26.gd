## The plan 26 A1 sheet (the lead after 4d7b83a): the author's «рука в бинтах
## деформированная» in his «длинная атака» - the brute's bandaged left fist bent
## 102 degrees off its forearm in the grab (Mixamo «Grab And Slam») and its skin
## folded. BruteLook holds it to WRIST_MAX (MixamoClip.clamp_bend): in his grab
## and its windup the left hand bends at most that (the sheet's measure: its
## swing off its rest against the forearm), the clip as made past 90 (control).
## The brute, the Brigade worker and the loader wear his look. The lead after
## 95dabcb: his own clips of OWN_HELD (his walk, his deaths) held as well, as made
## past 80 (control).
extends TestCase

## (Task 28: the Brigade's worker wears its own model and look now, BrigadeLook;
## the loader too, LoaderLook.)
const SCENES := ["res://enemies/brute.tscn"]
const SLACK := 0.5


func _look_of(host: Node) -> BruteLook:
	for node in host.find_children("*", "Node3D", true, false):
		if node is BruteLook:
			return node as BruteLook
	return null


## The left wrist's worst bend over `clip` (degrees), by its keys (pose_at).
static func _worst_bend(clip: Animation, skeleton: Skeleton3D) -> float:
	var hand := skeleton.find_bone(BruteLook.LEFT_HAND)
	var forearm := skeleton.get_bone_parent(hand)
	var rest := skeleton.get_bone_rest(hand).basis.orthonormalized().get_rotation_quaternion()
	var worst := 0.0
	var steps := maxi(int(clip.length * 60.0), 2)
	for step in steps + 1:
		var pose: Dictionary = MixamoClip.pose_at(clip, skeleton, clip.length * step / steps)
		var local := ((pose[forearm] as Transform3D).basis.orthonormalized().inverse() * (pose[hand] as Transform3D).basis.orthonormalized()).get_rotation_quaternion()
		var turn := (rest.inverse() * local).normalized()
		var twist := Quaternion(0.0, turn.y, 0.0, turn.w).normalized()
		var swing := turn * twist.inverse()
		worst = maxf(worst, rad_to_deg(2.0 * acos(clampf(absf(swing.w), 0.0, 1.0))))
	return worst


func test_the_bandaged_fist_bends_no_more_than_its_skin_follows() -> bool:
	if not ArtModel.models_on():
		return true
	for path: String in SCENES:
		var host := (load(path) as PackedScene).instantiate() as Node3D
		add_node(host)
		await frames(3)
		var look := _look_of(host)
		check(look != null and look.has_model(), "control: %s wears the brute's look on its model" % path.get_file())
		if look == null or not look.has_model():
			continue
		var skeleton := look.skeleton
		check(skeleton.find_bone(BruteLook.LEFT_HAND) >= 0, "control: %s has its left hand" % path.get_file())
		for clip_name in [look.grab_clip, look.grab_windup_clip] + Array(BruteLook.OWN_HELD):
			check(not clip_name.is_empty() and look.animation_player.has_animation(clip_name), "control: %s has its grab clip %s" % [path.get_file(), clip_name])
			if clip_name.is_empty() or not look.animation_player.has_animation(clip_name):
				continue
			var worst := _worst_bend(look.animation_player.get_animation(clip_name), skeleton)
			check(worst <= BruteLook.WRIST_MAX + SLACK, "A1: %s's %s bends its bandaged left fist %.0f degrees (at most %.0f)" % [path.get_file(), clip_name, worst, BruteLook.WRIST_MAX])
		host.queue_free()
		await frames(1)
	return true


func test_the_clip_as_made_bends_it_past_90() -> bool:
	if not ArtModel.models_on():
		return true
	var host := (load(SCENES[0]) as PackedScene).instantiate() as Node3D
	add_node(host)
	await frames(3)
	var look := _look_of(host)
	check(look != null and look.has_model(), "control: the brute on his model")
	if look == null or not look.has_model():
		return true
	var path := BruteLook.GRAB_DIR.path_join(BruteLook.GRAB_CLIP + ".fbx")
	check(ResourceLoader.exists(path), "control: the grab's file %s" % path)
	if not ResourceLoader.exists(path):
		return true
	var skeleton := look.skeleton
	var player := look.animation_player
	var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
	var made := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, look.model), to_skeleton, MixamoClip.HIPS_HEIGHT)
	check(made != null, "control: the grab put on his skeleton")
	if made == null:
		return true
	var worst := _worst_bend(made, skeleton)
	check(worst > 90.0, "control: the grab as made bends his left fist past 90 degrees: %.0f" % worst)
	var held := made.duplicate(true) as Animation
	var changed := MixamoClip.clamp_bend(held, skeleton, BruteLook.LEFT_HAND, BruteLook.WRIST_MAX)
	check(changed > 0, "clamp_bend changed its keys past the limit: %d" % changed)
	check(_worst_bend(held, skeleton) <= BruteLook.WRIST_MAX + SLACK, "clamp_bend holds it to %.0f: %.0f" % [BruteLook.WRIST_MAX, _worst_bend(held, skeleton)])
	return true


func test_his_own_clips_as_made_bend_it_past_80() -> bool:
	if not ArtModel.models_on() or not ResourceLoader.exists(ArtModel.character_path(&"brute")):
		return true
	var host := (load(SCENES[0]) as PackedScene).instantiate() as Node3D
	add_node(host)
	await frames(3)
	var look := _look_of(host)
	check(look != null and look.has_model(), "control: the brute on his model")
	if look == null or not look.has_model():
		return true
	# The model as imported, not the one his look holds (its clips clamped in place).
	var made := (ResourceLoader.load(ArtModel.character_path(&"brute"), "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var player := ArtModel.animation_player_of(made)
	check(player != null, "control: the model as made has its player")
	if player != null:
		for clip_name: String in BruteLook.OWN_HELD:
			check(player.has_animation(clip_name), "control: the model as made has %s" % clip_name)
			if player.has_animation(clip_name):
				var worst := _worst_bend(player.get_animation(clip_name), look.skeleton)
				check(worst > 80.0, "control: his %s as made bends the bandaged fist past 80: %.0f" % [clip_name, worst])
	made.free()
	return true
