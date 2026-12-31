## A tier's places' dress (TierDress, TierDef.dress, RoomLayout.dress; docs/engineering.md §14 П4): a place wears the dress of the tier
## it is of - every place of a tier's pools its tier's own, its path's where the path has one (TierDef.path_dress),
## the house's rooms (no tier's prefix) the base; one dress a script.
extends TestCase


func test_a_place_wears_its_tier_s_dress() -> bool:
	var base := TierDress.of(null)
	check((base.get_script() as Script) == TierDress, "no place: the house's own (the base)")
	for tier: int in range(1, Tiers.MOST + 1):
		var def := Tiers.def(tier)
		for path: StringName in def.pools:
			for id: StringName in def.pools[path]:
				var of_tier := def
				for other: int in range(1, Tiers.MOST + 1):
					var prefix := Tiers.def(other).prefix
					if not prefix.is_empty() and String(id).begins_with(prefix):
						of_tier = Tiers.def(other)
				var layout := RoomTemplates.make(id)
				var dress := TierDress.of(layout)
				var script := dress.get_script() as Script
				var wanted: String = of_tier.path_dress.get(path, of_tier.dress)
				check_eq(script.resource_path if not wanted.is_empty() else "", wanted, "tier %d, %s: the dress of tier %d" % [tier, id, of_tier.level])
				check(TierDress.of(RoomTemplates.make(id)) == dress, "%s: one dress a script" % id)
	var ducts := TierDress.of(RoomTemplates.make(&"t4_cable_tunnel")).get_script() as Script
	check(ducts != (TierDress.of(RoomTemplates.make(&"t4_auditorium")).get_script() as Script), "tier 4's way behind the walls its own, not the halls'")
	return true
