## Rules §8м: the armour's grey bar over the health (§8м.2), «Перестановка» (§8м.3: the swap, the
## circle's keys, the rest room's choice of two), «Шлейф» (§8м.4: the strip after a dash, its slow
## and immunity). The screens' rows are test_perk_shop's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const MODAL_HOLD := preload("res://core/modal_hold.gd")
const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")


func cleanup() -> void:
	super.cleanup()
	tree.paused = false


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


## A run's six places (§8яяг.2, «Импульс» apart from them): «Воронка» in 1, «Стриж» in 2, «Помеха» in 4, the rest empty.
func _drum() -> Drum:
	var drum := Drum.new()
	drum.setup_augments()
	drum.install(0, &"wave_pull")
	drum.install(1, &"lunge")
	drum.install(3, &"stun")
	return drum


# --- §8м.2 the armour ---------------------------------------------------------------

func test_the_armour_bar_over_the_health() -> bool:
	var hud := add_node(GameHud.new()) as GameHud
	await frames(2)
	hud.set_health(100.0, 120.0)
	check(not hud.get_armor_bar().is_visible_in_tree() and hud.get_armor_text().is_empty(), "§8м.2 none bought: no bar")
	Events.armor_changed.emit(17.0, 25.0)
	await frames(2)
	var bar := hud.get_armor_bar()
	var health := hud.get_health_bar()
	check(bar.is_visible_in_tree(), "§8м.2 bought: the bar")
	check_eq(hud.get_armor_text(), "17", "§8м.2 its number")
	var number := hud.find_child("ArmorNumber", true, false) as Label
	check(number != null and number.is_visible_in_tree() and number.text == "17", "§8як.8 the plate says «17» (task 60.5: no «+»): %s" % (number.text if number != null else "none"))
	check_near(bar.value / bar.max_value, 17.0 / 25.0, "the share left")
	check_eq((bar.get_theme_stylebox(&"fill") as StyleBoxFlat).bg_color, HudDial.COLOR_ARMOR, "§8м.2 grey: the mock-up's steel of §8як.8")
	# Rules §8як.8: the steel plates in the dial, outside the health arc's start - the same square, cut off at the
	# numbers' plate: nothing of theirs under the digits.
	check(bar.get_global_rect().position.distance_to(health.get_global_rect().position) < 0.6 and absf(bar.size.x - health.size.x) < 0.6, "§8як.8 the plates on the dial's square, the health arc's")
	check(bar.clip_contents and bar.get_global_rect().end.y <= number.get_global_rect().position.y, "§8як.8 none under the numbers")
	Events.armor_changed.emit(0.0, 25.0)
	await frames(1)
	check(bar.is_visible_in_tree() and hud.get_armor_text() == "0", "spent: the empty bar, «0»")
	Events.armor_changed.emit(0.0, 0.0)
	await frames(1)
	check(not bar.is_visible_in_tree(), "§8м.2 reset (max 0): no bar")
	check(number != null and not number.is_visible_in_tree(), "and no number on the plate")
	return true


# --- §8м.3 «Перестановка» ---------------------------------------------------------------

func test_two_chambers_swapped_and_the_hammer_stays() -> bool:
	var drum := _drum()
	drum.hammer = 1
	check(drum.swap_chambers(1, 3), "two swapped")
	check_eq(drum.module_at(1), &"stun", "«Помеха» in 2 now")
	check_eq(drum.module_at(3), &"lunge", "«Стриж» in 4")
	check_eq(drum.hammer, 1, "§8м.3 the hammer stays: what came under it fires next")
	check(drum.swap_chambers(0, 5), "a module with an empty one")
	check(drum.is_empty_chamber(0) and drum.module_at(5) == &"wave_pull", "«Воронка» in 6, 1 empty")
	check(not drum.swap_chambers(2, 6), "§8м.3 never with one outside the drum")
	check(not drum.swap_chambers(2, 2), "nor with itself")
	# The hammer on an empty chamber goes on to the next loaded one, free.
	drum.hammer = 0
	check_eq(drum.settle_hammer(), 0, "§8м.3 off the empty 1st")
	check_eq(drum.hammer, 1, "onto the next loaded one: 2 («Помеха»)")
	check_eq(drum.settle_hammer(), -1, "on a loaded one it stays")
	return true


func test_the_circle_by_the_keys() -> bool:
	var screen := add_node(ChamberReorderScreen.new()) as ChamberReorderScreen
	await frames(1)
	var drum := _drum()
	var swaps: Array[Vector2i] = []
	var shut := [0]
	var offer := REORDER_OFFER.new(drum, func(a: int, b: int) -> bool:
		swaps.append(Vector2i(a, b))
		return drum.swap_chambers(a, b))
	offer.closed.connect(func() -> void: shut[0] += 1)
	check(screen.show_offer(offer), "§8м.3 the reorder's offer shown")
	check(not screen.show_offer(Offer.new(&"rest")), "another kind of offer not this screen's")
	await frames(1)
	check(screen.is_open() and tree.paused, "§8м.3 open, the game paused")
	check(MODAL_HOLD.holds(tree), "§8л.5 the circle holds the input while up")
	var places := PLACE_KEYS.places(drum)
	var said := screen.get_text()
	check(said.contains("%d · %s" % [places.find(1) + 1, ModuleDb.get_def(&"lunge").short]), "a place's number and what stands in it")
	check(said.contains("%d · %s" % [places.size(), Strings.of(&"CHAMBER_EMPTY")]), "the last place, empty")
	await _key(PLACE_KEYS.of(drum, 1))
	check_eq(screen.picked(), 1, "§8м.3 its number: the first place marked")
	await _key((KEY_1 + places.size()) as Key)
	check_eq(screen.picked(), 1, "a number past the last place: nothing")
	check(not screen.pick(Drum.OWN), "§8яяг.2 the run's own chamber is not picked")
	check(not screen.pick(-1), "nothing outside the drum is picked")
	await _key(KEY_SPACE)
	check(screen.is_open() and screen.picked() == 1, "Space: nothing (the dash by reflex)")
	await _key(PLACE_KEYS.of(drum, 3))
	check_eq(swaps, [Vector2i(1, 3)] as Array[Vector2i], "§8м.3 another's: the two swapped, through the offer")
	check(screen.picked() == -1 and drum.module_at(1) == &"stun", "the mark off, the drum swapped")
	check(screen.get_text().contains("%d · %s" % [places.find(1) + 1, ModuleDb.get_def(&"stun").short]), "the names anew")
	# The cursor: the arrows round the circle; Enter picks.
	await _key(KEY_1)
	check_eq(screen.picked(), places[0], "1 marked")
	await _key(KEY_ESCAPE)
	check(screen.is_open() and screen.picked() == -1, "§8м.3 Esc: the mark off, still open")
	var at := screen.cursor()
	await _key(KEY_LEFT)
	check_eq(screen.cursor(), places[places.find(at) - 1], "← back round the circle")
	await _key(KEY_ENTER)
	check_eq(screen.picked(), screen.cursor(), "Enter: the chamber under the cursor marked")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and shut[0] == 1 and not tree.paused, "§8м.3 Esc with no mark: shut, the game on")
	check(offer.answered(), "its offer closed")
	await physics_frames(3)
	check(not MODAL_HOLD.holds(tree), "§8л.5 the frame after the one it shut on gone, no hold")
	return true


func test_the_rest_rooms_choice_of_two() -> bool:
	var screen := add_node(RestChoiceScreen.new()) as RestChoiceScreen
	await frames(1)
	var chosen: Array[StringName] = []
	var first := REST_OFFER.new()
	first.chosen.connect(func(id: StringName) -> void: chosen.append(id))
	screen.show_offer(first)
	await frames(2)
	check(screen.is_open() and tree.paused, "§8м.3 open, the game paused")
	check(screen.row(REST_OFFER.SWAP).has_focus(), "«Обменять улучшение» first")
	check(screen.row(REST_OFFER.REORDER) != null, "«Переставить пассивные» second")
	await _key(KEY_S)
	check(screen.row(REST_OFFER.REORDER).has_focus(), "S: the second")
	await _key(KEY_ENTER)
	check_eq(chosen, [REST_OFFER.REORDER] as Array[StringName], "Enter: «Переставить пассивные»")
	check(not screen.is_open() and not tree.paused, "shut")
	var shut := [0]
	var second := REST_OFFER.new()
	second.closed.connect(func() -> void: shut[0] += 1)
	screen.show_offer(second)
	await frames(1)
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and shut[0] == 1 and chosen.size() == 1, "Esc: nothing chosen")
	return true


func _circle(overlay: RunOverlay) -> ChamberReorderScreen:
	return overlay.screen(REORDER_OFFER.KIND) as ChamberReorderScreen


## While a screen of the purchases or of the rest is up, nothing under it shows through - the HUD
## (the room's line «Убежище», a shot's caption «КАМОРА ВСКРЫТА»), the talk's panel, the task's
## banner; the talk still on, all back as it shuts.
func test_nothing_seen_through_a_screen() -> bool:
	var overlay := add_node(RunOverlay.new()) as RunOverlay
	await frames(2)
	overlay.talk_panel.open("Инженер", "Принёс лом?", "E — улучшения · лом 380", true)
	overlay.hud.set_basement()
	overlay.hud.shot_caption.show_caption("КАМОРА ВСКРЫТА", &"glitch")
	await frames(1)
	var under: Array[CanvasItem] = [overlay.hud, overlay.talk_panel, overlay.task_banner]
	check(not overlay.is_covered(), "control: no screen up")
	for node in under:
		check_eq(node.modulate.a, 1.0, "control: %s seen" % node.name)
	var opens: Dictionary[String, Callable] = {
		"the shop": func() -> void: (overlay.screen(ALLY_OFFER.KIND) as PerkShopScreen).show_offer(ALLY_OFFER.new({"who": PerkShopScreen.ENGINEER, "title": "Инженер", "scrap": 0, "rows": []})),
		"the circle": func() -> void: _circle(overlay).show_offer(REORDER_OFFER.new(_drum(), func(_a: int, _b: int) -> bool: return false)),
		"the choice of two": func() -> void: overlay.screen(REST_OFFER.KIND).show_offer(REST_OFFER.new()),
		"«Перемена»'s list": func() -> void: overlay.screen(SWAP_OFFER.KIND).show_offer(SWAP_OFFER.new([{"id": &"karepin", "title": "Карепин", "line": "урон", "count": 1}] as Array[Dictionary])),
	}
	var shuts: Dictionary[String, Callable] = {
		"the shop": (overlay.screen(ALLY_OFFER.KIND) as PerkShopScreen).close, "the circle": _circle(overlay).close,
		"the choice of two": (overlay.screen(REST_OFFER.KIND) as RestChoiceScreen).close,
		"«Перемена»'s list": (overlay.screen(SWAP_OFFER.KIND) as UpgradeSwapScreen).close,
	}
	for what: String in opens:
		opens[what].call()
		await frames(2)
		check(overlay.is_covered(), "%s covers what is under it" % what)
		for node in under:
			check_eq(node.modulate.a, 0.0, "%s: %s not seen through it" % [what, node.name])
		check(overlay.talk_panel.is_shown(), "%s: the talk still on under it" % what)
		shuts[what].call()
		await frames(2)
		check(not overlay.is_covered(), "%s shut" % what)
		for node in under:
			check_eq(node.modulate.a, 1.0, "%s shut: %s seen again" % [what, node.name])
	return true


func test_the_hints_words() -> bool:
	check_eq(Settings.hint(Strings.of(RunOverlay.REORDER_HINT), false), "E — переставить пассивные", "§8м.3 the hint (§8н.13 from the table)")
	check_eq(Settings.hint(Strings.of(RunOverlay.REORDER_HINT), true), "Y — переставить пассивные", "a gamepad's")
	var both := Settings.hint(Strings.of(RunOverlay.REST_BOTH_HINT), false)
	check(both.contains("обменять улучшение") and both.contains("переставить пассивные"), "both: both named")
	return true


# --- §8м.4 «Шлейф» ---------------------------------------------------------------------

func _buy_trail() -> void:
	MetaPerks.open_tier(2)
	MetaPerks.add_scrap(1000)
	MetaPerks.buy(&"trail")


## A floor for the hero and the dummies to stand on.
func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)


func _dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	add_node(dummy)
	dummy.global_position = at
	return dummy


func test_a_dash_leaves_a_strip_that_slows() -> bool:
	_buy_trail()
	check(MetaTrail.acting(), "§8м.4 bought: acting")
	_floor()
	var trail := add_node(MetaTrail.new()) as MetaTrail
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.global_position = Vector3.ZERO
	trail.setup(player)
	var near := _dummy(Vector3(1.75, 0.0, 0.9))
	var far := _dummy(Vector3(1.75, 0.0, 3.0))
	await physics_frames(3)
	check(player.dash_toward(Vector3.RIGHT), "a dash")
	await physics_frames(2)
	check_eq(trail.strips().size(), 1, "§8м.4 its strip on the floor at once")
	await physics_frames(20)
	var strip: MetaTrail.Strip = trail.strips()[0]
	check(not strip.growing, "laid at the dash's end")
	check_near(strip.width, MetaPerks.tuned(&"meta/trail/width"), "§8м.4 meta/trail/width wide")
	check(strip.to.x - strip.from.x > 3.0, "§8м.4 along the dash's way: %s -> %s" % [strip.from, strip.to])
	check_eq(Color(strip.material_override.albedo_color, 1.0), Palette.HERO, "§8м.4 teal: the hero's trace")
	check(near.is_slowed() and is_equal_approx(near.pace() * WorldTime.of(near), MetaPerks.tuned(&"meta/trail/slow")), "§8м.4 one touching it (its body's edge) walks slower")
	check(not far.is_slowed(), "one off it not")
	var sec := MetaPerks.tuned(&"meta/trail/sec")
	var immune := MetaPerks.tuned(&"meta/trail/immune")
	var free := trail.free_in(near)
	check(free > sec and free <= sec + immune, "§8м.4 no new strip till its slow and %s s after: %.2f s" % [immune, free])
	# A touch does not renew it: half a second on the strip, the slow half a second shorter.
	await seconds(0.5)
	check(not trail.strips().is_empty(), "still alive (meta/trail/life)")
	check_near(trail.free_in(near), free - 0.5, "§8м.4 the touch renews nothing", 0.06)
	await seconds(MetaPerks.tuned(&"meta/trail/life"))
	check(trail.strips().is_empty(), "§8м.4 gone after meta/trail/life")
	# After the slow, a new strip within the immunity takes him not.
	for i in 120:
		if not near.is_slowed():
			break
		await physics_frames(1)
	check(not near.is_slowed(), "the slow over")
	check(trail.free_in(near) > 1.0, "the immunity on: %.2f s left" % trail.free_in(near))
	player.global_position = Vector3.ZERO
	await physics_frames(2)
	check(player.dash_toward(Vector3.RIGHT), "another dash over him")
	await physics_frames(20)
	check(not near.is_slowed(), "§8м.4 in the %s s after the slow no strip takes him" % immune)
	return true


func test_an_elite_slowed_and_no_strip_without_the_purchase() -> bool:
	_floor()
	var trail := add_node(MetaTrail.new()) as MetaTrail
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	trail.setup(player)
	var elite := _dummy(Vector3(1.75, 0.0, 0.5))
	await physics_frames(3)
	elite.is_elite = true
	check(not MetaTrail.acting(), "control: not bought")
	check(player.dash_toward(Vector3.RIGHT), "a dash")
	await physics_frames(20)
	check(trail.strips().is_empty(), "§8м.4 not bought: no strip")
	_buy_trail()
	await physics_frames(70)
	check(player.dash_toward(Vector3.LEFT), "a dash, bought")
	await physics_frames(20)
	check_eq(trail.strips().size(), 1, "bought: a strip")
	check(elite.is_slowed(), "§8м.4 the elite on it slowed as anyone")
	Events.tier_room_started.emit(Contracts.room())
	await physics_frames(1)
	check(trail.strips().is_empty(), "a new room: no strips")
	return true
