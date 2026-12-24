## Extension probe «a new knob» (docs/tasks/112_target_plan.md §1.8; docs/engineering.md §5, §14 П8, П9): a stand-in
## owner's knob is found, scaled and set through the extension point alone. Green means, with no file of the game
## edited:
## 1. a stand-in owner under tests/extension/ has a knob in its TUNING and its trait beside it (KNOB_TRAITS: an enemy's
##    health, Knob.TIER_HP) - no X.register() call from another module, no list of knob names anywhere;
## 2. F1 finds the knob by itself (its value, its default) and a change in F1 reaches the owner's reading;
## 3. on the game's defaults a tier above the first scales it by its trait as every enemy's health (Tiers' scale of the
##    tier), the house's stage the same; its default read in a test by Tuning.default_of, never a literal.
## Owner: step 3 (the tiers read Knob traits in place of SCALED_HP/SCALED_DAMAGE; F1 finds knobs with no register()).
## The owner joins the knobs' owners by their own entry (Knob.give: the game names it nowhere, as F1 skips tests/)
## and leaves by Knob.take.
extends TestCase

const OWNER := preload("res://tests/extension/probe_knob_owner.gd")
const HOUSE_STAGE := preload("res://run/house_stage.gd")
const KEY := &"probe_knob/hp"
const SOURCE := &"test_extension_knob"
## A real enemy's health the tiers scale as health (its own trait, Knob.TIER_HP), to compare with.
const PEER := &"brute/hp"


func cleanup() -> void:
	Tiers.clear_numbers()
	HOUSE_STAGE.clear()
	Tuning.remove_modifiers(SOURCE)
	if Tuning.has_key(KEY):
		Tuning.set_value(KEY, Tuning.default_of(KEY))
	Knob.take(OWNER)
	super()


func test_a_new_knob_is_found_and_scaled_by_its_trait() -> bool:
	check(not _in_f1(), "control: F1 has no such knob before")
	check(not Tiers.enemy_keys().has(KEY), "control: no tier scales it before")
	Knob.give(OWNER)
	check(Knob.given().has(OWNER), "given by the owners' own entry")
	await _found_and_set_in_f1()
	_scaled_by_its_trait()
	_grown_by_the_house_s_stage()
	Knob.take(OWNER)
	check(not _in_f1() and not Tiers.enemy_keys().has(KEY), "taken out: F1 and the tiers have it no more")
	return true


## Part 2: F1 finds the knob in its owner's table, registers it with that default as it does every knob's
## (register_every_knob), shows it; an edit in its row reaches the owner's reading.
func _found_and_set_in_f1() -> void:
	var table := _f1_table()
	check(not table.is_empty(), "F1 finds its owner's table by itself")
	if table.is_empty():
		return
	var owners_default: float = table[KEY]
	check_near(owners_default, Knob.default_of(KEY, -1.0), "the owner's number is the knob's default by its key, no register()")
	Tuning.f(KEY, owners_default)
	check_near(owners_default, Tuning.default_of(KEY), "registered as F1 does, its default the owner's")
	check_near(OWNER.hp(), Tuning.default_of(KEY), "its value its default")
	var hud := DebugHud.new()
	add_node(hud)
	await frames(2)
	var spin := hud.get_spin_box(KEY)
	check(spin != null, "F1 has its row")
	if spin == null:
		return
	check_near(spin.value, Tuning.default_of(KEY), "its row shows its value")
	spin.value = Tuning.default_of(KEY) * 2.0
	check_near(OWNER.hp(), Tuning.default_of(KEY) * 2.0, "a change in F1 reaches the owner's reading")
	Tuning.set_value(KEY, Tuning.default_of(KEY))


## Part 3: on each tier above the first its value grows by the tier's health scale, as a real enemy's health does.
func _scaled_by_its_trait() -> void:
	check_eq(Tiers.trait_of(KEY), Knob.TIER_HP, "the tiers read its trait")
	check(Tiers.enemy_keys().has(KEY) and Tiers.hp_keys().has(KEY), "a tier scales it as health")
	var peer_default := Tuning.f(PEER, Knob.default_of(PEER))
	for tier: int in range(2, Tiers.MOST + 1):
		Tiers.apply_numbers(tier)
		var scale := Tiers.knob("enemy_hp", tier)
		check(scale > 1.0, "tier %d scales health" % tier)
		check_near(OWNER.hp(), Tuning.default_of(KEY) * scale, "tier %d: ×%s/enemy_hp" % [tier, tier])
		check_near(OWNER.hp() / Tuning.default_of(KEY), Tuning.f(PEER, peer_default) / Tuning.default_of(PEER), "tier %d: as %s" % [tier, PEER])
	Tiers.apply_numbers(1)
	check_near(OWNER.hp(), Tuning.default_of(KEY), "tier 1 scales nothing")
	Tiers.clear_numbers()


## Part 3: the house's stage grows it as every enemy's health (HouseStage.hp_keys by the trait).
func _grown_by_the_house_s_stage() -> void:
	check(HOUSE_STAGE.hp_keys().has(KEY), "the house's stage grows it")
	for key: StringName in HOUSE_STAGE.TUNING:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, HOUSE_STAGE.TUNING[key])
	var stage := 2
	Tuning.add_modifier(SOURCE, &"meta/unlock_stage", Tuning.Op.SET, float(stage))
	HOUSE_STAGE.enter(2, 3)
	var grown := HOUSE_STAGE.hp_scale(stage)
	check(grown > 1.0, "stage %d grows health" % stage)
	check_near(OWNER.hp(), Tuning.default_of(KEY) * grown, "stage %d: ×%s" % [stage, grown])
	HOUSE_STAGE.clear()
	Tuning.remove_modifiers(SOURCE)


func _f1_table() -> Dictionary:
	for table: Dictionary in DebugHud.knob_tables():
		if table.has(KEY):
			return table
	return {}


func _in_f1() -> bool:
	return not _f1_table().is_empty()
