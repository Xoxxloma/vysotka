## The plan 26 A1 sheet (the lead after 41d713e): the engineer's picking_up and
## putting_down ended with a hand 20 cm from where they begin - it jumped there at
## every loop and in every blend out of them (the blend plays the old clip on past
## its loop). AllyLook closes such a seam (SEAM_M, SEAM_SEC: its last 0.8 s blended
## to its start pose). Every work and talk clip of the three: a hand ends within
## SEAM_OK of its start; the engineer's two played across their loop and blended out
## of their end into each clip that may follow: a hand never steps JUMP_M in a frame
## (the sheet's measure).
extends TestCase

const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const SEAM_OK := 0.02
const JUMP_M := 0.10
const HANDS: Array[String] = ["LeftHand", "RightHand"]


func _art() -> bool:
	return ArtModel.models_on() and ResourceLoader.exists(ArtModel.character_path(&"engineer"))


## The basement with the three at their places; who -> AllyFigure.
func _basement() -> Dictionary:
	var arena := Arena.new()
	arena.layout = Basement.make(false)
	add_node(arena)
	var out := {}
	for entry: Array in Basement.ALLIES:
		var figure := (load("res://allies/%s.tscn" % entry[0]) as PackedScene).instantiate() as AllyFigure
		var at: Vector2 = entry[1]
		figure.position = Vector3(at.x, 0.0, at.y)
		figure.rotation.y = deg_to_rad(entry[2])
		arena.add_child(figure)
		out[entry[0]] = figure
	return out


func _hand_bones(skeleton: Skeleton3D) -> Array[int]:
	var out: Array[int] = []
	for hand in HANDS:
		out.append(skeleton.find_bone(MixamoClip.BONE_PREFIX + hand))
	return out


func test_every_clip_s_hands_end_where_they_begin() -> bool:
	if not _art():
		return true
	var figures := await _basement()
	await frames(3)
	for who in WHO:
		var figure: AllyFigure = figures[who]
		check(figure.look != null and figure.look.has_model(), "control: %s on its model" % who)
		if figure.look == null or not figure.look.has_model():
			continue
		var skeleton := figure.look.skeleton
		var hands := _hand_bones(skeleton)
		check(not hands.has(-1), "control: %s has both hands" % who)
		var unit := skeleton.global_basis.get_scale().x
		var clips := Array(figure.work_clips()) + Array(figure.talk_clips())
		check(clips.size() >= 5, "control: %s has its clips: %s" % [who, clips])
		for clip: String in clips:
			var seam := AllyLook.seam_of(figure.look.animation_player.get_animation(clip), skeleton, hands) * unit
			check(seam < SEAM_OK, "A1: %s's %s ends with a hand %.3f m from its start (at most %.2f)" % [who, clip.get_file(), seam, SEAM_OK])
	return true


func test_the_engineer_s_hands_go_on_smoothly_past_the_seam() -> bool:
	if not _art():
		return true
	var figures := await _basement()
	await frames(3)
	var figure: AllyFigure = figures[&"engineer"]
	var look := figure.look
	check(look != null and look.has_model(), "control: the engineer on his model")
	if look == null or not look.has_model():
		return true
	look.set_process(false)
	var player := look.animation_player
	var skeleton := look.skeleton
	var hands := _hand_bones(skeleton)
	var clips := Array(figure.work_clips()) + Array(figure.talk_clips())
	for file in ["picking_up", "putting_down"]:
		var clip := "%s/%s" % [AllyLook.LIBRARY, file]
		check(player.has_animation(clip), "control: the engineer has %s" % file)
		if not player.has_animation(clip):
			continue
		var length := player.get_animation(clip).length
		# Across its loop: from 0.3 s before its end to 0.3 s past it.
		player.play(clip, 0.0)
		player.seek(length - 0.3, true)
		var most := await _most_step(skeleton, hands, 36)
		check(most < JUMP_M, "A1: the engineer's %s across its loop: a hand steps %.3f m in a frame (under %.2f)" % [file, most, JUMP_M])
		# Out of its end into each clip that may follow, as AllyLook goes on.
		var allowed: Variant = look.next_clips.get(file)
		for next: String in clips:
			if next == clip or (allowed != null and not (allowed as Array).has(next.get_file())):
				continue
			player.play(clip, 0.0)
			player.seek(length - 0.02, true)
			await frames(2)
			player.play(next, AllyLook.CLIP_BLEND_SEC)
			player.seek(0.0, true)
			most = await _most_step(skeleton, hands, roundi(AllyLook.CLIP_BLEND_SEC * 60.0) + 4)
			check(most < JUMP_M, "A1: the engineer's %s -> %s: a hand steps %.3f m in a frame (under %.2f)" % [file, next.get_file(), most, JUMP_M])
	return true


## The biggest step a hand makes in a frame over `count` frames (world metres).
func _most_step(skeleton: Skeleton3D, hands: Array[int], count: int) -> float:
	var last := {}
	var most := 0.0
	for i in count:
		await frames(1)
		for hand in hands:
			var at := skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin
			if last.has(hand):
				most = maxf(most, at.distance_to(last[hand]))
			last[hand] = at
	return most
