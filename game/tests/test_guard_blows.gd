## Rules §8в.16г: a fist on an enemy's guard is told by the guard itself, no word over him - the brute's plates and the
## shield's glass flash and throw white sparks the way the blow came, the body under whole armour neither lights up nor
## jerks; bare, it does. The loader's bare back takes a fist as a body does.
extends TestCase

const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
const CREEP := preload("res://enemies/creep.tscn")
const PIANO := preload("res://enemies/piano.tscn")
const SHOCK := preload("res://enemies/shock.tscn")
const GLASS := preload("res://art/shield_glass.gd")
const SHIELD_WRECK := preload("res://art/shield_wreck.gd")
## What no jerk is told from, m; how long a blow is watched, s; its sparks gone by, s.
const STILL := 0.005
const WATCHED := 0.2
const GONE_SEC := 1.0
## A bare brute's draw (Brute.armored_roll).
const BARE := 1.0


## What a blow did to be seen, over WATCHED.
class Seen:
	extends RefCounted

	var lit: bool = false
	var jerk: float = 0.0
	var words: Array[String] = []


func _enemy(scene: PackedScene, dress: Callable = Callable()) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	if dress.is_valid():
		dress.call(enemy)
	add_node(enemy)
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	enemy.set_physics_process(false)
	enemy.face(Vector3.FORWARD)
	return enemy


## A fist on `enemy` by one standing on its `side`.
func _fist(enemy: Enemy, side: Vector3) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE, null, -side))


func _watch(enemy: Enemy) -> Seen:
	var seen := Seen.new()
	var look := SkinShell.look_of(enemy) as CharacterVisual
	var body := look.body_meshes()[0]
	var stood := look.model.global_position
	for frame in roundi(WATCHED * Engine.physics_ticks_per_second):
		seen.lit = seen.lit or body.material_overlay != null
		seen.jerk = maxf(seen.jerk, Flat.distance(look.model.global_position, stood))
		for label: Label3D in enemy.find_children("*", "Label3D", true, false):
			if label.is_visible_in_tree() and not label.text.is_empty():
				seen.words.append(label.text)
		await frames(1)
	return seen


func _sparks() -> Array[Node]:
	return tree.root.find_children("*BlowSparks*", "CPUParticles3D", true, false)


## Sparks are thrown, white, from `side` of `enemy` and back that way; they are gone soon.
func _sparked(enemy: Enemy, side: Vector3, what: String) -> void:
	var thrown := _sparks()
	check_eq(thrown.size(), 1, "%s: sparks once" % what)
	if thrown.is_empty():
		return
	var sparks := thrown[0] as CPUParticles3D
	check(Flat.of(sparks.global_position - enemy.global_position).dot(side) > 0.3, "%s: off the side the blow came from" % what)
	check(sparks.direction.dot(side) > 0.0, "%s: back the way it came" % what)
	var white := (sparks.mesh as PrimitiveMesh).material as StandardMaterial3D
	check_eq(white.albedo_color * sparks.color, Color.WHITE, "%s: white, no signal colour" % what)


func test_a_fist_on_whole_armour_is_the_plates_own() -> bool:
	for scene: PackedScene in [BRUTE, LOADER]:
		var brute := await _enemy(scene) as Brute
		var what := String(brute.role)
		check(brute.armor() != null and brute.armor().is_intact(), "%s: control: armoured" % what)
		_fist(brute, Vector3.FORWARD)
		check(brute.armor().is_flashing(), "%s: the plates flash" % what)
		_sparked(brute, Vector3.FORWARD, what)
		var seen := await _watch(brute)
		check(not seen.lit, "%s: the body does not light up" % what)
		check(seen.jerk < STILL, "%s: nor jerk: %.3f m" % [what, seen.jerk])
		check(seen.words.is_empty(), "%s: no word: %s" % [what, seen.words])
		await seconds(GONE_SEC)
		check(_sparks().is_empty(), "%s: the sparks are gone" % what)
		brute.queue_free()
		await frames(2)
	return true


func test_a_bare_body_lights_up_and_jerks_with_no_sparks() -> bool:
	var bare := await _enemy(BRUTE, func(enemy: Enemy) -> void: (enemy as Brute).armored_roll = BARE)
	check((bare as Brute).armor() == null, "control: no armour")
	var loader := await _enemy(LOADER)
	await _struck_as_a_body(bare, Vector3.FORWARD, "bare")
	await _struck_as_a_body(loader, Vector3.BACK, "the loader's back")
	return true


func _struck_as_a_body(enemy: Enemy, side: Vector3, what: String) -> void:
	_fist(enemy, side)
	check(_sparks().is_empty(), "%s: no sparks" % what)
	var seen := await _watch(enemy)
	check(seen.lit, "%s: it lights up" % what)
	check(seen.jerk > STILL, "%s: it jerks" % what)


## The loader's armour rings at a fist from before, his bare back as a body.
func test_the_loader_rings_from_before_only() -> bool:
	var audio := AudioDirector.new()
	add_node(audio)
	var loader := await _enemy(LOADER)
	for front: bool in [true, false]:
		var steel := audio.files.play_count(&"brute_armor_hit")
		var fist := audio.files.play_count(&"fist_hit")
		_fist(loader, Vector3.FORWARD if front else Vector3.BACK)
		check_eq([audio.files.play_count(&"brute_armor_hit") - steel, audio.files.play_count(&"fist_hit") - fist], [1, 0] if front else [0, 1], "from %s" % ("before" if front else "behind"))
		await seconds(0.3)
	return true


## The cracks on what is left of the glass of `shield`, 0 for none.
func _cracks(shield: EliteShield) -> float:
	var pane := shield.find_child("Pane", true, false) as MeshInstance3D
	var crack: Variant = pane.get_instance_shader_parameter(&"crack")
	return crack if crack is float else 0.0


## The broken glasses lying in the room.
func _wrecks() -> Array[Node]:
	return tree.root.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is SHIELD_WRECK)


## The fists ring on the glass and never crack it: no blow of theirs wears it down.
func test_a_fist_on_a_shield_is_the_glass_s_own() -> bool:
	for scene: PackedScene in [CREEP, PIANO]:
		var elite := await _enemy(scene, func(enemy: Enemy) -> void: EliteShield.give(enemy))
		var shield := elite.visual.get_node(^"Armour" if scene == PIANO else ^"Shield") as EliteShield
		var what := String(elite.role)
		check(shield != null and shield.is_intact(), "%s: control: shielded" % what)
		var glass := shield.get_node(^"Glass") as GLASS
		check(not glass.is_ringing(), "%s: control: the glass still" % what)
		_fist(elite, Vector3.FORWARD)
		check(glass.is_ringing(), "%s: the glass rings" % what)
		_sparked(elite, Vector3.FORWARD, what)
		var seen := await _watch(elite)
		check(not seen.lit and seen.words.is_empty(), "%s: the body dark, no word: %s" % [what, seen.words])
		await seconds(GLASS.RING_SEC)
		check(not glass.is_ringing(), "%s: the ring gone" % what)
		check(shield.is_intact() and shield.is_shown() and _cracks(shield) == 0.0, "%s: whole, no crack" % what)
		await seconds(GONE_SEC)
		elite.queue_free()
		await frames(2)
	return true


func test_a_broken_shield_falls_in_shards_and_goes() -> bool:
	var elite := await _enemy(CREEP, func(enemy: Enemy) -> void: EliteShield.give(enemy))
	var shield := elite.guard_of(EliteShield) as EliteShield
	shield.break_now(Guards.CAUSE_SHOT)
	check_eq(tree.root.find_children("*ShieldSparks*", "CPUParticles3D", true, false).size(), 1, "sparks off it")
	check(not shield.is_shown(), "his glass is gone")
	check_eq(_wrecks().size(), 1, "it is the room's, broken")
	# The shot that broke it may kill him: the glass falls all the same.
	elite.queue_free()
	await frames(2)
	check_eq(_wrecks().size(), 1, "though he is gone")
	await seconds(SHIELD_WRECK.CRACK_SEC + SHIELD_WRECK.GONE_SEC + 0.2)
	check(_wrecks().is_empty(), "the shards go")
	check(tree.root.find_children("*ShieldSparks*", "CPUParticles3D", true, false).is_empty(), "its sparks too")
	return true


## §8яц.3: the glass of the foreman's man rises before it holds again, whole by then.
func test_a_shield_that_stands_again_rises() -> bool:
	var elite := await _enemy(CREEP, func(enemy: Enemy) -> void: EliteShield.give(enemy))
	var shield := elite.guard_of(EliteShield) as EliteShield
	var sheet := shield.find_child("Sheet", true, false) as Node3D
	shield.regrow_sec = 0.6
	shield.break_now(Guards.CAUSE_SHOT)
	var heights: Array[float] = []
	while not shield.is_intact() and heights.size() < 120:
		await physics_frames(1)
		if shield.is_shown() and not shield.is_intact():
			heights.append(sheet.scale.y)
	check(heights.size() > 10 and heights[0] < 0.4, "it rises for a while from the rail: %s" % [heights.slice(0, 3)])
	check(range(1, heights.size()).all(func(i: int) -> bool: return heights[i] >= heights[i - 1]), "up all the way")
	check(shield.is_intact() and shield.is_shown() and is_equal_approx(sheet.scale.y, 1.0), "whole as it holds")
	return true


## Рояль's glass stands clear of the piano he pushes, and his front of 120° is the glass's.
func test_the_piano_s_glass_is_before_the_piano() -> bool:
	var piano := await _enemy(PIANO)
	var shield := piano.visual.get_node(^"Armour") as EliteShield
	var pane := (shield.find_child("Pane", true, false) as MeshInstance3D).get_aabb()
	var body := piano.visual.find_child("Body", true, false) as MeshInstance3D
	check(body != null, "control: the piano's model")
	if body != null:
		var box := piano.visual.global_transform.affine_inverse() * body.global_transform * body.get_aabb()
		check(pane.position.z < box.position.z, "the glass %.2f m out, the piano %.2f" % [-pane.position.z, -box.position.z])
	_fist(piano, Vector3.BACK)
	check(shield.is_intact() and shield.is_shown(), "a blow from behind leaves it whole")
	return true


## An elite stakhanovite reddens with his plan; the glass before him stays clear - a red blow on the floor is seen
## through it.
func test_the_plan_s_red_is_not_laid_on_the_glass() -> bool:
	var elite := await _enemy(SHOCK, func(enemy: Enemy) -> void:
		enemy.make_elite()
		(enemy as Shock).step_sec = 0.1
		EliteShield.give(enemy))
	elite.set_physics_process(true)
	await seconds(0.6)
	var body := (SkinShell.look_of(elite) as CharacterVisual).body_meshes()[0]
	check(body.material_overlay != null, "control: his body reddened")
	var shield := elite.guard_of(EliteShield) as EliteShield
	for part: MeshInstance3D in shield.find_children("*", "MeshInstance3D", true, false):
		check(part.material_overlay == null, "no red on the glass: %s" % part.name)
	return true
