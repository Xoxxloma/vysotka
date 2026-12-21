## Task 55, the final pass (the scriptwriter's lines, 14 Dec; task 67.4 rewrote them by
## the rules of page 65.15: what it does first, a thought a sentence) with task 56 (§8яф.14:
## the critic's lines of the five but «Код вахты», «Термоконтур»'s with the author's
## crit chance and his divided puddle, «Перекур»'s with his «только в бою»; §8яф.18:
## the two fourth ones, the critic's lines): the trophies' cards say
## their lines word for word, and docs/catalog.md says the same (its tables' way: the
## first letter small, no last full stop; §8яф.22, task 101: the Kadrovik's four); the numbers in a line are its knobs'
## defaults (§8яф.7: a knob moved - the line and the catalog with it); per cents glued
## to their numbers (task 67.4).
extends TestCase

const LINES: Dictionary[StringName, String] = {
	&"thermo_loop": "Шанс крита +5%. Крит оставляет кипяток: 3 с лужа жжёт на 30% урона удара, поровну на всех в ней.",
	&"ram_drive": "Сильный удар бьёт шире, до 4 м: дальним — 50% урона, полный отброс. 5 с пол скользкий: отброс в 1,5 раза дальше.",
	&"watch_code": "Каждый выстрел барабана зовёт жильца: 5 с он дерётся за героя.",
	&"desync": "Перепрошитый выстрел сбивает задетых врагов с такта: 6 с они получают на 25% больше урона.",
	&"coupling": "Рывок сквозь врагов сцепляет их на 4 с: 25% урона по одному делится поровну на остальных.",
	&"counter_plan": "Убийство выстрелом — +10% плана. На 100% выстрел бьёт вдвое, без перезарядки, и тратит 100%. Излишек копится.",
	&"smoke_break": "После удара по герою: если за 4 с в 4 м вокруг не останется врагов, вернётся 25% урона. Только в бою.",
	&"hot_shop": "Убитый героем фантом швыряет раскалённую заготовку в ближайшего врага: 70 урона и отброс всем в 2 м.",
	# §8яф.22 (task 101): the Kadrovik's four - the critic's drafts.
	&"flourish": "Ушёл рывком от удара — ударившему ответный росчерк: 60 урона и оглушение на 0,5 с.",
	&"rubber_stamp": "Враг, впечатанный в стену или в другого врага, получает сверху печать: 40% урона удара всем на плите и оглушение на 0,5 с.",
	&"penalty": "Каждое третье попадание выстрела по одному врагу бьёт вдвое.",
	&"personal_file": "Каждые 10 психоза в бою — лист в дело. Срыв или укол ампулы бросает все листы во врагов: 80 урона каждый.",
}
## What a line says in numbers: [the words in it, the knob, the knob's value they stand for].
const NUMBERS: Array[Array] = [
	[&"thermo_loop", "3 с лужа", &"trophy/thermo_loop/sec", 3.0],
	[&"thermo_loop", "на 30% урона", &"trophy/thermo_loop/share", 0.3],
	[&"thermo_loop", "Шанс крита +5%", &"trophy/thermo_loop/crit", 0.05],
	[&"ram_drive", "до 4 м", &"trophy/ram/reach", 4.0],
	[&"ram_drive", "дальним — 50% урона", &"trophy/ram/far", 0.5],
	[&"ram_drive", "5 с пол скользкий", &"trophy/ram/wet_sec", 5.0],
	[&"watch_code", "зовёт жильца", &"trophy/watch_code/count", 1.0],
	[&"watch_code", "5 с он дерётся", &"trophy/watch_code/sec", 5.0],
	[&"coupling", "на 4 с", &"trophy/coupling/sec", 4.0],
	[&"coupling", "25% урона", &"trophy/coupling/share", 0.25],
	[&"counter_plan", "+10% плана", &"trophy/counter_plan/per_kill", 10.0],
	[&"counter_plan", "бьёт вдвое", &"trophy/counter_plan/scale", 2.0],
	[&"smoke_break", "за 4 с", &"trophy/smoke_break/window", 4.0],
	[&"smoke_break", "в 4 м вокруг", &"trophy/smoke_break/away", 4.0],
	[&"smoke_break", "25% урона", &"trophy/smoke_break/back", 0.25],
	[&"desync", "6 с они получают", &"trophy/desync/sec", 6.0],
	[&"desync", "на 25% больше", &"trophy/desync/amp", 0.25],
	[&"hot_shop", "70 урона", &"trophy/hot_shop/damage", 70.0],
	[&"hot_shop", "всем в 2 м", &"trophy/hot_shop/radius", 2.0],
	[&"flourish", "оглушение на 0,5 с", &"trophy/sign/stun", 0.5],
	[&"rubber_stamp", "40% урона удара", &"trophy/stamp/share", 0.4],
	[&"rubber_stamp", "оглушение на 0,5 с", &"trophy/stamp/stun", 0.5],
	[&"penalty", "Каждое третье", &"trophy/penalty/every", 3.0],
	[&"penalty", "бьёт вдвое", &"trophy/penalty/more", 1.0],
	[&"personal_file", "Каждые 10 психоза", &"trophy/case/per", 10.0],
	[&"personal_file", "80 урона каждый", &"trophy/case/damage", 80.0],
]


func test_the_cards_say_their_lines() -> bool:
	check_eq(ModuleDb.TROPHY_ROWS.size(), LINES.size(), "twelve trophies, a line each")
	check_eq(LINES.size(), 12, "§8яф.18 four a boss, §8яф.22 the Kadrovik's too")
	for id: StringName in LINES:
		var def := ModuleDb.get_def(id)
		check(def != null, "%s known" % id)
		if def == null:
			continue
		check_eq(def.text, LINES[id], "«%s»: its card's line word for word" % def.title)
		check_eq(ModuleDb.augment_line(id), LINES[id], "«%s»: the line its card shows" % def.title)
	return true


func test_the_catalog_says_the_same_lines() -> bool:
	for id: StringName in LINES:
		var def := ModuleDb.get_def(id)
		if def == null:
			check(false, "%s known" % id)
			continue
		var said := catalog_line(def.title)
		check(not said.is_empty(), "«%s» in the catalog's trophies' tables" % def.title)
		var line := LINES[id].trim_suffix(".")
		check_eq(said, line.substr(0, 1).to_lower() + line.substr(1), "«%s»: the catalog's effect is its card's line" % def.title)
	return true


func test_a_line_s_numbers_are_its_knobs() -> bool:
	for row: Array in NUMBERS:
		var line := LINES[StringName(row[0])]
		check(line.contains(String(row[1])), "«%s» is in %s's line" % [row[1], row[0]])
		check(Trophies.TUNING.has(StringName(row[2])), "the knob %s" % row[2])
		check_near(float(Trophies.TUNING.get(StringName(row[2]), -1.0)), float(row[3]), "«%s» stands for %s" % [row[1], row[2]], 0.0001)
	return true


## §8яф.22: «Росчерк»'s «60 урона» is its knob times the third blow of a series - 4 × 15.
func test_the_flourish_s_sixty_is_four_third_blows() -> bool:
	check(LINES[&"flourish"].contains("60 урона"), "control: «60 урона» in its line")
	check_near(float(Trophies.TUNING[&"trophy/sign/blow"]) * float(Fists.TUNING[&"fists/finisher_damage"]), 60.0, "«60 урона»: trophy/sign/blow × fists/finisher_damage", 0.0001)
	return true


## Task 67.4 (the scriptwriter, the rules of page 65.15): the cards write a per cent
## glued to its number («+30%»), as the upgrades' posters do - the trophies too.
func test_per_cents_glued() -> bool:
	var spaced := RegEx.create_from_string("\\d %")
	for id: StringName in LINES:
		check(spaced.search(ModuleDb.get_def(id).text) == null, "no «N %%» with a space in %s's line" % id)
	check(LINES[&"ram_drive"].contains("50%") and LINES[&"counter_plan"].contains("10%") and LINES[&"counter_plan"].contains("100%") and LINES[&"smoke_break"].contains("25%") and LINES[&"thermo_loop"].contains("+5%"), "the lines' per cents")
	return true


## «Встречный план»'s line says «убийство выстрелом» (§8яф.13; task 67.4): the plan
## grows by the death of an enemy a module's blow killed and by nothing else - a hit,
## a stun, one killed by the fists add nothing.
func test_the_plan_counts_enemies_a_shot_killed_and_nothing_else() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(&"test_trophy_words55", &"run/rewards", Tuning.Op.SET, 1.0)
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
	Tuning.set_value(&"drum/preset", 1.0)


## The effect of «`title`» in docs/catalog.md's trophies' tables ("" none).
static func catalog_line(title: String) -> String:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var inside := false
	for row in text.split("\n"):
		if row.begins_with("## "):
			inside = row.strip_edges() == "## Элитные аугментации — трофеи боссов"
			continue
		if inside and row.begins_with("| «%s» |" % title):
			return row.split("|")[4].strip_edges()
	return ""
