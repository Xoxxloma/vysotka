## Acceptance, rules 8ya (task 21, idea 15, D-072; game-developer's 3b18680): the flats behind
## the corridors' walls.
## 1: a theme a flat - on tier 1 a kitchen, a room, a bedroom, a communal flat, an abandoned one.
## 5: on tier 2 the workshops' back rooms - a utility room, a locker room, a store, a rest room,
##    an abandoned one.
## 3: a stove at most once a flat (none on tier 2's back rooms, §8с.13).
## The generator on 50 seeds a tier, a block of 20 x 12 m (FlatsLook.build into a holder of the
## test's own): each flat's theme (its floor's meta), each flat's stoves (the props of its kits).
## Mutation (the lead): two stoves in one flat.
extends "res://tests/qa/qa_base.gd"

const MARK := "const STOVE_KITS"
const SEEDS := 50
const TIER_1: Array[StringName] = [&"kitchen", &"room", &"bedroom", &"communal", &"abandoned"]
const TIER_2: Array[StringName] = [&"utility", &"lockers", &"store", &"rest", &"abandoned"]
const BLOCK := Rect2(0.0, 0.0, 20.0, 12.0)
const ROOM := Rect2(-6.0, -6.0, 32.0, 24.0)


## The stoves under `node` (its kits' props named so).
static func _stoves(node: Node) -> int:
	var count := 0
	for found in node.find_children("*", "", true, false):
		if found is KitItem and String(found.get_meta(&"prop", "")).contains("stove"):
			count += 1
	return count


func test_a_theme_a_flat_and_a_stove_at_most_once() -> bool:
	if not awaits_text(MARK, "rules 8ya: the flats' themes"):
		return true
	var wrong_theme: Array[String] = []
	var two_stoves: Array[String] = []
	var stoves_seen := 0
	var flats_seen := 0
	for tier in [1, 2]:
		var themes: Array[StringName] = TIER_1 if tier == 1 else TIER_2
		for n in SEEDS:
			var holder := Node3D.new()
			tree.root.add_child(holder)
			(FlatsLook as Script).call(&"build", holder, BLOCK, ROOM, 22500 + n, tier == 2)
			await frames(1)
			var per_flat := {}
			for child in holder.get_children():
				if child.has_meta(FlatsLook.META_THEME):
					flats_seen += 1
					var theme := StringName(child.get_meta(FlatsLook.META_THEME))
					if not themes.has(theme) and wrong_theme.size() < 6:
						wrong_theme.append("tier %d seed %d: %s" % [tier, n, theme])
				if child.has_meta(FlatsLook.META_KIT) and child.has_meta(FlatsLook.META_FLAT):
					var index := int(child.get_meta(FlatsLook.META_FLAT))
					per_flat[index] = int(per_flat.get(index, 0)) + _stoves(child)
			for index: int in per_flat:
				stoves_seen += int(per_flat[index])
				var most := 1 if tier == 1 else 0
				if int(per_flat[index]) > most and two_stoves.size() < 6:
					two_stoves.append("tier %d seed %d flat %d: %d stoves" % [tier, n, index, int(per_flat[index])])
			holder.free()
	check(flats_seen > SEEDS * 2, "control: the flats built: %d" % flats_seen)
	check(stoves_seen > 0, "control: some stoves on tier 1: %d" % stoves_seen)
	check(wrong_theme.is_empty(), "§8я.1, §8я.5 a theme of the tier's a flat: %s" % [wrong_theme])
	check(two_stoves.is_empty(), "§8я.3 (M) a stove at most once a flat (none on tier 2): %s" % [two_stoves])
	return true
