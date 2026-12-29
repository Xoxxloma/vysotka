## Extension probe «the words of a build» (rules §8яяг.17-18; docs/ARCHITECTURE.md «Своя пассивная каморы»): a stand-in
## passive of «Импульс» takes every word by its row and hears it from the real thing. Green means, with no file of the
## game edited: each word comes from the player's hand; nothing at second hand gives one; the charge is one, spent by his
## own dash alone; the passives' shared limits hold for a new one too.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const Words := preload("res://tests/stubs/words.gd")
const PROBE := preload("res://tests/extension/probe_word_passive.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const WOUNDS_LOOK := preload("res://drum/wounds_look.gd")
const PASSIVE := &"probe_words"
const ROW := {
	"id": PASSIVE, "chamber": &"wave", "effect": "res://tests/extension/probe_word_passive.gd",
	"gives": [BuildWords.WALL],
	"takes": [
		BuildWords.DASH, BuildWords.STRIKE, BuildWords.CRIT, BuildWords.WALL, BuildWords.KILL, BuildWords.WEAK, BuildWords.HURT,
	],
}
const WORDS: Dictionary[StringName, String] = {
	&"MOD_PROBE_WORDS_TITLE": "Проба", &"MOD_PROBE_WORDS_TEXT": "Слова.", &"MOD_PROBE_WORDS_LETTERS": "ПРБ",
}
const SURE := &"test_sure"

var _words := Words.new()
var _rig: Rig


func cleanup() -> void:
	Tuning.remove_modifiers(SURE)
	if _rig != null:
		_rig.close()
		_rig = null
	ModuleDb.take(PASSIVE)
	_words.drop()
	super()


func _stage() -> void:
	_words.put(WORDS)
	ModuleDb.give(ROW)
	_rig = Rig.new(self, &"wave", [PASSIVE])
	await physics_frames(3)
	PROBE.heard.clear()


func _heard() -> Array[String]:
	var out := PROBE.heard.duplicate()
	PROBE.heard.clear()
	return out


## The wave's own damage.
func _wave() -> float:
	return Tuning.f(&"module/wave/damage", ModuleDb.PRESET_TUNING[&"module/wave/damage"])


func test_a_word_nobody_knows_is_an_error() -> bool:
	check(ModuleDef.row_errors(ROW, ModuleDef.PASSIVE).is_empty(), "every word of the list is one")
	var wrong := ROW.duplicate()
	wrong["gives"] = [&"jump"]
	check(not ModuleDef.row_errors(wrong, ModuleDef.PASSIVE).is_empty(), "an unknown one is named")
	return true


func test_the_words_of_every_card_are_of_the_list() -> bool:
	for id in StyleCards.all_ids():
		check_eq(BuildWords.row_errors(StyleCards.row(id)), PackedStringArray(), "the card %s" % id)
	return true


func test_it_hears_what_its_row_takes() -> bool:
	await _stage()
	check(_rig.rig.passives.acting(PASSIVE).wrong_words().is_empty(), "each word of its row heard, no other")
	return true


func test_the_charge_waits_for_his_own_dash() -> bool:
	await _stage()
	_rig.fire(&"wave")
	_rig.fire(&"wave")
	check_eq(_heard(), ["shot", "shot"] as Array[String], "two shots")
	_rig.fire(&"lunge")
	await _rig.wait(0.6)
	check_eq(_heard(), ["flight"] as Array[String], "the chamber's flight is a dash and spends nothing")
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
	await _rig.wait(1.5)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: and again")
	await _rig.wait(0.5)
	check_eq(_heard(), ["dash charged", "dash"] as Array[String], "one charge of two shots, spent once")
	_rig.fire(&"wave")
	Events.tier_room_started.emit(RoomInfo.new())
	check_eq(_heard(), ["shot", "room"] as Array[String], "a new room takes the charge")
	return true


func test_the_strike_the_crit_and_the_blow_on_him() -> bool:
	await _stage()
	var enemy := _rig.dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
	await _rig.wait(1.0)
	check_eq(_heard(), ["strike"] as Array[String], "the strong strike once; the blow it gave back says nothing")
	Tuning.add_modifier(SURE, &"crit/chance", Tuning.Op.ADD, 1.0)
	Tuning.add_modifier(SURE, &"crit/chance_max", Tuning.Op.ADD, 1.0)
	enemy.global_position = Vector3(0.0, 0.0, -1.2)
	enemy.clear_knockback()
	await physics_frames(2)
	await _rig.punch()
	check_eq(_heard(), ["fist crit"] as Array[String], "the fists' crit")
	Tuning.add_modifier(SURE, &"shot_crit/chance", Tuning.Op.ADD, 1.0)
	enemy.global_position = Vector3(0.0, 0.0, -2.0)
	_rig.fire(&"wave")
	var heard := _heard()
	check(heard.count("shot crit") == 1 and not heard.has("fist crit"), "the shot's crit, once a shot: %s" % [heard])
	Tuning.remove_modifiers(SURE)
	var before := Rig.lost(enemy)
	_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	check_eq(_heard(), ["hurt"] as Array[String], "a blow on him; the wave it let off gives no word, no shot")
	check_near(Rig.lost(enemy) - before, _wave() * 0.5, "that wave: half of the chamber's", 0.01)
	Events.hit_blocked.emit(HitInfo.make(5.0, HitInfo.KIND_MELEE), &"screen")
	check_eq(_heard(), ["blocked"] as Array[String], "a blow stopped is told apart")
	return true


func test_the_wall_and_the_death_of_a_weakened_one() -> bool:
	await _stage()
	var enemy := _rig.dummy(Vector3(0.0, 0.0, -2.0), 40.0)
	await physics_frames(2)
	Events.wall_slammed.emit(enemy, HitInfo.make(5.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, Enemy.WALL_TAG))
	check_eq(_heard(), ["wall"] as Array[String], "sent into a wall by the hero")
	Events.wall_slammed.emit(enemy, HitInfo.make(5.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, Enemy.WALL_TAG))
	check(_heard().is_empty(), "control: by somebody else")
	var whole := _rig.dummy(Vector3(0.0, 0.0, -1.5), 5.0)
	await physics_frames(2)
	whole.hurtbox.take_hit(PlayerDamage.hit(50.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))
	check(_heard().is_empty(), "one that died whole")
	var shot := _rig.rig.effects.shot_of(&"wave")
	WOUNDS.lay(enemy, &"rail_burn", shot, 100.0, 2.0, WOUNDS_LOOK.Kind.FIRE)
	check(enemy.is_weakened(), "a burning one is weakened")
	await _rig.wait(0.7)
	check_eq(_heard(), ["weak kill"] as Array[String], "dead of a wound, weakened as he died")
	var slowed := _rig.dummy(Vector3(0.0, 0.0, -2.0), 5.0)
	slowed.slow(3.0, 0.5)
	slowed.hurtbox.take_hit(PlayerDamage.hit(50.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))
	check_eq(_heard(), ["weak kill"] as Array[String], "a slowed one")
	var own := _rig.dummy(Vector3(0.0, 0.0, -2.0), 5.0)
	own.slow(3.0, 0.5)
	_rig.rig.passives.acting(PASSIVE).strike(own, 50.0)
	check(own.health.is_dead() and _heard().is_empty(), "one its own blow killed is not told it")
	return true


## Whom nothing sends anywhere takes the strong strike in the wall's place.
func test_a_boss_s_wall_is_the_strong_strike() -> bool:
	await _stage()
	var boss := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	boss.traits.append(Traits.DAZE_PROOF)
	await physics_frames(2)
	(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
	await _rig.wait(1.0)
	check_eq(_heard(), ["strike", "wall"] as Array[String], "both words, once each")
	return true


func test_the_raises_add_up_over_the_shots_scale() -> bool:
	await _stage()
	var whole := _rig.dummy(Vector3(-2.0, 0.0, 0.0))
	var weak := _rig.dummy(Vector3(2.0, 0.0, 0.0))
	weak.slow(5.0, 0.5)
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(whole), _wave() * 1.5, "its blow and a half", 0.01)
	check_near(Rig.lost(weak), _wave() * 1.75, "a blow, a half and a quarter: added, not multiplied", 0.01)
	var before := Rig.lost(whole)
	_rig.rig.effects.next_scale = 2.5
	_rig.fire(&"wave")
	check_near(Rig.lost(whole) - before, _wave() * 2.5 * 1.75, "stunned by now; over the shot's scale, not under one limit with it", 0.01)
	return true


func test_the_shared_limits() -> bool:
	await _stage()
	var port := PassivePort.new(_rig.hero, _rig.rig.drum, _rig.rig.effects)
	var enemy := _rig.dummy(Vector3(0.0, 0.0, -2.0))
	check(port.stun(enemy, 0.2), "stunned")
	_rig.rig.effects.advance(2.9)
	check(not port.stun(enemy, 0.2), "not again in 3 s")
	_rig.rig.effects.advance(0.2)
	check(port.stun(enemy, 0.2), "and after them")
	check(_rig.rig.drum.fire(), "control: a shot")
	var whole := _rig.rig.drum.cooldown_total()
	port.new_recharge()
	port.refund(0.5)
	port.refund(0.5)
	check_near(_rig.rig.drum.cooldown_left(), whole * 0.3, "70 % of a recharge by all of them", 0.05)
	return true
