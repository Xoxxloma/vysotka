## Task 27 (the author's five new ads; the scriptwriter's game/text/holo_ads.json,
## 15d257b): the ads an ad hologram (Hologram) may show - «ГОРИЗОНТ» on its own
## keys (Hologram.SLOGANS, Hologram.BRAND: its VR glasses) and the json's, each
## its brand's key, its product's shape and its slogans' keys with the
## presenter's gesture for each (wave / present / point / thumbs). A room's
## hologram takes one by its seed, none another hologram of the room shows.
class_name HoloAds
extends RefCounted

const PATH := "res://text/holo_ads.json"
const HORIZON := "horizon"
const GLASSES := "glasses"
## The json's gesture -> the presenter's clip (Hologram.GESTURE_CLIPS' names).
const GESTURES: Dictionary[String, StringName] = {
	"wave": &"wave", "present": &"present_two_hands", "point": &"point", "thumbs": &"thumbs_up",
}

## Task 105.2 (the author: «пару голограмм для рекламы - сейчас у нас там только одна
## модель»): the presenters, one by a hologram's seed (figure_of) - Exo Red
## (Hologram.FIGURE_SCENE) and the two ad hosts (assets/characters/holo_people: a woman,
## a salesman; Meshy's rig with Mixamo's names), all on Exo Red's four gestures.
const FIGURES: Array[String] = [
	"res://art/characters/holo_ad/exo_red.fbx",
	"res://art/characters/holo_people/ad_host_woman/fixed.glb",
	"res://art/characters/holo_people/ad_host_man/fixed.glb",
]

static var _ads: Array[Dictionary] = []


## The presenter of a hologram of `seed`: one of FIGURES there are.
static func figure_of(seed: int) -> String:
	var there: Array[String] = []
	for path in FIGURES:
		if ResourceLoader.exists(path):
			there.append(path)
	if there.is_empty():
		return FIGURES[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"holo_figure"])
	return there[rng.randi_range(0, there.size() - 1)]


## Every ad, «ГОРИЗОНТ» first.
static func all() -> Array[Dictionary]:
	if not _ads.is_empty():
		return _ads
	var horizon := {"id": HORIZON, "brand": String(Hologram.BRAND), "product": GLASSES, "slogans": []}
	for key in Hologram.SLOGANS:
		(horizon["slogans"] as Array).append({"text": String(key), "gesture": ""})
	_ads.append(horizon)
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return _ads
	var data: Variant = JSON.parse_string(file.get_as_text())
	if data is not Dictionary:
		push_warning("holo ads: %s is no object" % PATH)
		return _ads
	for ad: Variant in (data as Dictionary).get("ads", []):
		if ad is Dictionary and (ad as Dictionary).has("id") and (ad as Dictionary).get("slogans", []) is Array and not ((ad as Dictionary)["slogans"] as Array).is_empty():
			_ads.append(ad)
	return _ads


## The ad `id` («ГОРИЗОНТ» for one there is not).
static func of(id: String) -> Dictionary:
	for ad in all():
		if String(ad["id"]) == id:
			return ad
	return all()[0]


static func ids() -> Array[String]:
	var out: Array[String] = []
	for ad in all():
		out.append(String(ad["id"]))
	return out


## Its slogans' keys, in order.
static func slogan_keys(id: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for slogan: Variant in of(id)["slogans"]:
		out.append(StringName((slogan as Dictionary).get("text", "")))
	return out


## The presenter's clip for each of its slogans (&"" none: any of his).
static func gestures(id: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for slogan: Variant in of(id)["slogans"]:
		out.append(GESTURES.get(String((slogan as Dictionary).get("gesture", "")), &""))
	return out


## Every ad's every slogan's words (Hologram narrows them all alike).
static func all_slogans() -> Array[String]:
	var out: Array[String] = []
	for ad in all():
		for key in slogan_keys(String(ad["id"])):
			out.append(Strings.of(key))
	return out


## The ad for a hologram of `seed`: one by the seed, the next none of `taken`
## shows when there is one (the room's others).
static func pick(seed: int, taken: Array[String]) -> String:
	var every := ids()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"holo_ad"])
	var at := rng.randi_range(0, every.size() - 1)
	for i in every.size():
		var id := every[(at + i) % every.size()]
		if not taken.has(id):
			return id
	return every[at]


## The ads the holograms under `look` show.
static func taken_in(look: Node) -> Array[String]:
	var out: Array[String] = []
	if look == null:
		return out
	for node in look.find_children("*", "Node3D", true, false):
		if node is Hologram:
			out.append((node as Hologram).ad_id)
	return out
