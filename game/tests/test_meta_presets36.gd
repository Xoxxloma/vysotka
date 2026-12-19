## Task 36.1а (the author's tasks/36.md; docs/tasks/36_plan.md): F1's presets of
## the shelter's purchases - 0 nothing bought; 100 every step of every row made
## and sold now; 50 those steps in the order a player buys them (the tier a row
## opens on, the price) as many as half their prices in all pays for; no scrap
## paid (the scrap, the tasks, the tier as they were; nothing kept as paid);
## «вернуть свою» puts the meta file back byte for byte, one copy however many
## presets, no file before - none again; the name of what is bought (0 / 50 /
## 100 / свой); F1's four buttons.
extends TestCase

const PRESETS := preload("res://run/meta_presets.gd")


func cleanup() -> void:
	if FileAccess.file_exists(PRESETS.backup_path()):
		DirAccess.remove_absolute(PRESETS.backup_path())
	super()


## Every row made and sold now: id -> its steps sold now.
static func _made() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: StringName in MetaPerks.DEFS:
		var def: Array = MetaPerks.DEFS[id]
		if bool(def[5]) and int(def[3]) > 0:
			out[id] = int(def[3])
	return out


static func _steps(entries: Array) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for entry: Array in entries:
		out[StringName(entry[0])] = int(entry[1])
	return out


static func _price(entries: Array) -> int:
	var total := 0
	for entry: Array in entries:
		total += int(entry[2])
	return total


func test_0_100_and_50() -> bool:
	MetaStore.add_scrap(123)
	MetaStore.reach_tier(2)
	PRESETS.apply(100)
	check_eq(MetaStore.all_steps(), _made(), "36.1а 100: every step of every row made and sold now")
	check_eq(MetaStore.scrap(), 123, "no scrap paid")
	check_eq(MetaStore.tier_reached(), 2, "the tier as it was")
	check(MetaStore.paid().is_empty(), "nothing kept as paid: the engineer's reset gives back no scrap never paid")
	check_eq(PRESETS.name_now(), "100", "its name")
	PRESETS.apply(0)
	check(MetaStore.all_steps().is_empty(), "36.1а 0: nothing bought")
	check_eq(MetaStore.scrap(), 123, "the scrap as it was")
	check_eq(PRESETS.name_now(), "0", "its name")
	PRESETS.apply(50)
	var full: Array = PRESETS.steps_of(100)
	var half: Array = PRESETS.steps_of(50)
	var total := _price(full)
	var spent := _price(half)
	check(not half.is_empty() and half.size() < full.size(), "50: some, not all (%d of %d steps)" % [half.size(), full.size()])
	check(float(spent) <= total / 2.0 and float(spent + int(full[half.size()][2])) > total / 2.0, "36.1а 50: half the tree's prices pays for these (%d of %d), not one more" % [spent, total])
	check_eq(half, full.slice(0, half.size()), "50: the first of the buying order")
	var tier_1_cheapest := 1 << 30
	for entry: Array in full:
		if MetaPerks.opens_on(StringName(entry[0])) == 1:
			tier_1_cheapest = mini(tier_1_cheapest, int(entry[2]))
	check_eq(int(full[0][2]), tier_1_cheapest, "the buying order opens on tier 1's cheapest step")
	var tiers_rise := true
	var seen: Dictionary = {}
	var in_order := true
	for index in full.size():
		var entry: Array = full[index]
		if index > 0 and MetaPerks.opens_on(StringName(entry[0])) < MetaPerks.opens_on(StringName(full[index - 1][0])):
			tiers_rise = false
		in_order = in_order and int(seen.get(entry[0], 0)) + 1 == int(entry[1])
		seen[entry[0]] = int(entry[1])
	check(tiers_rise, "by the tier a row opens on first (its knob meta/<id>/tier where it has one, task 80.2)")
	check(in_order, "a row's steps one after another")
	check_eq(_steps(full), _made(), "the order holds every step (none lost)")
	check_eq(MetaStore.all_steps(), _steps(half), "50 laid")
	check_eq(PRESETS.name_now(), "50", "its name")
	MetaStore.set_steps(StringName(half[0][0]), int(half[0][1]) + 1)
	check_eq(PRESETS.name_now(), PRESETS.CUSTOM, "a step more: «%s»" % PRESETS.CUSTOM)
	return true


func test_back_byte_for_byte() -> bool:
	MetaStore.add_scrap(321)
	MetaStore.set_steps(&"fists", 2)
	MetaStore.reach_tier(2)
	var before := FileAccess.get_file_as_bytes(MetaStore.file())
	check(not before.is_empty(), "control: the meta file there")
	check(not PRESETS.has_backup(), "control: no copy yet")
	PRESETS.apply(100)
	check(PRESETS.has_backup(), "36.1а a preset keeps the file as it was")
	PRESETS.apply(50)
	check(FileAccess.get_file_as_bytes(MetaStore.file()) != before, "control: the file changed")
	check(PRESETS.restore(), "36.1а «вернуть свою»")
	check_eq(FileAccess.get_file_as_bytes(MetaStore.file()), before, "36.1а back as before the first preset, byte for byte (a second keeps the first copy)")
	check_eq(MetaStore.steps(&"fists"), 2, "the purchases as they were")
	check(not PRESETS.has_backup(), "the copy gone")
	check(not PRESETS.restore(), "nothing more to restore")
	DirAccess.remove_absolute(MetaStore.file())
	PRESETS.apply(100)
	check(FileAccess.file_exists(MetaStore.file()), "control: no file before, a preset writes one")
	check(PRESETS.restore() and not FileAccess.file_exists(MetaStore.file()), "no file before: none after")
	return true


func test_f1_buttons() -> bool:
	var hud := DebugHud.new()
	var actions: Array = hud.call(&"_meta_preset_actions")
	var texts: Array[String] = []
	for action: Array in actions:
		texts.append(String(action[0]))
	check_eq(texts, ["мета 0 %", "мета 50 %", "мета 100 %", "мета: вернуть свою"] as Array[String], "36.1а F1 «Мета»: the three presets and back")
	(actions[1][1] as Callable).call()
	check_eq(PRESETS.name_now(), "50", "«мета 50 %» lays 50")
	(actions[3][1] as Callable).call()
	check(not PRESETS.has_backup() and MetaStore.all_steps().is_empty(), "«мета: вернуть свою» back to the test's empty meta")
	hud.free()
	return true
