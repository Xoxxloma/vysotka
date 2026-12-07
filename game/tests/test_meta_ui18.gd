## Rules §8м (task 18, D-055), game-developer2's parts: the armour's grey bar
## right over the health (§8м.2, GameHud on Events.armor_changed), «Перестановка»
## (§8м.3: Drum.swap_chambers, the hammer settled, the circle's keys, the rest
## room's choice of two), «Шлейф» (§8м.4: MetaTrail's strip after a real dash,
## the slow, not renewed, the immunity after it, no boss or elite slowed). The
## screens' 17 and 9 rows are test_perk_shop's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")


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


## The loop's drum: «Импульс» in 1, «Стриж» in 2, «Помеха» in 4, the rest empty,
## the cursed one 7th.
func _drum() -> Drum:
	var drum := Drum.new()
	drum.setup_augments(DrumPresets.REWARDS_CHAMBERS)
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
	check(number != null and number.is_visible_in_tree() and number.text == "+17", "§8як.8 the plate says «+17»: %s" % (number.text if number != null else "none"))
	check_near(bar.value / bar.max_value, 17.0 / 25.0, "the share left")
	check_eq((bar.get_theme_stylebox(&"fill") as StyleBoxFlat).bg_color, HudDial.COLOR_ARMOR, "§8м.2 grey: the mock-up's steel of §8як.8")
	# Rules §8як.8: the steel plates in the dial, outside the health arc's start - the same square.
	check(bar.get_global_rect().position.distance_to(health.get_global_rect().position) < 0.6 and bar.get_global_rect().size.distance_to(health.get_global_rect().size) < 0.6,
		"§8як.8 the plates on the dial's square, the health arc's")
	Events.armor_changed.emit(0.0, 25.0)
	await frames(1)
	check(bar.is_visible_in_tree() and hud.get_armor_text() == "0", "spent: the empty bar, «0»")
	Events.armor_changed.emit(0.0, 0.0)
	await frames(1)
	check(not bar.is_visible_in_tree(), "§8м.2 reset (max 0): no bar")
	check(number != null and not number.is_visible_in_tree(), "and no number on the plate")
	return true


# --- §8м.3 «Перестановка» ---------------------------------------------------------------

func test_two_chambers_swapped_the_cursed_one_and_the_hammer_stay() -> bool:
	var drum := _drum()
	drum.hammer = 1
	check(not drum.can_reorder(drum.black_chamber()), "§8м.3 the cursed chamber is not moved")
	check(drum.can_reorder(0) and drum.can_reorder(5), "the six others are")
	check(drum.swap_chambers(1, 3), "two swapped")
	check_eq(drum.module_at(1), &"stun", "«Помеха» in 2 now")
	check_eq(drum.module_at(3), &"lunge", "«Стриж» in 4")
	check_eq(drum.hammer, 1, "§8м.3 the hammer stays: what came under it fires next")
	check(drum.swap_chambers(0, 5), "a module with an empty one")
	check(drum.is_empty_chamber(0) and drum.module_at(5) == &"wave", "«Импульс» in 6, 1 empty")
	check(not drum.swap_chambers(2, 6), "§8м.3 never with the cursed one")
	check(not drum.swap_chambers(2, 2), "nor with itself")
	check_eq(drum.black_chamber(), 6, "the cursed one where it was")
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
	screen.closed.connect(func() -> void: shut[0] += 1)
	screen.open(drum, func(a: int, b: int) -> bool:
		swaps.append(Vector2i(a, b))
		return drum.swap_chambers(a, b))
	await frames(1)
	check(screen.is_open() and tree.paused, "§8м.3 open, the game paused")
	check_eq(screen.name_of(1), "2 · %s" % ModuleDb.get_def(&"lunge").short, "a chamber's number and name")
	check_eq(screen.name_of(6), "7 · запечатана", "the cursed one (sealed in this drum)")
	await _key(KEY_2)
	check_eq(screen.picked(), 1, "§8м.3 2: the first chamber marked")
	await _key(KEY_7)
	check_eq(screen.picked(), 1, "§8м.3 7 (the cursed): nothing")
	check(not screen.pick(6), "the cursed one is not picked")
	await _key(KEY_SPACE)
	check(screen.is_open() and screen.picked() == 1, "Space: nothing (the dash by reflex)")
	await _key(KEY_4)
	check_eq(swaps, [Vector2i(1, 3)] as Array[Vector2i], "§8м.3 4: the two swapped, through the owner")
	check(screen.picked() == -1 and drum.module_at(1) == &"stun", "the mark off, the drum swapped")
	check(screen.get_text().contains("2 · %s" % ModuleDb.get_def(&"stun").short), "the names anew")
	# The cursor: the arrows round the circle over the cursed one; Enter picks.
	await _key(KEY_1)
	check_eq(screen.picked(), 0, "1 marked")
	await _key(KEY_ESCAPE)
	check(screen.is_open() and screen.picked() == -1, "§8м.3 Esc: the mark off, still open")
	var at := screen.cursor()
	await _key(KEY_LEFT)
	check_eq(screen.cursor(), 5 if at == 0 else at - 1, "← back round the circle, over the cursed 7th")
	await _key(KEY_ENTER)
	check_eq(screen.picked(), screen.cursor(), "Enter: the chamber under the cursor marked")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and shut[0] == 1 and not tree.paused, "§8м.3 Esc with no mark: shut, the game on")
	return true


func test_the_rest_rooms_choice_of_two() -> bool:
	var screen := add_node(RestChoiceScreen.new()) as RestChoiceScreen
	await frames(1)
	var chosen: Array[StringName] = []
	screen.chosen.connect(func(id: StringName) -> void: chosen.append(id))
	screen.open()
	await frames(2)
	check(screen.is_open() and tree.paused, "§8м.3 open, the game paused")
	check(screen.row(RestChoiceScreen.SWAP).has_focus(), "«Обменять улучшение» first")
	check(screen.row(RestChoiceScreen.REORDER) != null, "«Переставить каморы» second")
	await _key(KEY_S)
	check(screen.row(RestChoiceScreen.REORDER).has_focus(), "S: the second")
	await _key(KEY_ENTER)
	check_eq(chosen, [RestChoiceScreen.REORDER] as Array[StringName], "Enter: «Переставить каморы»")
	check(not screen.is_open() and not tree.paused, "shut")
	var shut := [0]
	screen.closed.connect(func() -> void: shut[0] += 1)
	screen.open()
	await frames(1)
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and shut[0] == 1 and chosen.size() == 1, "Esc: nothing chosen")
	return true


## The lead (task 18, by the frames): while a screen of the purchases or of the
## rest is up, what lies under it is not seen through it - the HUD (the room's
## line «Убежище», a shot's caption «КАМОРА ВСКРЫТА»), the talk's panel, the
## task's banner; the talk still on, all back as it shuts.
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
		"the shop": func() -> void: overlay.perk_shop.open({"who": PerkShopScreen.ENGINEER, "title": "Инженер", "scrap": 0, "rows": []}),
		"the circle": func() -> void: overlay.reorder.open(_drum(), func(_a: int, _b: int) -> bool: return false),
		"the choice of two": func() -> void: overlay.rest_choice.open(),
		"«Перемена»'s list": func() -> void: overlay.swap_screen.open([{"id": &"karepin", "title": "Карепин", "line": "урон", "count": 1}] as Array[Dictionary]),
	}
	var shuts: Dictionary[String, Callable] = {
		"the shop": overlay.perk_shop.close, "the circle": overlay.reorder.close,
		"the choice of two": overlay.rest_choice.close, "«Перемена»'s list": overlay.swap_screen.close,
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
	check_eq(Strings.hint(RunOverlay.REORDER_HINT, false), "E — переставить каморы", "§8м.3 the hint (§8н.13 from the table)")
	check_eq(Strings.hint(RunOverlay.REORDER_HINT, true), "Y — переставить каморы", "a gamepad's")
	var both := Strings.hint(RunOverlay.REST_BOTH_HINT, false)
	check(both.contains("обменять улучшение") and both.contains("переставить каморы"), "both: both named")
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
	check(near.is_slowed() and is_equal_approx(near.pace(), MetaPerks.tuned(&"meta/trail/slow")), "§8м.4 one touching it (its body's edge) walks half as fast")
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


func test_no_boss_or_elite_slowed_and_none_without_the_purchase() -> bool:
	var boss := BOSS_SCENE.instantiate() as Enemy
	check(not MetaTrail.slows(boss), "§8м.4 the boss never")
	boss.free()
	_floor()
	var trail := add_node(MetaTrail.new()) as MetaTrail
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	trail.setup(player)
	var elite := _dummy(Vector3(1.75, 0.0, 0.5))
	await physics_frames(3)
	elite.is_elite = true
	check(not MetaTrail.slows(elite), "§8м.4 an elite never")
	check(not MetaTrail.acting(), "control: not bought")
	check(player.dash_toward(Vector3.RIGHT), "a dash")
	await physics_frames(20)
	check(trail.strips().is_empty(), "§8м.4 not bought: no strip")
	_buy_trail()
	await physics_frames(70)
	check(player.dash_toward(Vector3.LEFT), "a dash, bought")
	await physics_frames(20)
	check_eq(trail.strips().size(), 1, "bought: a strip")
	check(not elite.is_slowed(), "§8м.4 the elite on it walks on")
	Events.tier_room_started.emit({})
	await physics_frames(1)
	check(trail.strips().is_empty(), "a new room: no strips")
	return true
