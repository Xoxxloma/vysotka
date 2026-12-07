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
