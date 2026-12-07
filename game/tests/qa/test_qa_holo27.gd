## Acceptance, rules 8як.12 (the author: «ещё 5–7 реклам»; game-developer-3's dc726a3): the holograms'
## ads. By the rule:
##   - six ads: «ГОРИЗОНТ» and the author's five - ОБЕРЕГ, СВЕТЛАЯ ПАМЯТЬ, ХЛЕБ-СОЛЬ, ПОКОЙ, ПУТЁВКА;
##   - a slogan two lines at most, each of 14 letters at most; each slogan its host's gesture;
##   - a hologram takes its ad by the room's seed; two holograms of one room - two ads;
##   - its brand shown (under the product, which turns where «Горизонт»'s glasses do).
## The amber and no red of §8д.15-19: test_qa_colors (the ad hologram in a room wears no signal).
## PENDING till `class_name HoloAds` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name HoloAds"
const ADS := "res://art/holo_ads.gd"
const BRANDS: Array[String] = ["ОБЕРЕГ", "СВЕТЛАЯ ПАМЯТЬ", "ХЛЕБ-СОЛЬ", "ПОКОЙ", "ПУТЁВКА"]
const LETTERS_MAX := 14
const LINES_MAX := 2


func _ads() -> GDScript:
	return load(ADS) as GDScript


## Whether `holo` shows `text` - a Label3D's or a TextMesh's (the brand under the product is a
## TextMesh, as the glasses' name).
static func _shows(holo: Node, text: String) -> bool:
	for node in holo.find_children("*", "", true, false):
		var said := ""
		if node is Label3D:
			said = (node as Label3D).text
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh is TextMesh:
			said = ((node as MeshInstance3D).mesh as TextMesh).text
		if said.to_upper() == text.to_upper():
			return true
	return false


static func _letters(line: String) -> int:
	var count := 0
	for c in line:
		if c.to_upper() != c.to_lower():
			count += 1
	return count


## The six ads, the author's five brands among them; every slogan two lines of 14 letters at most,
## each with a gesture.
func test_six_ads_their_slogans_and_gestures() -> bool:
	if not awaits_text(MARK, "rules 8як.12: the holograms' ads (game-developer-3's HoloAds)"):
		return true
	var ids: Array = _ads().call(&"ids")
	check(ids.size() == 6, "§8як.12 six ads: %s" % [ids])
	check(ids.has("horizon"), "§8як.12 «Горизонт» among them: %s" % [ids])
	var brands: Array[String] = []
	for id: Variant in ids:
		var ad: Dictionary = _ads().call(&"of", String(id))
		var brand := ui_text(StringName(ad.get("brand", ""))) if ad.has("brand") else ""
		if not brand.is_empty():
			brands.append(brand.to_upper())
		var slogans: Array = _ads().call(&"slogan_keys", String(id))
		var gestures: Array = _ads().call(&"gestures", String(id))
		check(not slogans.is_empty(), "§8як.12 %s has its slogans" % id)
		check(gestures.size() == slogans.size(), "§8як.12 %s: a gesture for each slogan: %d of %d" % [id, gestures.size(), slogans.size()])
		for key: Variant in slogans:
			var text := ui_text(StringName(key))
			var lines := text.split("\n")
			check(not text.is_empty() and lines.size() <= LINES_MAX, "§8як.12 %s: the slogan %s two lines at most: «%s»" % [id, key, text])
			for line in lines:
				check(_letters(line) <= LETTERS_MAX, "§8як.12 %s: a slogan's line 14 letters at most: «%s» (%d)" % [id, line, _letters(line)])
	for brand in BRANDS:
		check(brands.any(func(b: String) -> bool: return b.contains(brand)), "§8як.12 the author's ad «%s» there: %s" % [brand, brands])
	return true


## Two holograms in one room - two ads; each shows its brand. Every room of tier 1's pool, plain and
## mirrored, three seeds.
func test_two_holograms_of_a_room_two_ads() -> bool:
	if not awaits_text(MARK, "rules 8як.12: two holograms of a room (HoloAds.pick)"):
		return true
	await start_main(27121)
	var rooms_with_two := 0
	var seen_ads := {}
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.tier_pool(path, 1):
			for variant: Array in [[false, 1], [false, 2], [false, 3], [true, 4], [true, 5], [true, 6]]:
				# The room's seed as a run gives it (the director's dress_seed; 0 built bare - one ad everywhere).
				var layout := RoomTemplates.make(id, bool(variant[0]), null, int(variant[1]))
				layout.dress_seed = hash([id, int(variant[1]), "qa_holo27"])
				arena.build(layout)
				await physics_frames(2)
				var holograms: Array[Node] = []
				for node in arena.find_children("*", "", true, false):
					if node is Hologram:
						holograms.append(node)
				var ads: Array[String] = []
				for holo in holograms:
					var ad := String(holo.get(&"ad_id"))
					ads.append(ad)
					seen_ads[ad] = true
					# Its brand shown (a label under the product).
					var brand := ui_text(StringName((_ads().call(&"of", ad) as Dictionary).get("brand", "")))
					if not brand.is_empty():
						check(_shows(holo, brand), "§8як.12 %s: the hologram of «%s» shows its brand" % [id, brand])
				if holograms.size() >= 2:
					rooms_with_two += 1
					var unique := {}
					for ad in ads:
						unique[ad] = true
					check(unique.size() == ads.size(), "§8як.12 %s%s seed %d: two holograms - two ads: %s" % [id, " mirrored" if variant[0] else "", variant[1], ads])
	check(seen_ads.size() >= 3, "§8як.12 the rooms' holograms take different ads by the seed: %s" % [seen_ads.keys()])
	if rooms_with_two == 0:
		pending("§8як.12 no room of tier 1 with two holograms on these seeds - the «two ads» part unseen")
	await finish()
	return true


## §8як.12 after 1a01a76 (the author): the product x1.4; in the product's phase the slogan goes out for
## 3-4 s - but «Горизонт»'s (its glasses the product, its slogan stays). game-developer-3's names: the
## product's Product/Tilt, the hologram's `phase` and phase_shows_slogan(), its `slogan`. Read without
## the class's new names in this file (PENDING till they are in the code).
const PRODUCT_PHASE := "slogan.visible = phase_shows_slogan()"
const PRODUCT_SCALE := 1.4
## The slogan dark while the product is seen: the product's phase (3-4 s, as it was) and its ripple
## (0.5 s) - 3.5-4.5 s (the lead's rule after 1a01a76).
const SLOGAN_OFF := Vector2(3.5, 4.5)


func test_the_product_bigger_and_the_slogan_out_while_it_shows() -> bool:
	if not awaits_text(PRODUCT_PHASE, "§8як.12 (1a01a76): the product x1.4, the slogan out in its phase (game-developer-3)"):
		return true
	await start_main(27122, {&"holo/chance": 1.0})
	# Holograms of «Горизонт» and of another ad, in rooms of tier 1 by their seeds.
	var watched: Dictionary[String, bool] = {}
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.tier_pool(path, 1):
			if watched.has("horizon") and watched.size() >= 2:
				break
			for room_seed in 4:
				var layout := RoomTemplates.make(id, false, null, room_seed)
				layout.dress_seed = hash([id, room_seed, "qa_holo27_phase"])
				arena.build(layout)
				await physics_frames(2)
				var holograms: Array[Node] = []
				for node in arena.find_children("*", "", true, false):
					if node is Hologram and not node.is_queued_for_deletion():
						holograms.append(node)
				var fresh := holograms.filter(func(holo: Node) -> bool: return not watched.has(_kind(holo)))
				if fresh.is_empty():
					continue
				await _watch(id, holograms, watched)
				break
	check(watched.has("horizon"), "control: «Горизонт»'s hologram watched: %s" % [watched.keys()])
	check(watched.has("other"), "control: another ad's hologram watched: %s" % [watched.keys()])
	await finish()
	return true


static func _kind(holo: Node) -> String:
	return "horizon" if String(holo.get(&"ad_id")) == "horizon" else "other"


## Each of `holograms` for 20 s: its product x1.4; its slogan seen as phase_shows_slogan() says, out
## only in the product's phases (GLASSES, RIPPLE_IN) and for 3-4 s - never for «Горизонт».
func _watch(room: StringName, holograms: Array[Node], watched: Dictionary[String, bool]) -> void:
	var phases: Dictionary = (Hologram as Script).get_script_constant_map().get("Phase", {})
	var product_phases: Array[int] = [int(phases.get("GLASSES", -1)), int(phases.get("RIPPLE_IN", -1))]
	var runs: Dictionary[Node, Array] = {}
	var off_since: Dictionary[Node, float] = {}
	var wrong: Dictionary[Node, String] = {}
	for holo in holograms:
		runs[holo] = []
		# The product's node is the hologram's `glasses` (Projection/Product), its Tilt scaled; «Горизонт»'s
		# product is its glasses as they were (no x1.4 - game-developer-3).
		if _kind(holo) == "horizon":
			continue
		var product := holo.get(&"glasses") as Node3D
		var tilt := product.get_node_or_null(^"Tilt") as Node3D if product != null else holo.get_node_or_null(^"Projection/Product/Tilt") as Node3D
		check(tilt != null and tilt.scale.is_equal_approx(Vector3.ONE * PRODUCT_SCALE), "§8як.12 %s «%s»: the product x1.4: %s" % [room, holo.get(&"ad_id"), str(tilt.scale) if tilt != null else "no product's Tilt"])
	var until := clock.now + 20.0
	while clock.now < until:
		await physics_frames(1)
		for holo in holograms:
			if not is_instance_valid(holo) or wrong.has(holo):
				continue
			var slogan := holo.get(&"slogan") as Node3D
			var says := bool(holo.call(&"phase_shows_slogan"))
			var phase := int(holo.get(&"phase"))
			var seen := slogan != null and slogan.visible
			if seen != says:
				wrong[holo] = "the slogan %s while phase_shows_slogan() is %s (phase %d)" % ["seen" if seen else "out", says, phase]
			elif not seen and (_kind(holo) == "horizon" or not product_phases.has(phase)):
				wrong[holo] = "the slogan out in phase %d (%s)" % [phase, holo.get(&"ad_id")]
			if not seen and not off_since.has(holo):
				off_since[holo] = clock.now
			elif seen and off_since.has(holo):
				(runs[holo] as Array).append(clock.now - float(off_since[holo]))
				off_since.erase(holo)
	for holo in holograms:
		if not is_instance_valid(holo):
			continue
		var label := "%s «%s»" % [room, holo.get(&"ad_id")]
		check(not wrong.has(holo), "§8як.12 %s: %s" % [label, wrong.get(holo, "")])
		var outs: Array = runs[holo]
		if _kind(holo) == "horizon":
			check(outs.is_empty() and not off_since.has(holo), "§8як.12 %s: «Горизонт»'s slogan stays: out %s" % [label, outs])
		else:
			check(not outs.is_empty(), "§8як.12 %s: the slogan goes out in the product's phase (20 s watched)" % label)
			for out: float in outs:
				check(out >= SLOGAN_OFF.x - 0.1 and out <= SLOGAN_OFF.y + 0.1, "§8як.12 %s: the slogan out while the product shows, 3.5-4.5 s: %.2f s" % [label, out])
		watched[_kind(holo)] = true
