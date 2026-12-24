## Rules §8яэ.3: a blow a rule from outside took a part of (HitInfo.muffled) lands dull - the thud on the body in place
## of the fist's ring, no white flash; armour that holds rings its steel alone, as ever.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const BLOW := 4.0

var _audio: AudioDirector


func _enemy(scene: PackedScene) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	add_node(enemy)
	return enemy


## What a blow of the fists on `enemy` sounded: [the fist's ring, the dull thud, the steel], each as many times.
func _heard(enemy: Enemy, muffled: bool) -> Array[int]:
	var ids: Array[StringName] = [&"fist_hit", AudioDirector.DULL_BLOW, &"brute_armor_hit"]
	var before: Array[int] = []
	for id in ids:
		before.append(_audio.files.play_count(id))
	var hit := HitInfo.make(BLOW, HitInfo.KIND_MELEE)
	hit.muffled = muffled
	enemy.hurtbox.take_hit(hit)
	var out: Array[int] = []
	for index in ids.size():
		out.append(_audio.files.play_count(ids[index]) - before[index])
	return out


func test_a_muffled_blow_lands_dull() -> bool:
	Guards.new_run()
	_audio = AudioDirector.new()
	add_node(_audio)
	var creep := _enemy(CREEP_SCENE)
	var brute := _enemy(BRUTE_SCENE) as Brute
	await physics_frames(2)
	check_eq(_heard(creep, true), [0, 1, 0] as Array[int], "muffled: the thud, no ring")
	if creep.flash_mesh != null:
		check(creep.flash_mesh.material_override == null, "no white flash")
	await seconds(0.3)
	check_eq(_heard(creep, false), [1, 0, 0] as Array[int], "control: the fist's ring")
	check(brute.armor() != null and brute.armor().is_intact(), "control: the brute armoured")
	await seconds(0.3)
	check_eq(_heard(brute, true), [0, 0, 1] as Array[int], "on armour that holds: its steel alone")
	return true
