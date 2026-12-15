## Rules §8як.13 (the author's «да» on enemy_outline_before_after.jpg, 7 December):
## every enemy a red line round its silhouette only, as the hero's teal one
## (§8яд.5г); the dark lines across its body gone; the spot under its feet kept.
## The tests run headless (no frame drawn): here the build - every enemy's toons
## lined (EnemyLine: a toon copy with no inner ink, then its mask and its red
## line), the hero not, a mode's change keeping it, the stencil's order. The
## pixels by a probe: .logs/game-developer/a1/enemy_line_probe.gd.
extends TestCase

const ENEMIES: Array[String] = [
	"res://enemies/creep.tscn", "res://enemies/brute.tscn", "res://enemies/shooter.tscn",
	"res://enemies/jumper.tscn", "res://enemies/support.tscn", "res://enemies/kamikaze.tscn",
	"res://enemies/dummy.tscn", "res://enemies/boss.tscn", "res://enemies/phantom_creep.tscn",
	"res://enemies/shock.tscn", "res://enemies/loader.tscn", "res://enemies/welder.tscn",
	"res://enemies/inspector.tscn", "res://enemies/fixer.tscn", "res://enemies/fused.tscn",
	"res://enemies/brigade_worker.tscn",
]


func _looks_of(body: Node) -> Array[CharacterVisual]:
	var out: Array[CharacterVisual] = []
	for node in body.find_children("*", "Node3D", true, false):
		var look := node as CharacterVisual
		if look != null and look.has_model():
			out.append(look)
	return out


## Its toons (not the see-through copies): each lined - EnemyLine's passes after
## it, no ink inside it. Returns how many.
func _check_toons(model: Node3D, what: String) -> int:
	var toons := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("Xray"):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon == null or toon.shader != ArtToon.TOON_SHADER:
				continue
			toons += 1
			if toon.next_pass != EnemyLine.passes():
				check(false, "§8як.13 %s: %s surface %d lined" % [what, mesh.name, surface])
				return toons
			check_near(float(toon.get_shader_parameter(&"ink_rim")), 0.0, "§8як.13 %s: no ink round its forms inside" % what, 0.0001)
			check_near(float(toon.get_shader_parameter(&"ink_lines")), 0.0, "§8як.13 %s: no ink lines across it" % what, 0.0001)
	return toons


func test_every_enemy_lined_round_its_silhouette() -> bool:
	var lined := 0
	for path in ENEMIES:
		var body := (load(path) as PackedScene).instantiate() as Node3D
		add_node(body)
		await frames(3)
		for look in _looks_of(body):
			check(EnemyLine.is_lined(look.model), "§8як.13 %s: its model lined" % path.get_file())
			if _check_toons(look.model, path.get_file()) > 0:
				lined += 1
		body.queue_free()
		await frames(1)
	check(not ArtModel.models_on() or lined >= 12, "control: the enemies' models there with the art on (%d lined)" % lined)
	return true


## His own teal line (HeroLook), not the enemies' red.
func test_the_hero_keeps_his_own() -> bool:
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Node3D
	add_node(player)
	await frames(3)
	var looks := _looks_of(player)
	check(not ArtModel.models_on() or not looks.is_empty(), "control: his model there with the art on")
	for look in looks:
		for node in look.model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
				var toon := mesh.get_active_material(surface) as ShaderMaterial
				if toon != null and toon.next_pass == EnemyLine.passes():
					check(false, "§8як.13 the hero: %s has no red line" % mesh.name)
					return true
		check(true, "§8як.13 the hero: no red line on him")
	return true


## The dead are no danger (as §8як.11's copies): a corpse without the line.
func test_the_dead_have_no_line() -> bool:
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	add_node(creep)
	await frames(3)
	var looks := _looks_of(creep)
	if looks.is_empty():
		check(not ArtModel.models_on(), "control: the creep's model there with the art on")
		return true
	var model := looks[0].model
	check(EnemyLine.is_lined(model), "control: lined alive")
	creep.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	await frames(3)
	if is_instance_valid(model):
		var still := 0
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
				var toon := mesh.get_active_material(surface) as ShaderMaterial
				if toon != null and toon.next_pass == EnemyLine.passes():
					still += 1
		check_eq(still, 0, "§8як.13 the dead: no red line on its corpse")
		check(not model.has_meta(ArtToon.META_AFTER), "nor after a mode's change")
	return true


## F1's style (ArtToon.set_mode) makes the toons anew: the line put back, the
## see-through copies left as they were (they were made toons before).
func test_a_mode_s_change_keeps_it() -> bool:
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Node3D
	add_node(creep)
	await frames(3)
	var looks := _looks_of(creep)
	if looks.is_empty():
		check(not ArtModel.models_on(), "control: the creep's model there with the art on")
		return true
	var model := looks[0].model
	var was := ArtToon.mode
	for to_mode: ArtToon.Mode in [ArtToon.Mode.BANDS, ArtToon.Mode.INK]:
		ArtToon.set_mode(tree, to_mode)
		check(EnemyLine.is_lined(model), "§8як.13 after the mode %d: lined still" % to_mode)
		check(_check_toons(model, "mode %d" % to_mode) > 0, "control: its toons in the mode %d" % to_mode)
		for copy in model.find_children("*" + SeeThrough.COPY_SUFFIX, "MeshInstance3D", true, false):
			check((copy as MeshInstance3D).material_override == SeeThrough.body_pass(), "§8як.11 its copy %s drawn by the red pass still" % copy.name)
	ArtToon.set_mode(tree, was)
	return true


## The order: the column's mark < the masks < the red through a column < the
## enemies' line < the hero's line; a value of its own; red, as wide as his.
func test_the_stencil_s_order() -> bool:
	check(SeeThrough.COLUMN_MASK_PRIORITY < EnemyLine.MASK_PRIORITY, "the column's mark before the enemies' mask")
	check(EnemyLine.MASK_PRIORITY < SeeThrough.RED_PRIORITY, "their mask before the red through a column")
	check(SeeThrough.RED_PRIORITY < EnemyLine.LINE_PRIORITY and EnemyLine.LINE_PRIORITY < HeroLook.OUTLINE_PRIORITY, "their line over the red, under his")
	check(EnemyLine.REF != HeroLook.MASK_REF and EnemyLine.REF != SeeThrough.COLUMN_REF, "a value of their own (%d; his %d, a column's %d)" % [EnemyLine.REF, HeroLook.MASK_REF, SeeThrough.COLUMN_REF])
	var line := EnemyLine.passes().next_pass as ShaderMaterial
	check(line != null and (line.get_shader_parameter(&"line_color") as Color).is_equal_approx(Palette.DANGER), "§8як.13 the line red (Palette.DANGER)")
	check_near(float(line.get_shader_parameter(&"width_px")) if line != null else 0.0, HeroLook.OUTLINE_PX, "as wide as his", 0.001)
	return true
