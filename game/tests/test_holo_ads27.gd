## The ad holograms (HoloAds): one of six ads by the room's seed, none repeated in a room; its slogans,
## the presenter's gesture its slogan asks for, its product turning with its brand under it; every ad's
## slogans narrowed alike within the hologram's width.
extends TestCase

const PRODUCTS: Array[String] = ["glasses", "amulet_chip", "pillow_plug", "plate_plug", "volume_knob", "sun_waves"]


func test_six_ads_their_keys_in_the_table() -> bool:
	var ads := HoloAds.all()
	check_eq(ads.size(), 6, "six ads")
	check_eq(String(ads[0]["id"]), HoloAds.HORIZON, "«ГОРИЗОНТ» first")
	for ad in ads:
		var id := String(ad["id"])
		check(PRODUCTS.has(String(ad["product"])), "%s: a product of ours: %s" % [id, ad["product"]])
		check(Strings.of(StringName(ad["brand"])) != String(ad["brand"]), "%s: its brand in the table" % id)
		var keys := HoloAds.slogan_keys(id)
		check(keys.size() >= 1, "%s: slogans" % id)
		for key in keys:
			var words := Strings.of(key)
			check(words != String(key), "%s: %s in the table" % [id, key])
			for line in words.split("\n"):
				check(line.length() <= 15, "%s: a line of 15 signs at most: «%s»" % [id, line])
	return true


## The numbers of an ad's slogans a round opens with (§8д.15) and of those that end it: the news and the price.
const OPENERS: Dictionary[String, Array] = {
	"obereg": [3, 4], "head": [4, 5], "signal": [2, 5], "quiet": [2, 4], "sea": [2, 4], "horizon": [4, 5],
}
const ENDERS: Dictionary[String, Array] = {
	"obereg": [1, 6], "head": [6], "signal": [1, 6], "quiet": [1, 6], "sea": [1, 6], "horizon": [1, 6],
}


## The words of the slogans `numbers` of the ad `id`, as its hologram shows them.
static func _words_of(id: String, numbers: Array) -> Array[String]:
	var keys := HoloAds.slogan_keys(id)
	var out: Array[String] = []
	for number: int in numbers:
		out.append(Strings.world(keys[number - 1]))
	return out


func test_a_hologram_opens_with_a_funny_line_both_by_the_seed() -> bool:
	for id: String in OPENERS:
		var openers := _words_of(id, OPENERS[id])
		var seen: Dictionary[String, bool] = {}
		for number: int in 12:
			var holo := Hologram.new()
			holo.seed = number
			holo.ad_id = id
			add_node(holo)
			seen[holo.slogan_text()] = true
			check(openers.has(holo.slogan_text()), "§8д.15 %s, seed %d: opens with one of %s: «%s»" % [id, number, openers, holo.slogan_text()])
			holo.free()
		check_eq(seen.size(), openers.size(), "§8д.15 %s: each of its openers on some seed" % id)
	return true


## Two rounds of its slogans as it shows them one after another: each once a round, an opener first, the news and the
## price last.
func test_a_round_shows_each_slogan_once_the_news_and_the_price_last() -> bool:
	for id: String in ["obereg", "horizon"]:
		var holo := Hologram.new()
		holo.seed = 4
		holo.ad_id = id
		holo.level_override = 0
		add_node(holo)
		var count := HoloAds.slogan_keys(id).size()
		var shown: Array[String] = [holo.slogan_text()]
		for i: int in 130 * Engine.physics_ticks_per_second:
			if shown.size() >= count * 2:
				break
			await physics_frames(1)
			if holo.slogan_text() != shown.back():
				shown.append(holo.slogan_text())
		check_eq(shown.size(), count * 2, "control: %s: two rounds seen" % id)
		for start: int in [0, count]:
			var lap := shown.slice(start, start + count)
			var once: Dictionary[String, bool] = {}
			for text: String in lap:
				once[text] = true
			check_eq(once.size(), count, "§8д.15 %s: each once a round: %s" % [id, lap])
			check(_words_of(id, OPENERS[id]).has(lap[0]), "§8д.15 %s: the round opens with a funny one: «%s»" % [id, lap[0]])
			var enders := _words_of(id, ENDERS[id])
			for text: String in lap.slice(count - enders.size()):
				check(enders.has(text), "§8д.15 %s: the round ends with the news and the price: «%s»" % [id, text])
		holo.queue_free()
	return true


## A round of every ad: each line stays on screen for a presenter's phase at least; «Горизонт», whose slogan never goes
## out, has every other line over the product's phase and its ripple.
func test_no_line_only_flashes_before_the_product() -> bool:
	for id: String in HoloAds.ids():
		var holo := Hologram.new()
		holo.seed = 4
		holo.ad_id = id
		holo.level_override = 0
		add_node(holo)
		var least := Hologram.PRESENTER_SEC.x
		if id == HoloAds.HORIZON:
			least = Hologram.GLASSES_SEC.x + Hologram.RIPPLE_SEC
		var count := HoloAds.slogan_keys(id).size()
		var stays: Dictionary[String, float] = {}
		var line := holo.slogan_text()
		var seen := 0.0
		for i: int in 80 * Engine.physics_ticks_per_second:
			if stays.size() >= count:
				break
			await physics_frames(1)
			if holo.slogan_text() != line:
				stays[line] = seen
				line = holo.slogan_text()
				seen = 0.0
			if holo.slogan.is_visible_in_tree():
				seen += 1.0 / Engine.physics_ticks_per_second
		check_eq(stays.size(), count, "§8д.15 %s: every line of the round shown" % id)
		for text: String in stays:
			check(stays[text] >= least - 0.05, "§8д.15 %s: «%s» on screen %.2f s, %.1f at least" % [id, text, stays[text], least])
		holo.queue_free()
	return true


func test_a_pick_by_the_seed_none_the_room_shows() -> bool:
	check_eq(HoloAds.pick(1234, []), HoloAds.pick(1234, []), "the same seed, the same ad")
	var seen := {}
	for seed in 60:
		seen[HoloAds.pick(seed, [])] = true
	check_eq(seen.size(), 6, "every ad comes up on some seed: %s" % [seen.keys()])
	var first := HoloAds.pick(77, [])
	check(HoloAds.pick(77, [first]) != first, "a room's other hologram shows another")
	# Two holograms under one room's look.
	var look := Node3D.new()
	add_node(look)
	var one := Hologram.new()
	one.seed = 77
	one.ad_id = HoloAds.pick(one.seed, HoloAds.taken_in(look))
	look.add_child(one)
	var two := Hologram.new()
	two.seed = 77
	two.ad_id = HoloAds.pick(two.seed, HoloAds.taken_in(look))
	look.add_child(two)
	check(one.ad_id != two.ad_id, "two of one room differ: %s, %s" % [one.ad_id, two.ad_id])
	return true


func test_a_hologram_shows_its_ad() -> bool:
	for id in HoloAds.ids():
		var holo := Hologram.new()
		holo.seed = 5
		holo.ad_id = id
		add_node(holo)
		await frames(1)
		check_eq(holo.get(&"_slogans"), HoloAds.slogan_keys(id), "%s: its slogans" % id)
		var product := holo.glasses
		check(product != null and product.find_children("*", "MeshInstance3D", true, false).size() >= 2, "%s: its product built" % id)
		if id != HoloAds.HORIZON:
			var name := product.find_child("Name", true, false) as MeshInstance3D
			check(name != null and (name.mesh as TextMesh).text == Strings.of(StringName(HoloAds.of(id)["brand"])), "%s: its brand under it" % id)
			# x1.4 in the slogan's place, its foot on the slogan's foot as the camera sees them; the slogan
			# out while it shows.
			var tilt := product.get_node_or_null(^"Tilt") as Node3D
			check(tilt != null and tilt.scale.is_equal_approx(Vector3.ONE * 1.4) and is_equal_approx(Hologram.PRODUCT_SCALE, 1.4), "%s: its product x1.4" % id)
			check(absf(holo.product_foot_offset()) < 0.01, "%s: its product's foot on the slogan's foot: %.3f m" % [id, holo.product_foot_offset()])
		for phase: Hologram.Phase in [Hologram.Phase.PRESENTER, Hologram.Phase.RIPPLE_OUT, Hologram.Phase.GLASSES, Hologram.Phase.RIPPLE_IN]:
			holo.call(&"_enter", phase, false)
			var out := id != HoloAds.HORIZON and (phase == Hologram.Phase.GLASSES or phase == Hologram.Phase.RIPPLE_IN)
			check(holo.slogan.visible == (not out) and holo.phase_shows_slogan() == (not out), "%s, phase %d: the slogan %s" % [id, phase, "out (the product in its place)" if out else "shown"])
		holo.queue_free()
	return true


## The presenter's gesture the one its slogan asks for (when his clips are there).
## Its lit lens on the projector's front, low - never in the slogan's lower line from the camera.
func test_the_lens_on_the_projector_s_front() -> bool:
	var holo := Hologram.new()
	add_node(holo)
	await frames(1)
	var lens := holo.get_node_or_null(^"Lens") as Node3D
	check(lens != null, "control: the lens")
	if lens == null:
		return true
	check(lens.position.y <= Hologram.PROJECTOR_HEIGHT * 0.7, "under the projector's top: %.2f m (the projector %.2f)" % [lens.position.y, Hologram.PROJECTOR_HEIGHT])
	check(lens.position.z > 0.05, "on its front, to the camera: z %.2f" % lens.position.z)
	check(lens.global_basis.y.dot(Vector3.BACK) > 0.9, "facing the camera (+Z)")
	return true


func test_the_gesture_its_slogan_asks_for() -> bool:
	var holo := Hologram.new()
	holo.seed = 9
	holo.ad_id = "obereg"
	add_node(holo)
	await frames(2)
	var names: Array = holo.get(&"_gesture_names")
	if names.size() < 2:
		check(true, "no presenter's clips here: nothing to tell")
		return true
	var gestures := HoloAds.gestures("obereg")
	for i in gestures.size():
		if gestures[i] == &"" or not names.has(gestures[i]):
			continue
		holo.set(&"_slogan_at", i)
		holo.call(&"_next_gesture", false)
		check_eq(String(holo.animation_player.current_animation), "%s/%s" % [Hologram.GESTURE_LIBRARY, gestures[i]], "slogan %d: «%s»" % [i, gestures[i]])
	return true


## Every ad's slogans narrowed alike so the widest stands within the width.
func test_every_slogan_within_the_width() -> bool:
	var narrow := Hologram.slogan_narrow()
	var widest := ""
	var widest_x := 0.0
	for words in HoloAds.all_slogans():
		var mesh := Hologram.slogan_mesh(words)
		var x := mesh.get_aabb().size.x * narrow
		check(x <= Hologram.WIDTH + 0.01, "«%s» within %.1f m: %.2f" % [words.replace("\n", " / "), Hologram.WIDTH, x])
		if x > widest_x:
			widest_x = x
			widest = words
	var second := 0.0
	for words in HoloAds.all_slogans():
		if words != widest:
			second = maxf(second, Hologram.slogan_mesh(words).get_aabb().size.x)
	print("HOLO_ADS narrow %.3f, the widest «%s» %.2f m; without it the narrow would be %.3f" % [narrow, widest.replace("\n", " / "), widest_x, minf(1.0, Hologram.WIDTH / maxf(second, 0.001))])
	return true
