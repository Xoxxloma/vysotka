## Rules §8д.18, R-67 (task 13): at psychosis 40+ the hologram freezes and its
## drawn face turns to the hero - within 25 degrees half a second on, the hero
## anywhere within 60 degrees of its front - whatever turn its clip gives its
## head; below 40 its face is its clip's.
extends TestCase

var _holo: Hologram
var _hero: Node3D
## The face's miss on the last drawn frame (degrees); -1: none drawn yet.
var _off: float = -1.0


## Measured on the drawn skeleton: off skeleton_updated a bone's pose is its
## clip's, the modifiers' turn not on it.
func _on_drawn() -> void:
	var skeleton := _holo.skeleton
	var head := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	var pose := skeleton.global_transform * skeleton.get_bone_global_pose(head)
	var face := pose.basis.z
	face.y = 0.0
	var to := _hero.global_position + Vector3(0.0, 1.5, 0.0) - pose.origin
	to.y = 0.0
	_off = rad_to_deg(absf(face.signed_angle_to(to, Vector3.UP)))


func test_at_40_its_face_turns_to_the_hero() -> bool:
	_holo = Hologram.new()
	_holo.seed = 3
	add_node(_holo)
	_hero = Node3D.new()
	_hero.add_to_group(&"player")
	add_node(_hero)
	await frames(3)
	if _holo.skeleton == null:
		check(false, "the hologram has its figure's skeleton")
		return true
	_holo.skeleton.skeleton_updated.connect(_on_drawn)
	_holo.level_override = 1
	for deg: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		var dir := Vector3(sin(deg_to_rad(deg)), 0.0, cos(deg_to_rad(deg)))
		_hero.global_position = _holo.global_position + dir * 5.0
		_off = -1.0
		await seconds(0.6)
		check(_off >= 0.0, "R-67 the hero %d degrees off its front: a frame drawn" % deg)
		check(_off <= 25.0, "R-67 the hero %d degrees off its front: its face %.1f degrees off him" % [deg, _off])
	check(is_zero_approx(_holo.animation_player.speed_scale), "§8д.18 frozen at 40+")
	_holo.level_override = 0
	await seconds(0.6)
	check(absf(_holo.head_turn()) < 0.01 and _holo.animation_player.speed_scale > 0.0, "below 40: its clip's face, moving again")
	_holo.skeleton.skeleton_updated.disconnect(_on_drawn)
	return true


## §8д.15 (R-72): the ad's round - the presenter 4-6 s, a ripple 0.5 s, the
## glasses 3-4 s, a ripple - its slogan another at each ripple; amber; at 40+ it
## stops on the presenter. R-73: its slogan leaned back 30-35°, its letters 0.5 m.
func test_the_ads_round() -> bool:
	var holo := Hologram.new()
	holo.seed = 5
	holo.level_override = 0
	add_node(holo)
	await frames(2)
	check(Hologram.slogans().all(func(text: String) -> bool: return text.split("\n").size() == 2), "§8д.15 two lines a slogan")
	check(Hologram.slogans()[0].contains("ГОРИЗОНТ"), "R-72 the glasses «ГОРИЗОНТ»")
	var face := holo.slogan.global_basis.z.normalized()
	var lean := rad_to_deg(asin(face.y))
	check(lean >= 30.0 and lean <= 35.0, "R-73 its slogan leaned back 30-35°: %.1f" % lean)
	check(holo.slogan_letter() >= 0.5 - 0.001, "R-73 its letters 0.5 m: %.2f" % holo.slogan_letter())
	var amber := holo.slogan_colour()
	check(amber.s >= 0.4 and amber.h >= 0.03 and amber.h <= 0.15, "R-72 amber: %s" % amber)
	# Its round over 22 s: the phases' lengths and what each shows.
	var spans: Dictionary = {}
	var was: int = holo.phase
	var since := 0.0
	var texts: Array[String] = [holo.slogan_text()]
	var shown_right := true
	var t := 0.0
	while t < 22.0:
		await physics_frames(1)
		t += 1.0 / Engine.physics_ticks_per_second
		since += 1.0 / Engine.physics_ticks_per_second
		if holo.phase != was:
			(spans.get_or_add(was, []) as Array).append(since)
			was = holo.phase
			since = 0.0
		if holo.slogan_text() != texts.back():
			texts.append(holo.slogan_text())
		var presenter: bool = holo.phase == Hologram.Phase.PRESENTER or holo.phase == Hologram.Phase.RIPPLE_OUT
		if holo.figure != null and (holo.figure.visible != presenter or holo.glasses.visible == presenter):
			shown_right = false
	check(shown_right, "§8д.15 the presenter in his phase, the glasses in theirs, never both")
	var limits := {Hologram.Phase.PRESENTER: Hologram.PRESENTER_SEC, Hologram.Phase.GLASSES: Hologram.GLASSES_SEC,
		Hologram.Phase.RIPPLE_OUT: Vector2.ONE * Hologram.RIPPLE_SEC, Hologram.Phase.RIPPLE_IN: Vector2.ONE * Hologram.RIPPLE_SEC}
	for key: int in spans:
		# The first span of each counted from the start: its own may have begun before.
		for span: float in (spans[key] as Array).slice(1 if key == Hologram.Phase.PRESENTER else 0):
			var limit: Vector2 = limits[key]
			check(span >= limit.x - 0.05 and span <= limit.y + 0.05, "§8д.15 phase %d: %.2f s in %s" % [key, span, limit])
	check(spans.has(Hologram.Phase.GLASSES), "§8д.15 the glasses came")
	check(texts.size() >= 4, "§8д.15 its slogan changes with its phase: %d" % texts.size())
	for i in range(1, texts.size()):
		check(texts[i] != texts[i - 1], "another slogan each time")
	# 40+: on the presenter at once.
	holo.level_override = 1
	await physics_frames(2)
	check(holo.phase == Hologram.Phase.PRESENTER and (holo.figure == null or holo.figure.visible) and not holo.glasses.visible, "§8д.15 at 40+ the round stops on the presenter")
	return true


## §8и.6 (the allies' ochre theirs alone) and R-72 (the ad amber): its tint, glow
## and lens and its projector's picture (its brass, its lamps) under the gold band
## test_qa_colors reads (hue 0.1-0.16 at saturation and value 0.6) - it stands in
## the rooms now.
func test_its_amber_is_not_the_allies_ochre() -> bool:
	for colour: Color in [Hologram.TINT, Hologram.GLOW, Hologram.LENS]:
		check(not _ochre(colour), "§8и.6 %s not the allies' ochre (hue %.3f, saturation %.2f)" % [colour, colour.h, colour.s])
	var holo := Hologram.new()
	add_node(holo)
	await frames(1)
	var pictures := 0
	for mesh: MeshInstance3D in holo.get_node(^"Projector").find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			pictures += 1
			var image := material.albedo_texture.get_image()
			if image.is_compressed():
				image.decompress()
			var ochre := 0
			for y in image.get_height():
				for x in image.get_width():
					ochre += int(_ochre(image.get_pixel(x, y) * material.albedo_color))
			check(float(ochre) <= image.get_width() * image.get_height() * 0.0005,"§8и.6 the projector's picture: %d points of the allies' ochre" % ochre)
	check(pictures > 0 or ObstacleLook.scene_of("holo_projector") == null, "control: the projector's pictures read: %d" % pictures)
	return true


static func _ochre(colour: Color) -> bool:
	return colour.h >= 0.1 and colour.h <= 0.16 and colour.s >= 0.6 and colour.v >= 0.6
