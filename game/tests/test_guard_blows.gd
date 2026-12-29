## Rules §8в.16г: a fist on an enemy's guard is told by the guard itself, no word over him - the brute's plates and the
## shield's band flash and throw white sparks the way the blow came, the body under whole armour neither lights up nor
## jerks; bare, it does. The loader's bare back takes a fist as a body does.
extends TestCase

const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
const CREEP := preload("res://enemies/creep.tscn")
const PIANO := preload("res://enemies/piano.tscn")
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


func test_a_fist_on_a_shield_is_the_band_s_own() -> bool:
	for scene: PackedScene in [CREEP, PIANO]:
		var elite := await _enemy(scene, func(enemy: Enemy) -> void: EliteShield.give(enemy))
		var shield := elite.visual.get_node(^"Armour" if scene == PIANO else ^"Shield") as EliteShield
		var what := String(elite.role)
		check(shield != null and shield.is_intact(), "%s: control: shielded" % what)
		var band := (shield.get_node(^"Band") as MeshInstance3D).material_override as StandardMaterial3D
		var rest := band.albedo_color.a
		_fist(elite, Vector3.FORWARD)
		check(band.albedo_color.a > rest, "%s: the band flashes" % what)
		_sparked(elite, Vector3.FORWARD, what)
		var seen := await _watch(elite)
		check(not seen.lit and seen.words.is_empty(), "%s: the body dark, no word: %s" % [what, seen.words])
		check_near(band.albedo_color.a, rest, "%s: the band as it was" % what)
		await seconds(GONE_SEC)
		elite.queue_free()
		await frames(2)
	return true


func test_a_broken_shield_flares_scatters_sparks_and_goes() -> bool:
	var elite := await _enemy(CREEP, func(enemy: Enemy) -> void: EliteShield.give(enemy))
	var shield := elite.guard_of(EliteShield) as EliteShield
	var band := (shield.get_node(^"Band") as MeshInstance3D).material_override as StandardMaterial3D
	var rest := band.albedo_color.a
	shield.break_now(Guards.CAUSE_SHOT)
	check_eq(tree.root.find_children("*ShieldSparks*", "CPUParticles3D", true, false).size(), 1, "sparks off it")
	await frames(1)
	check(band.albedo_color.a > rest, "it flares: %.2f over %.2f" % [band.albedo_color.a, rest])
	await seconds(EliteShield.FADE_SEC + 0.1)
	check(not shield.is_shown(), "and is gone")
	await seconds(GONE_SEC)
	check(tree.root.find_children("*ShieldSparks*", "CPUParticles3D", true, false).is_empty(), "its sparks too")
	return true
