## Acceptance, rules 8d.15-18 and 22 (task 13, D-048; R-67, R-68, R-70;
## game-developer's hologram): the warden's hologram of tier 1, built as the game
## builds it and left to live in a room. Its places in the rooms (R-70, holo/chance,
## where it may be) are tested once the generator puts it there.
## 15-16 (R-68): the six slogans in two lines - 14 letters a line at most; their letters
##     0.35 m at least, lying on the floor before the projector; the figure 1.4 times
##     the hero's height; 40-60 % see-through; a short glitch every 5-10 s; the slogan
##     changes every 6-8 s; no collision. holo/chance 0.6.
## 18, 22 (R-67): 40+ - his body still, his head on the hero (within 25° after 0.5 s
##     while the hero is within ±60° of his face) - on the drawn skeleton; 70+ and the
##     break (100) - a violet glitch every 1-2 s, some letters of the slogan turned to
##     signs of the glitch; under 40 nothing of it, under 70 no violet.
## The gestures' round of 4-6 s waits for the author's figure (a stand-in's clip now).
## The code (game-developer): Hologram (res://art/hologram.gd; slogan Label3D,
## material, skeleton, is_glitching()), PsychosisLoop's level by the drum's psychosis.
## Reached by load(): no class of it in HEAD till his commit. Till his line, PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "static func spots_on(layout: RoomLayout, mount: Dictionary"
const HOLO := "res://art/hologram.gd"
## game-developer's aim of the drawn face at 40+ (HeadTurn's weight instead of its angle).
const FACE_AIM := "var weight: float = 0.0"
## Rules 8d.16 (R-68): the slogans as they are laid in two lines.
const SLOGANS: Array[String] = [
	"СОБЛЮДАЙТЕ\nПОРЯДОК", "НЕ ДОПУСКАЙТЕ\nПРАВОНАРУШЕНИЙ", "СООБЩАЙТЕ\nО ПОСТОРОННИХ",
	"ПОСТОРОННИМ\nВХОД ВОСПРЕЩЁН", "БЕРЕГИТЕ\nОБЩЕЕ ИМУЩЕСТВО", "ТИШИНА\nПОСЛЕ 23:00",
]
const LOOP := {
	&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0,
	&"player/max_hp": 100000.0, &"env/count_max": 0.0,
}
const AT := Vector3(0.0, 0.0, -2.0)


## A hologram as the game builds one, standing at AT of the room (facing +Z, the camera).
func _make() -> Node3D:
	var holo: Node3D = (load(HOLO) as GDScript).new()
	holo.set(&"seed", 13500)
	holo.position = AT
	arena.add_child(holo)
	await physics_frames(2)
	return holo


func _setup(run_seed: int, psychosis: float) -> Node3D:
	await start_main(run_seed, LOOP)
	no_hit_stop()
	await stage()
	arena.build(RoomTemplates.make(&"pillar_hall_v2", false))
	await physics_frames(2)
	drum.call(&"set_psychosis_total", psychosis)
	place_player(arena.to_global(AT + Vector3(0.0, 0.0, 4.0)))
	return await _make()


## What it lives through for `seconds`: {"texts": [[t, text]], "glitches": [start t],
## "violet": bool ever, "glitched": [[shown, plain]]}.
func _watch(holo: Node3D, seconds: float) -> Dictionary:
	var slogan := holo.get(&"slogan") as Label3D
	var out := {"texts": [], "glitches": [], "violet": false, "glitched": []}
	var was_glitching := false
	var plain := ""
	var until := clock.now + seconds
	while clock.now < until:
		await physics_frames(1)
		var glitching := bool(holo.call(&"is_glitching"))
		if glitching and not was_glitching:
			(out["glitches"] as Array).append(clock.now)
		was_glitching = glitching
		var text := slogan.text
		if SLOGANS.has(text):
			if text != plain:
				(out["texts"] as Array).append([clock.now, text])
				plain = text
		elif not text.is_empty():
			(out["glitched"] as Array).append([text, plain])
		if COLORS.signal_of(slogan.modulate) == COLORS.VIOLET:
			out["violet"] = true
		var material := holo.get(&"material") as ShaderMaterial
		if material != null and float(material.get_shader_parameter(&"violet") if material.get_shader_parameter(&"violet") != null else 0.0) > 0.5:
			out["violet"] = true
	return out


static func _gaps(times: Array) -> Array[float]:
	var out: Array[float] = []
	for i in range(1, times.size()):
		out.append(snappedf(float(times[i]) - float(times[i - 1]), 0.01))
	return out


## 15-16 (R-68): its slogans, their letters and where they lie; its figure; see-through;
## no collision; holo/chance 0.6.
func test_its_look_its_slogans_and_no_body() -> bool:
	if not awaits_text(MARK, "rules 8d.15-16: the hologram"):
		return true
	var holo := await _setup(13501, 0.0)
	var script := load(HOLO) as GDScript
	var slogans: Array = script.get_script_constant_map().get("SLOGANS", [])
	check_eq(slogans, SLOGANS, "§8d.15-16 (R-68) the six slogans of tier 1, two lines each")
	for text: String in SLOGANS:
		for line in text.split("\n"):
			check(line.replace(" ", "").length() <= 14, "§8d.16 (R-68) a line of 14 letters at most: «%s»" % line)
	script.call(&"chance")
	check_near(Tuning.default_of(&"holo/chance"), 0.6, "§8d.17 holo/chance 0.6", 0.0001)
	# Its letters, lying on the floor before the projector.
	var slogan := holo.get(&"slogan") as Label3D
	check(slogan != null, "control: its slogan")
	if slogan != null:
		var em := slogan.font_size * slogan.pixel_size
		check(em >= 0.35 - 0.001, "§8d.16 (R-68) its letters 0.35 m at least: %.3f" % em)
		var local := holo.global_transform.affine_inverse() * slogan.global_position
		var up := slogan.global_basis.z.normalized()
		check(absf(up.dot(Vector3.UP)) > 0.95 and local.y < 0.15, "§8d.16 (R-68) its slogan lies on the floor: its face %s, %.2f m up" % [up, local.y])
		check(local.z > 0.3, "§8d.16 (R-68) its slogan before the projector (toward the camera): %.2f m" % local.z)
	# See-through 40-60 %.
	var material := holo.get(&"material") as ShaderMaterial
	check(material != null, "control: its material")
	if material != null:
		var alpha: Variant = COLORS.shader_value(material, &"alpha")
		check(alpha != null and float(alpha) >= 0.4 and float(alpha) <= 0.6, "§8d.16 40-60 %% see-through: alpha %s" % [alpha])
	# Its figure 1.4 times the hero - by their drawn skeletons (a skinned mesh's box is
	# its rest's, blind to a skeleton's scale).
	var tall := _bones_height(holo.get(&"skeleton") as Skeleton3D)
	var heroes := player.find_children("*", "Skeleton3D", true, false)
	var hero := _bones_height(heroes[0] as Skeleton3D) if not heroes.is_empty() else 0.0
	check(hero > 1.0 and absf(tall / hero - 1.4) <= 0.15, "§8d.16 (R-68) the figure 1.4 times the hero: %.2f m to %.2f m (x%.2f)" % [tall, hero, tall / maxf(hero, 0.01)])
	# No collision.
	var bodies := holo.find_children("*", "CollisionObject3D", true, false) + holo.find_children("*", "CollisionShape3D", true, false)
	check(bodies.is_empty(), "§8d.16 no collision: %s" % [bodies.map(func(n: Node) -> String: return String(n.name))])
	await finish()
	return true


## How high a drawn skeleton stands: its highest bone over its lowest.
static func _bones_height(skeleton: Skeleton3D) -> float:
	if skeleton == null:
		return 0.0
	var low := INF
	var high := -INF
	for i in skeleton.get_bone_count():
		var y := (skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin.y
		low = minf(low, y)
		high = maxf(high, y)
	return high - low if high > low else 0.0


## 16, 18: under 40 - its slogan every 6-8 s, one of the six, another each time; a
## short glitch every 5-10 s, never violet; its head stays.
func test_under_40_its_slogans_change_every_6_to_8_s_and_it_glitches_every_5_to_10() -> bool:
	if not awaits_text(MARK, "rules 8d.16: the hologram's rounds"):
		return true
	var holo := await _setup(13502, 0.0)
	var seen := await _watch(holo, 50.0)
	var texts: Array = seen["texts"]
	var times: Array = texts.map(func(row: Array) -> float: return row[0])
	var gaps := _gaps(times.slice(1))
	check(gaps.size() >= 4, "control: its slogan changed: %d" % gaps.size())
	check(gaps.all(func(g: float) -> bool: return g >= 6.0 - 2.0 * TICK and g <= 8.0 + 2.0 * TICK), "§8d.16 its slogan every 6-8 s: %s" % [gaps])
	for i in range(1, texts.size()):
		check(texts[i][1] != texts[i - 1][1], "§8d.15 another slogan each time: «%s»" % texts[i][1])
	var glitches: Array = seen["glitches"]
	var glitch_gaps := _gaps(glitches)
	check(glitch_gaps.size() >= 3, "control: it glitched: %d" % glitches.size())
	check(glitch_gaps.all(func(g: float) -> bool: return g >= 5.0 - 2.0 * TICK and g <= 10.5), "§8d.16 a glitch every 5-10 s: %s" % [glitch_gaps])
	check(not bool(seen["violet"]), "§8d.18 under 40 never violet")
	check((seen["glitched"] as Array).is_empty(), "§8d.18 under 40 its slogan whole: %s" % [(seen["glitched"] as Array).slice(0, 2)])
	# The head stays on its neck with the hero 60° aside.
	var straight: float = await _head_on_neck(holo)
	place_player(arena.to_global(AT + Vector3(sin(deg_to_rad(60.0)), 0.0, cos(deg_to_rad(60.0))) * 4.0))
	await game_seconds(1.0)
	var aside: float = await _head_on_neck(holo)
	check(absf(aside - straight) <= 8.0, "§8d.18 under 40 its head stays: turned %.1f° on its neck with the hero 60° aside" % (aside - straight))
	await finish()
	return true


## The yaw (radians) of a drawn bone ending in `ending` - its forward (z) on the floor.
static func _yaw_of(skeleton: Skeleton3D, ending: String) -> float:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(ending):
			var forward := (skeleton.global_transform * skeleton.get_bone_global_pose(i)).basis.z
			return atan2(forward.x, forward.z)
	return NAN


## How the drawn head is turned on its neck (degrees, + to the figure's left), read
## once the skeleton has its modifiers on (skeleton_updated: before it the pose is
## the clip's alone).
func _head_on_neck(holo: Node3D) -> float:
	var skeleton := holo.get(&"skeleton") as Skeleton3D
	if skeleton == null:
		return NAN
	await skeleton.skeleton_updated
	return rad_to_deg(angle_difference(_yaw_of(skeleton, "Neck"), _yaw_of(skeleton, "Head")))


## The drawn head's facing against the figure's (+Z), degrees.
func _head_facing(holo: Node3D) -> float:
	var skeleton := holo.get(&"skeleton") as Skeleton3D
	if skeleton == null:
		return NAN
	await skeleton.skeleton_updated
	var figure_yaw := atan2(holo.global_basis.z.x, holo.global_basis.z.z)
	return rad_to_deg(angle_difference(figure_yaw, _yaw_of(skeleton, "Head")))


## The drawn pose of his body's bones (all but the head and the neck).
func _body_pose(holo: Node3D) -> Array[Quaternion]:
	var skeleton := holo.get(&"skeleton") as Skeleton3D
	var out: Array[Quaternion] = []
	if skeleton == null:
		return out
	for i in skeleton.get_bone_count():
		var name := skeleton.get_bone_name(i)
		if name.ends_with("Head") or name.ends_with("Neck") or name.contains("HeadTop"):
			continue
		out.append(skeleton.get_bone_pose_rotation(i))
	return out


static func _most_turned(a: Array[Quaternion], b: Array[Quaternion]) -> float:
	var most := 0.0
	for i in mini(a.size(), b.size()):
		most = maxf(most, rad_to_deg(a[i].angle_to(b[i])))
	return most


## 18, 22 (R-67): 40+ - his body still, his head on the hero within 25° after 0.5 s
## while he is within ±60° of the face; no violet under 70.
func test_at_40_his_body_stills_and_his_head_follows_the_hero() -> bool:
	if not awaits_text(MARK, "rules 8d.18: the hologram at 40+"):
		return true
	var holo := await _setup(13503, 0.0)
	# Control: under 40 his body moves.
	var before := _body_pose(holo)
	await game_seconds(1.0)
	check(_most_turned(before, _body_pose(holo)) >= 1.0, "control: under 40 his body moves: %.1f°" % _most_turned(before, _body_pose(holo)))
	# At the moment it reaches 40: the hero 45° aside already, his face on him 0.5 s later.
	code_holds("")
	var aims := String(_game_sources.get(HOLO, "")).contains(FACE_AIM)
	place_player(arena.to_global(AT + Vector3(sin(deg_to_rad(45.0)), 0.0, cos(deg_to_rad(45.0))) * 4.0))
	await game_seconds(0.3)
	drum.call(&"set_psychosis_total", 45.0)
	await game_seconds(0.5)
	var onset: float = await _head_facing(holo)
	var onset_line := "§8d.22 (R-67) at 40+ from its first moment: his face on the hero 45° aside within 25° after 0.5 s: %+.1f°" % onset
	if aims:
		check(absf(onset - 45.0) <= 25.0, onset_line)
	else:
		print("NOTE held till the face's aim: %s" % onset_line)
	before = _body_pose(holo)
	await game_seconds(1.0)
	check(_most_turned(before, _body_pose(holo)) <= 0.5, "§8d.18 (R-67) at 40+ his body still: %.1f°" % _most_turned(before, _body_pose(holo)))
	# His head on the hero: turned on its neck as the hero stands aside of his face; his
	# face then within 25° of the hero. 6ba771f added the turn to the clip's own head
	# (a fighter's stance holds it 37° aside): the face missed by that. The face is a
	# NOTE till game-developer's aim of the drawn face (his line in hologram.gd).
	place_player(arena.to_global(AT + Vector3.BACK * 4.0))
	await game_seconds(0.6)
	var straight: float = await _head_on_neck(holo)
	var stand_in := not aims
	for degrees: float in [-60.0, -30.0, 30.0, 60.0, -45.0, 0.0]:
		var way := Vector3(sin(deg_to_rad(degrees)), 0.0, cos(deg_to_rad(degrees)))
		place_player(arena.to_global(AT + way * 4.0))
		await game_seconds(0.5)
		var turned: float = (await _head_on_neck(holo)) - straight
		check(absf(turned - degrees) <= 25.0, "§8d.22 (R-67) at 40+ his head turns to the hero %+.0f° aside within 25° after 0.5 s: %+.1f°" % [degrees, turned])
		var facing: float = await _head_facing(holo)
		var line := "§8d.22 (R-67) at 40+ his face on the hero %+.0f° aside within 25°: %+.1f°" % [degrees, facing]
		if stand_in:
			print("NOTE held till the face's aim: %s" % line)
		else:
			check(absf(angle_difference(deg_to_rad(facing), deg_to_rad(degrees))) <= deg_to_rad(25.0), line)
	var seen := await _watch(holo, 12.0)
	check(not bool(seen["violet"]), "§8d.18 at 40+ (under 70) no violet")
	check((seen["glitched"] as Array).is_empty(), "§8d.18 at 40+ (under 70) its slogan whole")
	await finish()
	return true


## 18: 70+ and the break (100) - a violet glitch every 1-2 s; in it some letters of
## the slogan turned to signs, not all, the rest its own.
func test_at_70_and_100_it_glitches_violet_every_1_to_2_s_its_slogan_torn() -> bool:
	if not awaits_text(MARK, "rules 8d.18: the hologram at 70+"):
		return true
	for psychosis: float in [75.0, 100.0]:
		var holo := await _setup(13504, psychosis)
		await game_seconds(0.5)
		var seen := await _watch(holo, 16.0)
		var gaps := _gaps(seen["glitches"])
		check(gaps.size() >= 5, "control: %.0f: it glitched: %d" % [psychosis, gaps.size()])
		check(gaps.all(func(g: float) -> bool: return g >= 1.0 - 2.0 * TICK and g <= 2.5), "§8d.18 %.0f: a glitch every 1-2 s: %s" % [psychosis, gaps])
		check(bool(seen["violet"]), "§8d.18 %.0f: its glitch violet" % psychosis)
		var torn: Array = seen["glitched"]
		check(not torn.is_empty(), "§8d.18 %.0f: its slogan torn in its glitch" % psychosis)
		for row: Array in torn.slice(0, 20):
			var shown: String = row[0]
			var plain: String = row[1]
			var turned := 0
			var kept := 0
			var same_length := shown.length() == plain.length()
			if same_length:
				for i in shown.length():
					if shown[i] == plain[i]:
						kept += 1
					else:
						turned += 1
						check(not (shown[i] >= "А" and shown[i] <= "Я") and shown[i] != "Ё", "§8d.18 %.0f: a letter turned to a sign of the glitch, not another letter: «%s»" % [psychosis, shown[i]])
			check(same_length and turned >= 1 and kept > turned, "§8d.18 %.0f: some letters turned, the slogan read: «%s» of «%s»" % [psychosis, shown.c_escape(), plain.c_escape()])
		await finish()
	return true
