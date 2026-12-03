## Acceptance, rules 8g.22 (R-65, ff7682c): a hit on the Triple-Faced flashes only a
## white rim along the edge of her silhouette, not her whole body - under a run of
## blows her persona's colours and her tool stay seen. The other enemies' flash as
## before (a white cover over the body).
##
## The code (game-developer): BossLook.flash() puts a ShaderMaterial of RIM_SHADER
## (rim_flash()). Until the code holds `const RIM_SHADER :=`, PENDING. The headless
## renderer draws nothing: the rim is read off its shader - white, its strength by the
## angle between the view and the surface (a Fresnel), none on her own materials.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARKER := "const RIM_SHADER :="
const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0, &"boss/cook/speed": 0.0}


func _look_of(enemy: Node) -> CharacterVisual:
	for node in enemy.find_children("*", "", true, false):
		if node is CharacterVisual:
			return node
	return null


## The overlays on the meshes under `node`: material -> how many meshes wear it.
static func _overlays(node: Node) -> Dictionary:
	var out: Dictionary = {}
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		var overlay := (mesh as MeshInstance3D).material_overlay
		if overlay != null:
			out[overlay] = int(out.get(overlay, 0)) + 1
	return out


## A white cover over the whole body: an unshaded overlay of a white albedo.
static func _white_cover(material: Material) -> bool:
	if material is StandardMaterial3D:
		var c := (material as StandardMaterial3D).albedo_color
		return c.r > 0.8 and c.g > 0.8 and c.b > 0.8 and c.a > 0.3
	return false


## A white rim: a shader whose colour is white and whose strength goes by the view's
## angle to the surface (VIEW and NORMAL in a dot - a Fresnel).
static func _white_rim(material: Material) -> bool:
	if not material is ShaderMaterial or (material as ShaderMaterial).shader == null:
		return false
	var shader := (material as ShaderMaterial).shader
	var code := shader.code
	var fresnel := code.contains("VIEW") and code.contains("NORMAL") and code.contains("dot(")
	# White as a colour parameter, or written in the shader itself.
	var flat := code.replace(" ", "")
	var white := flat.contains("ALBEDO=vec3(1.0)") or flat.contains("ALBEDO=vec3(1.0,1.0,1.0)")
	for uniform: Dictionary in shader.get_shader_uniform_list():
		var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
		if value is Color:
			var c: Color = value
			white = white or (c.r > 0.8 and c.g > 0.8 and c.b > 0.8)
	return fresnel and white


func test_a_hit_on_her_flashes_a_rim_the_others_a_white_body() -> bool:
	if not awaits_text(MARKER, "rules 8g.22 (R-65): her hit flash a rim"):
		return true
	await start_main(12840, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(5.0, 0.0, 0.0)
	waves.add_child(boss)
	waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	var creep := spawn(&"creep", HERO + Vector3(-4.0, 0.0, 3.0), true)
	await game_seconds(0.3)
	var her := _look_of(boss)
	var its := _look_of(creep)
	check(her != null and her.has_model() and its != null and its.has_model(), "control: her model and the creep's")
	if her == null or its == null:
		await finish()
		return true
	# Her and the creep's own overlays before the blow (her noise may be on).
	var hers_before := _overlays(her)
	boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player))
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player))
	await physics_frames(2)
	var hers := _overlays(her)
	var rims := hers.keys().filter(func(m: Material) -> bool: return _white_rim(m))
	var covers := hers.keys().filter(func(m: Material) -> bool: return _white_cover(m))
	check(not rims.is_empty(), "§8g.22 (R-65) her hit: a white rim on her (overlays %s)" % [hers.keys()])
	check(covers.is_empty(), "§8g.22 (R-65) her hit: no white cover over her body")
	# Her own materials and her tool's untouched: no override put on them.
	var overridden := her.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).material_override != null and _white_cover((m as MeshInstance3D).material_override))
	check(overridden.is_empty(), "§8g.22 (R-65) her colours stay: no white override on %s" % [overridden.map(func(m: Node) -> String: return String(m.name))])
	var tool: Variant = (boss.get(&"_tools") as Dictionary).get(boss.get(&"persona")) if boss.get(&"_tools") is Dictionary else null
	if tool is Node3D:
		var tool_covers := _overlays(tool as Node3D).keys().filter(func(m: Material) -> bool: return _white_cover(m))
		check(tool_covers.is_empty(), "§8g.22 (R-65) her tool stays seen: no white cover on it")
	var its_overlays := _overlays(its)
	check(its_overlays.keys().any(func(m: Material) -> bool: return _white_cover(m)), "§8g.22 (R-65) the creep's flash as before: a white cover (%s)" % [its_overlays.keys()])
	check(hers_before.keys().all(func(m: Material) -> bool: return not _white_rim(m)), "control: no rim on her before the blow")
	await game_seconds(0.5)
	check(_overlays(her).keys().all(func(m: Material) -> bool: return not _white_rim(m)), "§8g.22 (R-65) the rim goes after the flash")
	await finish()
	return true
