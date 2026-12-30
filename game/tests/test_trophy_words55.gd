## Rules §8яф.7, §8яф.14, §8яф.18, §8яф.22: each trophy's card says its line of the strings table and docs/catalog.md
## the same (first letter small, no last full stop); the numbers in a line are its knobs' defaults; per cents
## glued to their numbers.
extends TestCase
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
## docs/catalog.md's trophies.
const CATALOG := preload("res://tests/qa/catalog_table.gd")

const CARD_LINES := preload("res://drum/module_lines.gd")
const SAID := preload("res://tests/stubs/said.gd")
## What a line says in numbers: [the words in it, the knob, the knob's value they stand for].
const NUMBERS: Array[Array] = [
	[&"thermo_loop", "За 3 секунды", &"trophy/thermo_loop/sec", 3.0],
	[&"thermo_loop", "30% урона", &"trophy/thermo_loop/share", 0.3],
	[&"thermo_loop", "выше на 5%", &"trophy/thermo_loop/crit", 0.05],
	[&"ram_drive", "до 3,2 м", &"trophy/ram/reach", 3.2],
	[&"ram_drive", "50% урона", &"trophy/ram/far", 0.5],
	[&"ram_drive", "5 секунд", &"trophy/ram/wet_sec", 5.0],
	[&"watch_code", "призывает жильца", &"trophy/watch_code/count", 1.0],
	[&"watch_code", "5 секунд", &"trophy/watch_code/sec", 5.0],
	[&"coupling", "4 секунды", &"trophy/coupling/sec", 4.0],
	[&"coupling", "25% этого урона", &"trophy/coupling/share", 0.25],
	[&"counter_plan", "Каждые 10 убийств", &"trophy/counter_plan/per_kill", 10.0],
	[&"counter_plan", "вдвое", &"trophy/counter_plan/scale", 2.0],
	[&"smoke_break", "за 4 с", &"trophy/smoke_break/window", 4.0],
	[&"smoke_break", "в 4 м вокруг", &"trophy/smoke_break/away", 4.0],
	[&"smoke_break", "25% урона", &"trophy/smoke_break/back", 0.25],
	[&"desync", "6 секунд", &"trophy/desync/sec", 6.0],
	[&"desync", "на 25% больше", &"trophy/desync/amp", 0.25],
	[&"hot_shop", "70 урона", &"trophy/hot_shop/damage", 70.0],
	[&"flourish", "на 0,5 секунды", &"trophy/sign/stun", 0.5],
	[&"rubber_stamp", "40% урона", &"trophy/stamp/share", 0.4],
	[&"rubber_stamp", "на 0,5 секунды", &"trophy/stamp/stun", 0.5],
	[&"penalty", "Каждое третье", &"trophy/penalty/every", 3.0],
	[&"penalty", "двойной урон", &"trophy/penalty/more", 1.0],
	[&"personal_file", "Каждые 10 психоза", &"trophy/case/per", 10.0],
	[&"personal_file", "80 урона", &"trophy/case/damage", 80.0],
	[&"extra_arms", "35% урона", &"trophy/arms/share", 0.35],
	[&"kettledrums", "80% урона", &"trophy/timpani/share", 0.8],
	[&"mark", "3 секунды", &"trophy/mark/sec", 3.0],
	[&"mark", "на 25%", &"trophy/mark/crit", 0.25],
]


## The trophies, by the module table's rows.
static func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		out.append(row["id"])
	return out


## `id`'s line of the strings table.
static func _line(id: StringName) -> String:
	return Strings.of(Strings.key_of(ModuleDef.TEXTS, id, "TEXT"))


func test_the_cards_say_their_lines() -> bool:
	for id in _ids():
		var def := ModuleDb.get_def(id)
		check(def != null, "%s known" % id)
		if def == null:
			continue
		check_eq(def.text, _line(id), "«%s»: its card's line word for word" % def.title)
		check_eq(CARD_LINES.augment_line(id), _line(id), "«%s»: the line its card shows" % def.title)
	return true


func test_the_catalog_says_the_same_lines() -> bool:
	for id in _ids():
		var def := ModuleDb.get_def(id)
		if def == null:
			check(false, "%s known" % id)
			continue
		var said := catalog_line(def.title)
		check(not said.is_empty(), "«%s» in the catalog's trophies' tables" % def.title)
		var line := _line(id).trim_suffix(".")
		check_eq(said, line.substr(0, 1).to_lower() + line.substr(1), "«%s»: the catalog's effect is its card's line" % def.title)
	return true


func test_a_line_s_numbers_are_its_knobs() -> bool:
	for row: Array in NUMBERS:
		var line := _line(StringName(row[0]))
		check(line.contains(String(row[1])), "«%s» is in %s's line" % [row[1], row[0]])
		var held := Knob.default_of(StringName(row[2]))
		check_near(float(row[3]), held, "«%s» stands for %s" % [row[1], row[2]], 0.0001)
	return true


## «Шесть палочек»: a shot lights `lit` of them, each adds `damage`; there are six.
func test_the_batons_say_what_a_shot_lights() -> bool:
	const BATONS := preload("res://drum/trophies/six_batons.gd")
	var each := Knob.default_of(&"trophy/batons/damage")
	var one := Strings.percent(each * Knob.default_of(&"trophy/batons/lit"))
	check_eq(SAID.numbers(_line(&"six_batons")), [str(one), str(Strings.percent(each * BATONS.BATONS))], "one shot's, then the most")
	return true


## §8яф.22: «Росчерк»'s «60 урона» is its knob times the third blow of a series - 4 × 15.
func test_the_flourish_s_sixty_is_four_third_blows() -> bool:
	check(_line(&"flourish").contains("60 урона"), "control: «60 урона» in its line")
	check_near(float(Trophies.TUNING[&"trophy/sign/blow"]) * float(Fists.TUNING[&"fists/finisher_damage"]), 60.0, "«60 урона»: trophy/sign/blow × fists/finisher_damage", 0.0001)
	return true


## The cards write a per cent
## glued to its number («+30%»), as the upgrades' posters do - the trophies too.
func test_per_cents_glued() -> bool:
	var spaced := RegEx.create_from_string("\\d %")
	for id in _ids():
		check(spaced.search(ModuleDb.get_def(id).text) == null, "no «N %%» with a space in %s's line" % id)
	return true


## «Встречный план»'s line says «убийство выстрелом» (§8яф.13): the plan
## grows by the death of an enemy a module's blow killed and by nothing else - a hit,
## a stun, one killed by the fists add nothing.
func test_the_plan_counts_enemies_a_shot_killed_and_nothing_else() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	check(rig.drum.take_trophy(&"counter_plan") >= 0, "control: the plan in its slot")
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(6.0, 0.0, 0.0)
	add_node(creep)
	await physics_frames(2)
	check_near(rig.trophies.plan(), 0.0, "control: the plan empty")
	creep.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0))
	creep.stun(0.5)
	await physics_frames(2)
	check_near(rig.trophies.plan(), 0.0, "a hit and a stun: no plan")
	creep.hurtbox.take_hit(PlayerDamage.hit(100000.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0))
	check(creep.health.is_dead(), "control: the fists killed it")
	await physics_frames(2)
	check_near(rig.trophies.plan(), 0.0, "§8яф.14 an enemy the fists killed: no plan")
	var shot := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	shot.setup(null, null)
	shot.position = Vector3(-6.0, 0.0, 0.0)
	add_node(shot)
	await physics_frames(2)
	shot.hurtbox.take_hit(PlayerDamage.hit(100000.0, HitInfo.KIND_DRUM, player, Vector3.LEFT, 0.0, &"wave"))
	await physics_frames(2)
	check_near(rig.trophies.plan(), 10.0, "an enemy a shot of the drum killed: 10 % of the plan")
	return true


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(&"test_trophy_words55")


## The effect of «`title`» in docs/catalog.md's trophies' tables ("" none).
static func catalog_line(title: String) -> String:
	return CATALOG.TROPHIES[title][2] as String if CATALOG.TROPHIES.has(title) else ""
