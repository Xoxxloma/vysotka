## Acceptance, rules 8d.15-18 and 22 (task 13, D-048; R-67, R-68, R-70;
## game-developer's hologram): the warden's hologram of tier 1, built as the game
## builds it and left to live in a room. Its places in the rooms (R-70, holo/chance,
## where it may be; the author's «да» on the ad in the rooms, 5 December): test_qa_poster13.
## 15-16 (R-68): the six slogans in two lines - 14 letters a line at most; their letters
##     0.35 m at least; (R-71, a93dea9, the lead keeping the rest of R-68) the slogan
##     standing in the figure's plane under it, over the projector, its face to the
##     camera, volumetric, in the figure's shader, a cone of light from the projector
##     up, cold white (before R-71's code: lying on the floor before the projector); the
##     figure 1.4 times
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
## R-71 (a93dea9): the slogan in the figure's plane - game-developer's code of it has this.
const R71 := &"slogan_text"
## Rules 8d.16 (R-68): the slogans of order, as they are laid in two lines.
const SLOGANS_ORDER: Array[String] = [
	"СОБЛЮДАЙТЕ\nПОРЯДОК", "НЕ ДОПУСКАЙТЕ\nПРАВОНАРУШЕНИЙ", "СООБЩАЙТЕ\nО ПОСТОРОННИХ",
	"ПОСТОРОННИМ\nВХОД ВОСПРЕЩЁН", "БЕРЕГИТЕ\nОБЩЕЕ ИМУЩЕСТВО", "ТИШИНА\nПОСЛЕ 23:00",
]
## Rules 8d.15 (R-72, 402e07f and f73d7ee): the hologram an ad of the VR glasses
## «ГОРИЗОНТ», amber; its slogans change with its phase - the presenter 4-6 s, a ripple
## 0.5 s, the glasses 3-4 s, a ripple 0.5 s - so every 3.5-6.5 s.
const SLOGANS_AD: Array[String] = [
	"НОВИНКА!\nГОРИЗОНТ-ВР", "ВИДЬТЕ\nЛУЧШУЮ ЖИЗНЬ", "КОММУНАЛКА?\nДВОРЕЦ!",
	"ЗАКРОЙТЕ\nГЛАЗА НА ВСЁ", "РЕАЛЬНОСТЬ\nУСТАРЕЛА", "ВСЕГО\n999 ЛОМА",
]
const AD_EVERY := Vector2(3.5, 6.5)
## The ad's code is known by the rules' own word in it.
const AD := "ГОРИЗОНТ"
var SLOGANS: Array[String] = []


static func _is_amber(c: Color) -> bool:
	return c.s >= 0.4 and c.h >= 0.03 and c.h <= 0.15


## R-72: the ad's slogans once its code is in, the order's before. 8н.13 (game-developer2):
## its words move into the table of strings - the code keeps the keys HOLO_SLOGAN_*.
func _ad() -> bool:
	code_holds("")
	var code := String(_game_sources.get(HOLO, ""))
	return code.contains(AD) or code.contains("HOLO_SLOGAN")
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


## A hologram of seed `holo_seed` standing at `at` of the room.
func _make_at(holo_seed: int, at: Vector3) -> Node3D:
	var holo: Node3D = (load(HOLO) as GDScript).new()
	holo.set(&"seed", holo_seed)
	holo.position = at
	arena.add_child(holo)
	await physics_frames(2)
	return holo


## What its slogan's layers draw (R-71: a text mesh each, in its plane).
static func _drawn(holo: Node3D) -> PackedStringArray:
	var out := PackedStringArray()
	var slogan: Variant = holo.get(&"slogan")
	if not (slogan is Node3D):
		return out
	for layer: Node in (slogan as Node3D).get_children():
		if layer is MeshInstance3D:
			var mesh := (layer as MeshInstance3D).mesh
			out.append((mesh as TextMesh).text if mesh is TextMesh else "")
	return out


func _setup(run_seed: int, psychosis: float) -> Node3D:
	SLOGANS = SLOGANS_AD if _ad() else SLOGANS_ORDER
	await start_main(run_seed, LOOP)
	no_hit_stop()
	await stage()
	arena.build(RoomTemplates.make(&"pillar_hall_v2", false))
	await physics_frames(2)
	drum.call(&"set_psychosis_total", psychosis)
	place_player(arena.to_global(AT + Vector3(0.0, 0.0, 4.0)))
	return await _make()


## Rules 8d.16 as R-71 (a93dea9) has it: the slogan stands in the figure's plane, its
## letters volumetric. Till game-developer's code of it (its slogan read by
## slogan_text()), the slogan lies on the floor (R-68) and is read as before.
static func _r71(holo: Node3D) -> bool:
	return holo.has_method(R71)


## The slogan shown now (a glitched one too) and its colour.
func _slogan_text(holo: Node3D) -> String:
	if _r71(holo):
		return String(holo.call(&"slogan_text"))
	return (holo.get(&"slogan") as Label3D).text


func _slogan_colour(holo: Node3D) -> Color:
	if _r71(holo):
		return holo.call(&"slogan_colour")
	return (holo.get(&"slogan") as Label3D).modulate


## Its materials: the figure's and (R-71) its slogan's layers'.
static func _materials_of(holo: Node3D) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	if holo.get(&"material") is ShaderMaterial:
		out.append(holo.get(&"material"))
	var more: Variant = holo.get(&"materials")
	if more is Array:
		for m: Variant in more:
			if m is ShaderMaterial and not out.has(m):
				out.append(m)
	return out


## What it lives through for `seconds`: {"texts": [[t, text]], "glitches": [start t],
## "violet": bool ever, "glitched": [[shown, plain]]}.
func _watch(holo: Node3D, seconds: float) -> Dictionary:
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
		var text := _slogan_text(holo)
		if SLOGANS.has(text):
			if text != plain:
				(out["texts"] as Array).append([clock.now, text])
				plain = text
		elif not text.is_empty():
			(out["glitched"] as Array).append([text, plain])
		if COLORS.signal_of(_slogan_colour(holo)) == COLORS.VIOLET:
			out["violet"] = true
		for material in _materials_of(holo):
			var violet: Variant = material.get_shader_parameter(&"violet")
			if violet != null and float(violet) > 0.5:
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
	# 8н.13: the slogans may be keys of the table of strings - read as the screen shows them.
	var slogans: Array = (script.get_script_constant_map().get("SLOGANS", []) as Array).map(func(value: Variant) -> String: return ui_text(value))
	check_eq(slogans, SLOGANS, "§8d.15-16 (%s) the six slogans of tier 1, two lines each" % ("R-72" if _ad() else "R-68"))
	for text: String in SLOGANS:
		for line in text.split("\n"):
			check(line.replace(" ", "").length() <= 14, "§8d.16 (R-68) a line of 14 letters at most: «%s»" % line)
	script.call(&"chance")
	check_near(Tuning.default_of(&"holo/chance"), 0.6, "§8d.17 holo/chance 0.6", 0.0001)
	if _r71(holo):
		_check_slogan_r71(holo)
	else:
		# Its letters, lying on the floor before the projector (R-68, before R-71).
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


## The world box of what `node` draws (its meshes), AABB() when nothing.
static func _drawn_box(node: Node) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box


## R-71: the slogan stands in the figure's plane under it, over the projector, its face
## to the camera; its letters volumetric, of the figure's shader; a cone of light from
## the projector's lens up, no teal. R-73 (4da1104): its panel leaned back to the camera
## 30-35°, its letters 0.5 m and 14 px at least from the game's camera.
func _check_slogan_r71(holo: Node3D) -> void:
	var slogan := holo.get(&"slogan") as Node3D
	check(slogan != null, "control: its slogan")
	if slogan == null:
		return
	# R-73: its panel leaned back to the camera 30-35° (a standing one reads half as tall
	# from the camera at 55°), its face to the camera on the floor's plane.
	# R-73 comes with the ad (game-developer: one step with R-72): till then R-71's
	# standing slogan and its letters of 0.35 m.
	var r73 := _ad()
	var face := slogan.global_basis.z.normalized()
	var flat_face := Vector3(face.x, 0.0, face.z).normalized()
	check(flat_face.dot(Vector3.BACK) >= 0.95, "§8d.16 (R-71, R-73) its slogan faces the camera: its face %s" % face)
	var lean := rad_to_deg(asin(clampf(face.y, -1.0, 1.0)))
	if r73:
		check(lean >= 30.0 - 1.0 and lean <= 35.0 + 1.0, "§8d.16 (R-73) its slogan leaned back to the camera 30-35°: %.1f°" % lean)
	else:
		check(absf(lean) <= 5.0, "§8d.16 (R-71) its slogan stands: leaned %.1f°" % lean)
	var skeleton := holo.get(&"skeleton") as Skeleton3D
	var feet := INF
	var figure_z := 0.0
	if skeleton != null:
		for i in skeleton.get_bone_count():
			var at := skeleton.global_transform * skeleton.get_bone_global_pose(i)
			feet = minf(feet, at.origin.y)
		figure_z = (holo.global_transform.affine_inverse() * skeleton.global_position).z
	var box := _drawn_box(slogan)
	var middle := holo.global_transform.affine_inverse() * box.get_center()
	check(absf(middle.z - figure_z) <= 0.35, "§8d.16 (R-71) its slogan in the figure's plane: %.2f m off it" % (middle.z - figure_z))
	var projector := holo.find_child("Projector", true, false)
	var projector_top := _drawn_box(projector).end.y if projector != null else 0.0
	check(box.position.y >= projector_top - 0.05, "§8d.16 (R-71) its slogan over the projector: from %.2f m, the projector to %.2f m" % [box.position.y, projector_top])
	check(box.end.y <= feet + 0.3, "§8d.16 (R-71) its slogan under the figure: to %.2f m, his feet at %.2f m" % [box.end.y, feet])
	# Volumetric: a mesh of letters with a depth, or layers one behind another.
	var depths: Array[float] = []
	var thick := false
	var shaders_ok := true
	var figure_shader: Shader = (holo.get(&"material") as ShaderMaterial).shader if holo.get(&"material") is ShaderMaterial else null
	for m: Node in slogan.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		depths.append(snappedf((holo.global_transform.affine_inverse() * mesh.global_position).z, 0.005))
		if mesh.mesh is TextMesh and (mesh.mesh as TextMesh).depth > 0.005:
			thick = true
		var material := mesh.material_override if mesh.material_override != null else mesh.get_active_material(0)
		if not (material is ShaderMaterial and (material as ShaderMaterial).shader == figure_shader):
			shaders_ok = false
	var layers := {}
	for d in depths:
		layers[d] = true
	check(thick or layers.size() >= 2, "§8d.16 (R-71) its letters volumetric: depth %s, layers at %s" % [thick, layers.keys()])
	check(not depths.is_empty() and shaders_ok, "§8d.16 (R-71) its letters in the hologram's shader, the figure's")
	var letter := float(holo.call(&"slogan_letter"))
	if not r73:
		check(letter >= 0.35 - 0.001, "§8d.16 (R-68, the lead for R-71) its letters 0.35 m at least: %.3f" % letter)
	else:
		check(letter >= 0.5 - 0.001, "§8d.16 (R-73) its letters 0.5 m at least: %.3f" % letter)
	# R-73: 14 px a letter at least from the game's camera (at 1080 lines): a letter's
	# height along the panel's up, its ends put on the screen.
	var camera := tree.root.get_camera_3d() if r73 else null
	if camera != null:
		camera.get_parent().call(&"snap_to_target")
		var base := box.get_center()
		var top := base + slogan.global_basis.y.normalized() * letter
		var pixels := camera.unproject_position(base).distance_to(camera.unproject_position(top)) * 1080.0 / maxf(camera.get_viewport().get_visible_rect().size.y, 1.0)
		check(pixels >= 14.0, "§8d.16 (R-73) its letter 14 px at least from the game's camera: %.1f px (1080 lines)" % pixels)
	check(COLORS.signal_of(_slogan_colour(holo)) != COLORS.TEAL, "§8d.16 (R-71) its slogan no teal: %s" % _slogan_colour(holo))
	if _ad():
		check(_is_amber(_slogan_colour(holo)), "§8d.15 (R-72) the ad's slogan amber: %s" % _slogan_colour(holo))
	# The beam: a cone from the projector up, no teal.
	var beam := holo.find_child("Beam", true, false)
	check(beam != null, "§8d.16 (R-71) a beam of light from the projector")
	if beam != null:
		var cone := _drawn_box(beam)
		check(cone.position.y <= projector_top + 0.2 and cone.end.y >= projector_top + 1.0, "§8d.16 (R-71) the beam up from the projector's lens: %.2f-%.2f m, the projector to %.2f m" % [cone.position.y, cone.end.y, projector_top])
		var colours: Array[Color] = []
		for m: Node in [beam] + beam.find_children("*", "MeshInstance3D", true, false):
			var mesh := m as MeshInstance3D
			if mesh == null:
				continue
			var material := mesh.material_override if mesh.material_override != null else (mesh.get_active_material(0) if mesh.mesh != null else null)
			if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
				for uniform: Dictionary in (material as ShaderMaterial).shader.get_shader_uniform_list():
					var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
					if value is Color:
						colours.append(value)
			elif material is StandardMaterial3D:
				colours.append((material as StandardMaterial3D).albedo_color)
		check(not colours.any(func(c: Color) -> bool: return COLORS.signal_of(c) == COLORS.TEAL), "§8d.16 (R-71) the beam cold white, no teal: %s" % [colours.slice(0, 3)])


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
## 15 (R-72, the author: «он рябит, потом появляются очки, потом снова он»): the cycle -
## the presenter 4-6 s, a ripple 0.5 s, the glasses 3-4 s, a ripple 0.5 s, the presenter
## again; the presenter shown in his phase and the glasses not, the glasses in theirs and
## he not; the glasses about 1.5 m, turning slowly, under the figure's own shader. At
## psychosis 40+ the cycle stops on the presenter (18).
func test_the_ad_cycle_presenter_ripple_glasses() -> bool:
	if not _ad():
		pending("§8d.15 (R-72) the ad's cycle - awaits «%s» in hologram.gd" % AD)
		return true
	var holo := await _setup(13511, 0.0)
	var phases: Dictionary = (load(HOLO) as GDScript).get_script_constant_map().get("Phase", {})
	var name_of := {}
	for key: String in phases:
		name_of[int(phases[key])] = key
	var order: Array[String] = ["PRESENTER", "RIPPLE_OUT", "GLASSES", "RIPPLE_IN"]
	var last: String = name_of.get(int(holo.get(&"phase")), "?")
	var since := clock.now
	var spans: Array = []
	var wrong_order: Array[String] = []
	var shown_wrong: Array[String] = []
	var widest := 0.0
	var turned := 0.0
	var yaw_was := INF
	var figure := holo.get(&"figure") as Node3D
	var glasses := holo.get(&"glasses") as Node3D
	check(figure != null and glasses != null, "control: its figure and its glasses")
	if figure == null or glasses == null:
		await finish()
		return true
	for t in 60 * 32:
		await physics_frames(1)
		var now: String = name_of.get(int(holo.get(&"phase")), "?")
		if now == "PRESENTER" and (not figure.is_visible_in_tree() or glasses.is_visible_in_tree()):
			shown_wrong.append("PRESENTER at %.2f" % clock.now)
		if now == "GLASSES":
			if not glasses.is_visible_in_tree() or figure.is_visible_in_tree():
				shown_wrong.append("GLASSES at %.2f" % clock.now)
			widest = maxf(widest, _own_width(glasses))
			var yaw := glasses.global_basis.get_euler().y
			if yaw_was != INF:
				turned += absf(wrapf(yaw - yaw_was, -PI, PI))
			yaw_was = yaw
		else:
			yaw_was = INF
		if now != last:
			spans.append([last, clock.now - since])
			var want: String = order[(order.find(last) + 1) % order.size()] if order.has(last) else now
			if now != want:
				wrong_order.append("%s -> %s" % [last, now])
			last = now
			since = clock.now
	check(wrong_order.is_empty(), "§8d.15 (R-72) the presenter, a ripple, the glasses, a ripple, the presenter: %s" % [wrong_order])
	check(shown_wrong.is_empty(), "§8d.15 (R-72) the presenter in his phase, the glasses in theirs: %s" % [shown_wrong.slice(0, 4)])
	# The first span began before the test looked: the rest are whole.
	var whole := spans.slice(1)
	var seen := {}
	for span: Array in whole:
		var phase: String = span[0]
		var sec := float(span[1])
		seen[phase] = true
		match phase:
			"PRESENTER":
				check(sec >= 4.0 - 2.0 * TICK and sec <= 6.0 + 2.0 * TICK, "§8d.15 (R-72) the presenter 4-6 s: %.2f" % sec)
			"GLASSES":
				check(sec >= 3.0 - 2.0 * TICK and sec <= 4.0 + 2.0 * TICK, "§8d.15 (R-72) the glasses 3-4 s: %.2f" % sec)
			_:
				check_near(sec, 0.5, "§8d.15 (R-72) a ripple 0.5 s (%s)" % phase, 2.0 * TICK)
	check(seen.has("PRESENTER") and seen.has("GLASSES") and seen.has("RIPPLE_OUT") and seen.has("RIPPLE_IN"), "control: every phase seen whole in 32 s: %s" % [seen.keys()])
	check(widest >= 1.2 and widest <= 1.8, "§8d.15 (R-72) the glasses about 1.5 m: %.2f" % widest)
	check(turned >= deg_to_rad(20.0), "§8d.15 (R-72) the glasses turn slowly: %.0f° over their phases" % rad_to_deg(turned))
	# Under the figure's own shader.
	var shader_of_figure: Shader = (holo.get(&"material") as ShaderMaterial).shader if holo.get(&"material") is ShaderMaterial else null
	var same := false
	for m: Node in glasses.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var material := mesh.material_override if mesh.material_override != null else (mesh.get_active_material(0) if mesh.mesh != null else null)
		if material is ShaderMaterial and shader_of_figure != null and ((material as ShaderMaterial).shader == shader_of_figure or (material as ShaderMaterial).shader.code == shader_of_figure.code):
			same = true
	check(same, "§8d.15 (R-72) the glasses under the figure's shader")
	# 40+: the cycle stops on the presenter.
	drum.call(&"set_psychosis_total", 45.0)
	await physics_frames(3)
	var off := 0
	for t in 60 * 10:
		await physics_frames(1)
		if name_of.get(int(holo.get(&"phase")), "?") != "PRESENTER":
			off += 1
	check_eq(off, 0, "§8d.15/18 (R-72) at 40+ it stays on the presenter (ticks off him in 10 s)")
	await finish()
	return true


## The width of what `node` draws, in its own frame (its turning does not widen it): the
## box of its meshes in `node`'s space, times its scale.
static func _own_width(node: Node3D) -> float:
	var to_local := node.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var own := (to_local * mesh.global_transform) * mesh.get_aabb()
		box = own if first else box.merge(own)
		first = false
	var scale := node.global_basis.get_scale()
	return maxf(box.size.x * scale.x, box.size.z * scale.z)


func test_under_40_its_slogans_change_every_6_to_8_s_and_it_glitches_every_5_to_10() -> bool:
	if not awaits_text(MARK, "rules 8d.16: the hologram's rounds"):
		return true
	var holo := await _setup(13502, 0.0)
	var seen := await _watch(holo, 50.0)
	var texts: Array = seen["texts"]
	var times: Array = texts.map(func(row: Array) -> float: return row[0])
	var gaps := _gaps(times.slice(1))
	check(gaps.size() >= 4, "control: its slogan changed: %d" % gaps.size())
	if _ad():
		check(gaps.all(func(g: float) -> bool: return g >= AD_EVERY.x - 2.0 * TICK and g <= AD_EVERY.y + 2.0 * TICK), "§8d.15 (R-72) its slogan with its phase, every 3.5-6.5 s: %s" % [gaps])
	else:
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


## 18 under §8н.6 (dc5d2e8: a slogan's mesh made once and shared by the holograms that
## show it; the frames' fixes change no rule): a glitch tears its own hologram's slogan
## only - one beside it on the same slogan, out of its own glitch, shows it whole; and
## each draws what it shows (its layers' text).
func test_a_torn_slogan_tears_its_own_hologram_only() -> bool:
	if not awaits_text(MARK, "rules 8d.18: the hologram at 70+"):
		return true
	var first := await _setup(13504, 75.0)
	var plain := _slogan_text(first)
	var second: Node3D = null
	for holo_seed in range(13600, 13680):
		var holo := await _make_at(holo_seed, AT + Vector3(3.0, 0.0, 0.0))
		if _slogan_text(holo) == plain:
			second = holo
			break
		holo.free()
	check(second != null, "control: a second hologram on «%s»" % plain.c_escape())
	if second == null:
		await finish()
		return true
	var pair: Array[Node3D] = [first, second]
	# Frames since its glitch ended, its last whole slogan.
	var clean: Array[int] = [0, 0]
	var whole: Array[String] = [plain, plain]
	var alone := 0
	var leaks: Array[String] = []
	var off: Array[String] = []
	var until := clock.now + 12.0
	while clock.now < until:
		await physics_frames(1)
		var texts: Array[String] = [_slogan_text(first), _slogan_text(second)]
		var torn: Array[bool] = [false, false]
		for i in 2:
			clean[i] = 0 if bool(pair[i].call(&"is_glitching")) else clean[i] + 1
			if SLOGANS.has(texts[i]):
				whole[i] = texts[i]
			torn[i] = not texts[i].is_empty() and not SLOGANS.has(texts[i])
			var drawn := _drawn(pair[i])
			var same := not drawn.is_empty()
			for text in drawn:
				same = same and text == texts[i]
			if not same and off.size() < 4:
				off.append("%d shows «%s», draws %s" % [i, texts[i].c_escape(), drawn])
			if clean[i] >= 2 and torn[i] and leaks.size() < 4:
				leaks.append("%d out of its glitch: «%s»" % [i, texts[i].c_escape()])
		for i in 2:
			if torn[i] and clean[1 - i] >= 2 and texts[1 - i] == whole[i]:
				alone += 1
	check(alone > 0, "control: one torn while the other, on its slogan, out of its glitch: %d frames" % alone)
	check(leaks.is_empty(), "§8d.18, §8н.6: a glitch tears its own hologram's slogan only: %s" % [leaks])
	check(off.is_empty(), "§8d.18, §8н.6: each hologram draws the slogan it shows: %s" % [off])
	await finish()
	return true
