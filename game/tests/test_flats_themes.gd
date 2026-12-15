## Rules §8я.1-6 (task 21, idea 15; D-072): the flats behind the corridors' walls
## (FlatsLook), over 50 seeds and blocks of the sizes the corridors have, on both
## tiers: a theme a flat (tier 1 a kitchen, a room, a bedroom, a communal one, an
## abandoned one; tier 2 a utility room, a locker room, a store, a workers' rest
## room, an abandoned one), only its theme's kits (the kits there are - no new
## ones), a stove at most once a flat (none on tier 2), and every flat at least
## one thing its neighbour has not.
extends TestCase

const SEEDS := 50
## Blocks of the flats as the corridors make them (x by z, m).
const BLOCKS: Array[Vector2] = [Vector2(16.0, 5.0), Vector2(12.0, 8.0), Vector2(22.0, 6.0), Vector2(9.0, 4.0)]
const ROOM := Rect2(-30.0, -30.0, 80.0, 60.0)


## The flats of `holder`: [{index, theme, rect, kits: [names], stoves}].
func _flats(holder: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for node in holder.get_children():
		if node.has_meta(FlatsLook.META_THEME):
			out.append({"index": int(String(node.name).trim_prefix("FlatFloor")), "theme": node.get_meta(FlatsLook.META_THEME), "rect": node.get_meta(FlatsLook.META_FLAT), "kits": [], "stoves": 0})
	for node in holder.get_children():
		if not node.has_meta(FlatsLook.META_KIT):
			continue
		for flat in out:
			if flat["index"] == int(node.get_meta(FlatsLook.META_FLAT)):
				(flat["kits"] as Array).append(String(node.get_meta(FlatsLook.META_KIT)))
				for item in node.find_children("*", "", true, false):
					if item is KitItem and (item as KitItem).prop == "stove_gas" and (item as KitItem).visible:
						flat["stoves"] = int(flat["stoves"]) + 1
	return out


func _allowed(theme: StringName, store: bool) -> Array[String]:
	var out: Array[String] = []
	for names: Array in FlatsLook.kits_of(theme, store):
		for name: String in names:
			out.append(name)
	if theme == FlatsLook.COMMUNAL:
		out.append("dining_table")
	if store and theme == FlatsLook.STORE:
		out.append(FlatsLook.STORE_LARGE)
	return out


func _check_tier(store: bool) -> void:
	var tier := "tier 2" if store else "tier 1"
	var themes_seen := {}
	var bad_theme: Array[String] = []
	var bad_kit: Array[String] = []
	var stoves: Array[String] = []
	var empty: Array[String] = []
	var same: Array[String] = []
	var flats_count := 0
	for seed in range(1, SEEDS + 1):
		for size in BLOCKS:
			var holder := Node3D.new()
			FlatsLook.build(holder, Rect2(Vector2.ZERO, size), ROOM, seed, store)
			var flats := _flats(holder)
			flats_count += flats.size()
			var allowed_themes: Array[StringName] = FlatsLook.T2_THEMES if store else FlatsLook.THEMES + ([FlatsLook.COMMUNAL] as Array[StringName])
			for flat in flats:
				var theme: StringName = flat["theme"]
				themes_seen[theme] = true
				var where := "seed %d block %s flat %d (%s)" % [seed, size, flat["index"], theme]
				if not allowed_themes.has(theme):
					bad_theme.append(where)
				var allowed := _allowed(theme, store)
				for kit: String in flat["kits"]:
					if not allowed.has(kit):
						bad_kit.append("%s: %s" % [where, kit])
				var most := 0 if store else 1
				if int(flat["stoves"]) > most:
					stoves.append("%s: %d" % [where, flat["stoves"]])
				if (flat["kits"] as Array).is_empty():
					empty.append(where)
			for a in flats.size():
				for b in range(a + 1, flats.size()):
					if not FlatsLook.touch(flats[a]["rect"], flats[b]["rect"]):
						continue
					var kits_a: Array = flats[a]["kits"]
					var kits_b: Array = flats[b]["kits"]
					var a_own := kits_a.any(func(kit: String) -> bool: return not kits_b.has(kit))
					var b_own := kits_b.any(func(kit: String) -> bool: return not kits_a.has(kit))
					if not (a_own and b_own):
						same.append("seed %d block %s flats %d %s / %d %s" % [seed, size, flats[a]["index"], kits_a, flats[b]["index"], kits_b])
			holder.free()
	check(flats_count > SEEDS * BLOCKS.size(), "control: %s's flats built: %d" % [tier, flats_count])
	check(bad_theme.is_empty(), "§8я.1, 5 %s: a theme of its set each: %s" % [tier, bad_theme.slice(0, 5)])
	var expected: Array[StringName] = FlatsLook.T2_THEMES if store else FlatsLook.THEMES + ([FlatsLook.COMMUNAL] as Array[StringName])
	for theme in expected:
		check(themes_seen.has(theme), "§8я.1, 5 %s: the theme %s comes up" % [tier, theme])
	check(bad_kit.is_empty(), "§8я.2 %s: only its theme's kits (the kits there are): %s" % [tier, bad_kit.slice(0, 5)])
	check(stoves.is_empty(), "§8я.3 %s: a stove at most once a flat%s: %s" % [tier, " (none on tier 2)" if store else "", stoves.slice(0, 5)])
	check(empty.is_empty(), "§8я.4 %s: every flat something in it: %s" % [tier, empty.slice(0, 5)])
	check(same.is_empty(), "§8я.4 %s: every flat a thing its neighbour has not: %s" % [tier, same.slice(0, 5)])


func test_tier_1_flats_by_theme_over_50_seeds() -> bool:
	_check_tier(false)
	return true


func test_tier_2_back_rooms_by_theme_over_50_seeds() -> bool:
	_check_tier(true)
	return true


func test_no_theme_shares_a_kit_with_another_on_its_tier() -> bool:
	for store: bool in [false, true]:
		var owner := {}
		var themes: Array[StringName] = FlatsLook.T2_THEMES if store else FlatsLook.THEMES + ([FlatsLook.COMMUNAL] as Array[StringName])
		for theme in themes:
			for names: Array in FlatsLook.kits_of(theme, store):
				for name: String in names:
					check(not owner.has(name) or owner[name] == theme, "§8я.4 %s: %s in %s and %s" % ["tier 2" if store else "tier 1", name, owner.get(name, ""), theme])
					owner[name] = theme
					check(Kit.scene_of(name) != null, "§8я.2 the kit %s is there" % name)
	return true
