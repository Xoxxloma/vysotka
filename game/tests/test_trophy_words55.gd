## Task 55, the final pass (the scriptwriter's lines, 14 Dec): the six trophies'
## cards say what the lead's task gives, word for word, and docs/catalog.md says the
## same (its tables' way: the first letter small, no last full stop); the numbers in
## a line are its knobs' defaults (§8яф.7: a knob moved - the line and the catalog
## with it); per cents the game's way, a space before the sign.
extends TestCase

const LINES: Dictionary[StringName, String] = {
	&"thermo_loop": "Каждое четвёртое попадание кулаком плещет кипятком вокруг: лужа 3 с жжёт врагов.",
	&"ram_drive": "Раз в 4 с сильный удар идёт широким махом: всем в дуге +50 % урона и отброс. Пол в дуге 5 с мокрый: отброс по нему в полтора раза дальше.",
	&"watch_code": "Каждый выстрел барабана зовёт ещё одного жильца: каждый 5 с дерётся за героя.",
	&"coupling": "Раз в 6 с рывок бросает цепь вперёд: до трёх врагов на пути стягивает в кучу, бьёт и оглушает на 1 с.",
	&"counter_plan": "Каждый убитый враг — 10 % плана. При 100 % следующий выстрел без перезарядки и с двойным уроном.",
	&"smoke_break": "В бою, если героя 2 с не били, он лечится: 3 здоровья в секунду. От отдыха до отдыха — до 20 % здоровья.",
}
## What a line says in numbers: [the words in it, the knob, the knob's value they stand for].
const NUMBERS: Array[Array] = [
	[&"thermo_loop", "четвёртое попадание", &"trophy/thermo_loop/every", 4.0],
	[&"thermo_loop", "лужа 3 с", &"trophy/thermo_loop/sec", 3.0],
	[&"ram_drive", "Раз в 4 с", &"trophy/ram/every", 4.0],
	[&"ram_drive", "+50 % урона", &"trophy/ram/scale", 1.5],
	[&"ram_drive", "5 с мокрый", &"trophy/ram/wet_sec", 5.0],
	[&"watch_code", "ещё одного жильца", &"trophy/watch_code/count", 1.0],
	[&"watch_code", "каждый 5 с", &"trophy/watch_code/sec", 5.0],
	[&"coupling", "Раз в 6 с", &"trophy/coupling/every", 6.0],
	[&"coupling", "до трёх врагов", &"trophy/coupling/targets", 3.0],
	[&"coupling", "оглушает на 1 с", &"trophy/coupling/stun", 1.0],
	[&"counter_plan", "— 10 % плана", &"trophy/counter_plan/per_kill", 10.0],
	[&"counter_plan", "двойным уроном", &"trophy/counter_plan/scale", 2.0],
	[&"smoke_break", "2 с не били", &"trophy/smoke_break/quiet", 2.0],
	[&"smoke_break", "3 здоровья в секунду", &"trophy/smoke_break/heal", 3.0],
	[&"smoke_break", "до 20 % здоровья", &"trophy/smoke_break/rest_most", 0.2],
]


func test_the_six_cards_say_the_scriptwriter_s_lines() -> bool:
	check_eq(ModuleDb.TROPHY_ROWS.size(), LINES.size(), "six trophies, a line each")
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


## The game's cards write a per cent with a space before the sign («+30 %»).
func test_per_cents_with_a_space() -> bool:
	var glued := RegEx.create_from_string("\\d%")
	for id: StringName in LINES:
		check(glued.search(ModuleDb.get_def(id).text) == null, "no «N%%» without a space in %s's line" % id)
	check(LINES[&"ram_drive"].contains("+50 %") and LINES[&"counter_plan"].contains("10 %") and LINES[&"counter_plan"].contains("100 %") and LINES[&"smoke_break"].contains("20 %"), "the lines' per cents")
	return true


## «Встречный план»'s line says «убитый враг»: the plan grows by an enemy's death
## and by nothing else - a hit, a stun, a strike broken off add nothing.
func test_the_plan_counts_enemies_killed_and_nothing_else() -> bool:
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
	await physics_frames(2)
	check_near(rig.trophies.plan(), 10.0, "an enemy killed: 10 % of the plan")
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
