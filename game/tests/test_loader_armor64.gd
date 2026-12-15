## Task 64.12 (the author on build task-60, tier 2 room 3: «броня у погрузчика сломалась и
## превратилась в длинные ломаные линии»; rules §8в.13, §8яд.5б): the loader's armour
## plates on its bones keep their own size - the bone of its left forearm carries a
## scale of its pose (×5.5), which stretched the bracer into a long strip on him and,
## broken, into long flying strips. Every plate one size, on him and as it flies.
extends TestCase

const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_loader_armor64"
## The plates are sized alike (by the shoulders, BruteArmor): within this share of each other.
const SAME := 0.05


func cleanup() -> void:
	Tuning.set_value(&"drum/preset", 1.0)
	super()


func _sizes(plates: Array) -> Array[float]:
	var out: Array[float] = []
	for plate: Node3D in plates:
		if is_instance_valid(plate):
			var scale := plate.global_transform.basis.get_scale()
			out.append(maxf(scale.x, maxf(scale.y, scale.z)))
	return out


func test_the_plates_keep_one_size_on_him_and_flying() -> bool:
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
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
	var sizes := _sizes(armor.plates())
	check_eq(sizes.size(), 5, "control: five plates")
	var least: float = sizes.min()
	var most: float = sizes.max()
	check(most <= least * (1.0 + SAME), "task 64.12 on him: one size, the bracer too: %s" % [sizes])
	armor.break_now(Guards.CAUSE_SHOT)
	await frames(3)
	var flying: Array = []
	for piece: Dictionary in armor.get(&"_flying"):
		flying.append(piece["plate"])
	check_eq(flying.size(), 5, "control: the five fly off")
	var flown := _sizes(flying)
	check(not flown.is_empty() and flown.max() <= most * (1.0 + SAME), "task 64.12 flying: no bigger than on him: %s, on him %.2f" % [flown, most])
	return true
