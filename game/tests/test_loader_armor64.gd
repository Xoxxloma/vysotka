## Rules §8в.13, §8яд.5б: the loader's armour plates keep one size on its bones and as they fly -
## the left forearm's bone carries a pose scale the bracer must not take.
extends TestCase

const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_loader_armor64"
## The plates are sized alike (by the shoulders, BruteArmor): within this share of each other.
const SAME := 0.05


func _sizes(plates: Array) -> Array[float]:
	var out: Array[float] = []
	for plate: Node3D in plates:
		if is_instance_valid(plate):
			var scale := plate.global_transform.basis.get_scale()
			out.append(maxf(scale.x, maxf(scale.y, scale.z)))
	return out


func test_the_plates_keep_one_size_on_him_and_flying() -> bool:
	var loader := LOADER_SCENE.instantiate() as Enemy
	loader.setup(null, null)
	add_node(loader)
	await physics_frames(30)
	var armor := loader.guard_of(BruteArmor) as BruteArmor
	check(armor != null, "control: the loader armoured in the loop")
	if armor == null:
		return true
	if not armor.on_bones():
		check(false, "control: the plates on the model's bones")
		return true
	await frames(3)
	var plates := armor.plates()
	var sizes := _sizes(plates)
	check_eq(sizes.size(), 5, "control: five plates")
	var least: float = sizes.min()
	var most: float = sizes.max()
	check(most <= least * (1.0 + SAME), "task 64.12 on him: one size, the bracer too: %s" % [sizes])
	armor.break_now(Guards.CAUSE_SHOT)
	await frames(3)
	check(plates.all(func(plate: Node3D) -> bool: return not loader.is_ancestor_of(plate)), "control: the five fly off")
	var flown := _sizes(plates)
	check(flown.size() == 5 and flown.max() <= most * (1.0 + SAME), "task 64.12 flying: no bigger than on him: %s, on him %.2f" % [flown, most])
	return true
