## The registry of the enemy roles (Roles, docs/engineering.md §2.5): each role once, its scene there with the
## registry's script, its tier's force the one that brings it, its elite flag what the tiers' elite rolls give.
extends TestCase

## Draws sampled for the roles tier 1's and tier 2's elite rolls give.
const ELITE_DRAWS := 64


func test_each_role_has_its_scene_and_its_script() -> bool:
	for def: RoleDef in Roles.all():
		check(ResourceLoader.exists(def.scene), "%s: its scene %s" % [def.id, def.scene])
		check(ResourceLoader.exists(def.script_path), "%s: its script %s" % [def.id, def.script_path])
		var node := (load(def.scene) as PackedScene).instantiate()
		var script := node.get_script() as Script
		check(script != null and script.resource_path == def.script_path, "%s: the scene's root runs %s" % [def.id, def.script_path])
		node.free()
		var constants := (load(def.script_path) as GDScript).get_script_constant_map()
		for name: String in ["ROLE", "ROLE_N"]:
			if constants.has(name) and constants[name] is StringName:
				check_eq(constants[name], def.id, "%s: the script's own %s" % [def.id, name])
	return true


func test_a_tier_gives_out_its_roles_and_a_rooms_boss_apart() -> bool:
	check_eq(Roles.of_tier(1), [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE] as Array[StringName], "tier 1's tables")
	check(not Roles.of_tier(3).has(Roles.CHIEF), "the chief: no force gives him out")
	check(Roles.of_tier(3, true).has(Roles.CHIEF), "... the boss of a tier 3 room")
	check(not Tiers.enemy_keys().has(&"chief/hp"), "§8ях.2: no tier scales the chief's health")
	var seen := {}
	for tier: int in range(1, Tiers.MOST + 1):
		for role: StringName in Roles.of_tier(tier, true):
			check(not seen.has(role), "%s on one tier" % role)
			seen[role] = true
	var of_none: Array[StringName] = []
	for def in Roles.all():
		if def.tier == 0:
			of_none.append(def.id)
	check_eq(of_none, [Roles.MANNEQUIN] as Array[StringName], "§8яяв the class's mannequin alone is of no tier")
	check_eq(seen.size() + of_none.size(), Roles.TABLE.size(), "every other role on a tier")
	check(Roles.of(&"no_such_role") == null and Roles.scene_of(&"no_such_role") == "", "an unknown role: none")
	return true


## Tiers 1 and 2 roll their elites by their own tables (TierPlan.elite_role, Workforce.elite_role): what they
## give is the registry's elite roles of those tiers, no more, no less.
func test_the_elite_rolls_of_tiers_one_and_two_give_the_registrys_elites() -> bool:
	var drawn := {}
	var met := {}
	for role: StringName in Workforce.ALL:
		met[role] = true
	for draw: int in ELITE_DRAWS:
		for second: bool in [false, true]:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([draw, second, &"elite"])
			drawn[TierPlan.elite_role(second, rng, 1)] = true
			drawn[Workforce.elite_role(second, met, rng, false)] = true
			drawn[Workforce.elite_role(second, met, rng, true)] = true
	var want := Roles.elites(1)
	want.append_array(Roles.elites(2))
	for role: StringName in drawn:
		check(want.has(role), "%s comes elite: the registry says it may" % role)
	for role: StringName in want:
		check(drawn.has(role), "%s may come elite: a roll gives it" % role)
	for tier: int in [3, 4]:
		for role: StringName in Roles.of_tier(tier):
			check_eq(Roles.may_be_elite(role, tier), Roles.elites(tier).has(role), "%s: one answer" % role)
		check(not Roles.may_be_elite(Roles.CREEP, tier), "tier %d: tier 1's creep no elite of its" % tier)
	return true
