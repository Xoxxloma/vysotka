## Rules §8яу.25-28 (task 50, slice 2): the upgrades' rarity - numbers only, the
## card's gain ×1 / ×1.5 / ×2, the soft ladders of the defence (×1.15, ×1.25) and
## the pace (×1.25, ×1.5), none for §8яу.26's; the chance by the tier, a step up
## in a risk, at least rare after a boss; «Допуск» +5 % a step; the card's level
## and word on its card, the taken one's by Upgrades.rarity_of.
extends TestCase

const RARITY := preload("res://run/rarity.gd")
const SOURCE := &"test_rarity50"


func cleanup() -> void:
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super()


func test_the_factors_and_the_ladders() -> bool:
	check_eq([RARITY.factor(&"karepin", 0), RARITY.factor(&"karepin", 1), RARITY.factor(&"karepin", 2)], [1.0, 1.5, 2.0], "§8яу.25 ×1 / ×1.5 / ×2")
	check_eq([RARITY.factor(&"damper", 1), RARITY.factor(&"damper", 2)], [1.15, 1.25], "§8яу.25 the defence's soft ladder")
	check_eq([RARITY.factor(&"numb", 2), RARITY.factor(&"dodge", 1), RARITY.factor(&"cover", 1)], [1.25, 1.15, 1.15], "the defence of role 7")
	check_eq([RARITY.factor(&"reflex", 1), RARITY.factor(&"windup", 2), RARITY.factor(&"n7", 2)], [1.25, 1.5, 1.5], "the pace of role 2")
	check_eq([RARITY.factor(&"thrust", 1), RARITY.factor(&"thrust", 2)], [1.25, 1.5], "task 51: «Тяга» on the pace's ladder")
	check_eq([RARITY.factor(&"torsion", 1), RARITY.factor(&"torsion", 2)], [1.5, 2.0], "task 51 (§8яс.11а): «Торсион», in «Довесок»'s place, has a rarity - ×1.5 / ×2")
	for id: StringName in [&"synapse", &"clip", &"request", &"overload", &"opening", &"tsiatim", &"bolt", &"recuperator", &"scavenger", &"refine"]:
		check(not RARITY.has_rarity(id), "§8яу.26 `%s` no rarity" % id)
	for id: StringName in [&"belt", &"dash_ram", &"tremor", &"konspekt"]:
		check(not RARITY.has_rarity(id), "§8яу.26 no rung, crossing or perk: `%s`" % id)
	return true


func test_a_card_says_its_level() -> bool:
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.5)
	check_eq(Upgrades.line(&"karepin", 0), "урон удара +23%", "control: common")
	check_eq(Upgrades.line(&"karepin", 1), "урон удара +34%", "§8яу.25 «отлаженная»: the gain ×1.5")
	check_eq(Upgrades.line(&"karepin", 2), "урон удара +45%", "«эталонная»: ×2")
	check_eq(Upgrades.line(&"damper", 2), "входящий урон −28%", "the defence ×1.25")
	# Task 51 (the author: «перк на +34% скорости бега слишком жёсткий»): upgrade/thrust 1.1, the pace's ladder.
	check_eq([Upgrades.line(&"thrust", 0), Upgrades.line(&"thrust", 1), Upgrades.line(&"thrust", 2)],
		["скорость бега +15%", "скорость бега +19%", "скорость бега +23%"], "task 51 «Тяга»: +15 / +19 / +22.5 % (the card rounds)")
	Upgrades.apply({&"thrust": 1}, {&"thrust": [2]})
	check_near(Tuning.f(&"player/speed", 7.0) / Tuning.base(&"player/speed", 7.0), 1.225, "task 51 «эталонная Тяга»: the run ×1.225", 0.0005)
	Upgrades.clear()
	check_eq([Upgrades.line(&"torsion", 0), Upgrades.line(&"torsion", 1), Upgrades.line(&"torsion", 2)], [
		"чем дольше без сильного удара, тем он тяжелее: за 4 с — до +100% урона",
		"чем дольше без сильного удара, тем он тяжелее: за 4 с — до +150% урона",
		"чем дольше без сильного удара, тем он тяжелее: за 4 с — до +200% урона"], "task 51 «Торсион»: +100 / +150 / +200 %, its 4 s the same")
	Upgrades.apply({&"torsion": 1}, {&"torsion": [1]})
	check_near(Tuning.f(&"strike/torsion", 0.0), 1.5, "«отлаженный Торсион»: the strike's gain +150 %", 0.001)
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), 4.0, "over the same 4 s")
	Upgrades.clear()
	Upgrades.offer_rarity({&"karepin": 2})
	var card := Upgrades.card(&"karepin")
	check_eq([card.get("rarity"), card.get("rarity_word"), card.get("line")], [2, "эталонная", "урон удара +45%"], "§8яу.29 the offered card: its level, word, line")
	Upgrades.offer_rarity({})
	check_eq(Upgrades.card(&"karepin").get("rarity"), 0, "a common card: 0")
	check_eq([Upgrades.card(&"synapse").get("rarity"), Upgrades.card(TeacherTasks.KONSPEKT).get("rarity")], [-1, -1], "§8яу.26 one with none (a perk too): -1 (game-developer-3's stamps)")
	Upgrades.apply({&"caliber": 2}, {&"caliber": [0, 2]})
	check_eq(Upgrades.rarity_of(&"caliber"), 2, "the taken one's: its best copy")
	check_near(Tuning.f(&"module/damage_scale", 1.0), 1.0 + 0.15 + 0.3, "§8яу.25 the copies' gains added («Накал Корчатова» +15 %, +30 %)", 0.001)
	return true


func test_the_chances() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	var counts := {1: [0, 0, 0], 2: [0, 0, 0]}
	for tier: int in [1, 2]:
		for i in 6000:
			counts[tier][RARITY.roll(&"karepin", tier, false, rng)] += 1
	var near := func(got: int, share: float) -> bool: return absf(got / 6000.0 - share) <= 0.02
	check(near.call(counts[1][0], 0.8) and near.call(counts[1][1], 0.17) and near.call(counts[1][2], 0.03), "§8яу.27 tier 1: 80/17/3 %%: %s" % [counts[1]])
	check(near.call(counts[2][0], 0.6) and near.call(counts[2][1], 0.3) and near.call(counts[2][2], 0.1), "tier 2: 60/30/10 %%: %s" % [counts[2]])
	var risky := [0, 0, 0]
	var boss := [0, 0, 0]
	var blat := 0
	for i in 6000:
		risky[RARITY.roll(&"karepin", 1, true, rng)] += 1
		boss[RARITY.roll(&"karepin", 1, false, rng, 0, RARITY.RARE)] += 1
		blat += 1 if RARITY.roll(&"karepin", 1, false, rng, 2) == RARITY.RARE else 0
	check_eq(risky[0], 0, "§8яу.27 a risk: a step up - no common")
	check(near.call(risky[2], 0.2), "risky: rare and special up a step: %s" % [risky])
	check_eq(boss[0], 0, "§8яу.27 after a boss: at least rare")
	check(near.call(blat, 0.27), "§8яу.28 «Допуск» ×2: rare +10 %%: %d" % blat)
	for i in 100:
		check_eq(RARITY.roll(&"synapse", 2, true, rng), RARITY.COMMON, "§8яу.26 none for «Синапс»")
	return true
