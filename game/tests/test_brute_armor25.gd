## Rules §8яд.5 (the author's task 25, section 5) with §8яд.5б (the critic): the
## brute's armour (only in the drum's loop) breaks by the fists too - 10 blows
## counted, a swing once even when it struck several, a strong strike for 3; the
## damage on it x0.25 as before, the 10th blow too; the plates crack and spark
## at 5 and at 8; a shot of the drum still breaks it at once. Its count is the
## 10 cells of its bar. The loader's armour is in front only: only a blow from
## its front counts and is cut.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_brute_armor25"

var _player: Player
var _broken: Array = []


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	_broken = []
	if not Events.guard_broken.is_connected(_on_broken):
		Events.guard_broken.connect(_on_broken)
	Guards.new_run()


func cleanup() -> void:
	if Events.guard_broken.is_connected(_on_broken):
		Events.guard_broken.disconnect(_on_broken)
	Tuning.remove_modifiers(SOURCE)
	super()


func _on_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	_broken.append([enemy, guard, cause])


func _enemy(scene: PackedScene, at: Vector3) -> Brute:
	var enemy := scene.instantiate() as Brute
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


## A blow of `tag` of the fists (KIND_MELEE) from `from`; the damage it did.
func _blow(enemy: Enemy, amount: float, tag: StringName = &"", from: Node = null, kind: StringName = HitInfo.KIND_MELEE) -> float:
	var before := enemy.health.hp
	enemy.hurtbox.take_hit(HitInfo.make(amount, kind, from, Vector3.ZERO, 0.0, tag))
	return before - enemy.health.hp


func test_the_numbers_come_from_the_rules() -> bool:
	Guards.register()
	var expected: Dictionary[StringName, float] = {
		&"brute/armor_hits": 10.0, &"brute/armor_strike_hits": 3.0,
		&"brute/armor_crack_1": 5.0, &"brute/armor_crack_2": 8.0,
		&"loader/armor_arc_deg": 180.0, &"brute/armor_fist_scale": 0.25,
	}
	for key: StringName in expected:
		check_near(Tuning.default_of(key), expected[key], "§8яд.5 default of `%s`" % key)
	return true


## 10 blows of the fists break it - each, the 10th too, x0.25; then the fists whole.
func test_ten_blows_of_the_fists_break_it() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	var armor := brute.armor()
	check(armor != null and armor.is_intact(), "control: armoured in the loop")
	check_eq(armor.cells_left(), 10, "§8яд.5 ten cells")
	var tags: Array[StringName] = [&"", &"", Fists.FINISHER_TAG, &"", &"", Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, &"", &""]
	for i in tags.size():
		check_near(_blow(brute, 8.0, tags[i]), 2.0, "§8яд.5 blow %d on the armour x0.25" % (i + 1))
		await physics_frames(1)
	check(armor.is_intact(), "§8яд.5 nine blows: it holds")
	check_eq(armor.hits(), 9, "nine counted")
	check_eq(armor.cells_left(), 1, "one cell left")
	check(_broken.is_empty(), "not broken yet")
	check_near(_blow(brute, 8.0), 2.0, "§8яд.5 the 10th blow itself x0.25")
	check(not armor.is_intact(), "§8яд.5 the 10th breaks it")
	check_eq(armor.cells_left(), 0, "no cells")
	check_eq(_broken, [[brute, Guards.ARMOR, Guards.CAUSE_FISTS]], "Events.guard_broken: armour, fists")
	check_near(_blow(brute, 8.0), 8.0, "broken: the fists whole")
	await seconds(0.2)
	check(armor.plates().is_empty(), "the plates flew off")
	return true


## What counts: a strong strike 3; not a throw, the wall's blow, a passive's wave.
func test_a_strong_strike_counts_three_the_rest_nothing() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	var armor := brute.armor()
	check_near(_blow(brute, 12.0, Strike.TAG), 3.0, "§8яд.5 the strike x0.25 on it")
	check_eq(armor.hits(), 3, "§8яд.5 a strong strike counts 3")
	check_eq(armor.cells_left(), 7, "three cells out")
	_blow(brute, 10.0, &"", null, HitInfo.KIND_THROW)
	_blow(brute, 10.0, Enemy.WALL_TAG)
	_blow(brute, 10.0, &"kinetic", null, HitInfo.KIND_DRUM)
	check_eq(armor.hits(), 3, "a throw, the wall's blow, a passive's wave: no count")
	_blow(brute, 12.0, Strike.TAG)
	_blow(brute, 12.0, Strike.TAG)
	check(armor.is_intact(), "nine: it holds")
	_blow(brute, 12.0, Strike.TAG)
	check(not armor.is_intact(), "§8яд.5 4 strikes (12) break it")
	check_eq(_broken.size(), 1, "once")
	return true


## A shot breaks it at once, whatever the count (§8в.13 kept).
func test_a_shot_still_breaks_it_at_once() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	var armor := brute.armor()
	for i in 3:
		_blow(brute, 4.0)
	check(armor.is_intact() and armor.hits() == 3, "control: three counted")
	check_near(_blow(brute, 10.0, &"wave", null, HitInfo.KIND_DRUM), 10.0, "the shot whole")
	check(not armor.is_intact(), "§8яд.5 a shot breaks it at once")
	check_eq(_broken, [[brute, Guards.ARMOR, Guards.CAUSE_SHOT]], "by the shot")
	return true


## A real swing of the fists over two brutes: each armour counts it once.
func test_a_swing_counts_once_on_each() -> bool:
	_begin()
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	var left := _enemy(BRUTE_SCENE, Vector3(-0.8, 0.0, -1.5))
	var right := _enemy(BRUTE_SCENE, Vector3(0.8, 0.0, -1.5))
	await physics_frames(3)
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	check(fists.try_swing(), "control: the swing starts")
	await seconds(0.3)
	check_eq(left.armor().hits(), 1, "§8яд.5 the swing counted once on the left one")
	check_eq(right.armor().hits(), 1, "and once on the right one")
	return true


## The plates crack at 5 and at 8: the cracks over them, the steel darker, sparks;
## at 8 the bracer askew.
func test_the_plates_crack_and_spark_at_5_and_8() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0))
	await seconds(0.5)
	var armor := brute.armor()
	var plates := armor.plates()
	check_eq(plates.size(), 5, "control: five plates")
	var chest := _mesh_of(plates, &"plate_chest")
	var steel := _steel_of(chest)
	var bright := steel.albedo_color.v if steel != null else 0.0
	var bracer := _plate(plates, &"plate_forearm_l")
	var bracer_up := bracer.global_basis.y.normalized() if bracer != null else Vector3.UP
	for i in 4:
		_blow(brute, 4.0)
	await seconds(Guards.FLASH_SEC + 0.05)
	check_eq(armor.crack_stage(), 0, "§8яд.5 four: no cracks")
	check(not armor.is_sparking(), "no sparks")
	check(chest != null and chest.material_overlay == null, "no overlay at rest")
	_blow(brute, 4.0)
	check_eq(armor.crack_stage(), 1, "§8яд.5 five: cracked")
	check(_bursts() > 0, "§8яд.5 a burst of sparks")
	await seconds(Guards.FLASH_SEC + 0.05)
	check(armor.is_sparking(), "§8яд.5 and they keep sparking")
	check(chest != null and chest.material_overlay == BruteArmor.crack_overlay(1), "§8яд.5 the cracks over the plates")
	check(steel != null and steel.albedo_color.v < bright * 0.9, "the steel darker: %.3f from %.3f" % [steel.albedo_color.v if steel != null else 0.0, bright])
	for i in 3:
		_blow(brute, 4.0)
	await seconds(Guards.FLASH_SEC + 0.05)
	check_eq(armor.crack_stage(), 2, "§8яд.5 eight: cracked more")
	check(chest != null and chest.material_overlay == BruteArmor.crack_overlay(2), "the denser cracks")
	if bracer != null:
		var turned := rad_to_deg(bracer.global_basis.y.normalized().angle_to(bracer_up))
		check(turned > 15.0, "§8яд.5 the bracer askew: %.1f°" % turned)
	check(armor.is_intact(), "eight: it holds")
	var overlay := BruteArmor.crack_overlay(2)
	var image := (overlay.albedo_texture as ImageTexture).get_image() if overlay.albedo_texture is ImageTexture else null
	check(image != null, "the cracks' picture")
	if image != null:
		var dark := 0
		for y in range(0, image.get_height(), 4):
			for x in range(0, image.get_width(), 4):
				var pixel := image.get_pixel(x, y)
				if pixel.a > 0.5:
					check(pixel.v < 0.2 and pixel.s < 0.2, "cracks dark and neutral (no signal colour): %s" % pixel)
					dark += 1
		check(dark > 40, "cracks drawn: %d" % dark)
	return true


## The loader's armour (§8яд.5б): from its front cut and counted, from behind whole and not.
func test_the_loader_s_armour_in_front_only() -> bool:
	_begin()
	var loader := _enemy(LOADER_SCENE, Vector3(0.0, 0.0, 0.0))
	await physics_frames(2)
	var armor := loader.armor()
	check(armor != null and armor.is_intact(), "control: armoured")
	loader.face(Vector3.FORWARD)
	var front := Node3D.new()
	add_node(front)
	front.global_position = Vector3(0.3, 0.0, -1.5)
	var behind := Node3D.new()
	add_node(behind)
	behind.global_position = Vector3(-0.3, 0.0, 1.5)
	var side := Node3D.new()
	add_node(side)
	side.global_position = Vector3(1.5, 0.0, 0.3)
	await physics_frames(1)
	check_near(_blow(loader, 8.0, &"", front), 2.0, "§8яд.5б in front: x0.25")
	check_eq(armor.hits(), 1, "and counted")
	check_near(_blow(loader, 8.0, &"", behind), 8.0, "§8яд.5б from behind: whole")
	check_eq(armor.hits(), 1, "and not counted")
	check_near(_blow(loader, 12.0, Strike.TAG, behind), 12.0, "a strike from behind whole")
	check_eq(armor.hits(), 1, "not counted")
	check_near(_blow(loader, 8.0, &"", side), 8.0, "beside it, behind its front half: whole")
	check_eq(armor.hits(), 1, "not counted")
	check_near(_blow(loader, 10.0, &"wave", behind, HitInfo.KIND_DRUM), 10.0, "a shot from behind whole")
	check(not armor.is_intact(), "§8яд.5б a shot breaks it from any side")
	return true


func _plate(plates: Array[Node3D], plate_name: StringName) -> Node3D:
	for plate in plates:
		if plate.name == plate_name:
			return plate
	return null


func _mesh_of(plates: Array[Node3D], plate_name: StringName) -> MeshInstance3D:
	var plate := _plate(plates, plate_name)
	if plate == null:
		return null
	if plate is MeshInstance3D:
		return plate as MeshInstance3D
	var meshes := plate.find_children("*", "MeshInstance3D", true, false)
	return meshes[0] as MeshInstance3D if not meshes.is_empty() else null


func _steel_of(mesh: MeshInstance3D) -> StandardMaterial3D:
	if mesh == null or not mesh.has_meta(BruteArmor.STEEL_META):
		return null
	var kept: Array = mesh.get_meta(BruteArmor.STEEL_META)
	return kept[0] as StandardMaterial3D if not kept.is_empty() else null


func _bursts() -> int:
	return tree.root.find_children("*CrackSparks*", "CPUParticles3D", true, false).size()
