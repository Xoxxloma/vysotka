## Acceptance, second pass, rules 10 (the interface) and 11 (the camera shake
## goes out; the hit-stop is test_qa_feel.gd; look and sound are for a human).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-8.0, 0.0, 5.0)
const KEEPER := Vector3(10.0, 0.0, 5.0)
const NO_GLITCH := {&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0}

var widget: DrumWidget
var shakes: PackedFloat64Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	spawn(&"creep", KEEPER)
	widget = overlay.hud.drum_widget
	await physics_frames(2)


## The number of the widget as one line (the label breaks it in two at « · »).
func _text() -> String:
	widget.refresh()
	return widget.get_misfire_label().text.replace("
", " · ")


## Fires the chamber `chamber` (0..6) of the revolver with F, the drum made ready first.
func _fire_chamber(chamber: int) -> void:
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")


func test_the_number_in_the_centre_of_the_drum() -> bool:
	await _setup(2301, NO_GLITCH)
	# Roulette, the starting drum: chambers 2, 4, 6 and the empty black one misfire.
	check_eq(_text(), "осечка %d %% · сбой %d %%" % [roundi(400.0 / 7.0), 0], "§10.3 roulette: «осечка 57 % · сбой 0 %»")
	# Rules 10.3 (Q-4 of the second pass, decided: the rules took the game's look):
	# in the centre of the drum, two lines, «осечка N %» and «сбой M %».
	var label := widget.get_misfire_label()
	check(label.text.contains("
") and not label.text.contains(" · "), "§10.3 the number is two lines, «осечка N %» over «сбой M %»")
	var circle_bottom := widget.get_global_rect().position.y + widget.circle_center().y + widget.circle_radius()
	check(label.get_global_rect().end.y <= circle_bottom + 1.0, "§10.3 the number stands inside the circle of the chambers")
	drum.drum.load_glitch()
	check_eq(_text(), "осечка %d %% · сбой %d %%" % [roundi(300.0 / 7.0), roundi(100.0 / 7.0)], "§10.3 a glitch loaded: «осечка 43 % · сбой 14 %»")
	# Two strong modules: a 20 % tax on the five loaded chambers.
	drum.install(1, &"uppercut")
	drum.install(3, &"rage")
	var share := (1.0 + 5.0 * 0.2) / 7.0
	check_eq(_text(), "осечка %d %% · сбой %d %%" % [roundi(share * 100.0), roundi(100.0 / 7.0)], "§10.3 with the tax of two strong modules")
	# The revolver without peeking: the same share; with it, the truth under the hammer.
	knob(&"drum/mode", 1.0)
	check(_text().begins_with("осечка") and _text().contains("сбой"), "§10.3 the revolver without peeking keeps the share: %s" % _text())
	knob(&"drum/peek", 1.0)
	var wanted: Dictionary[int, String] = {0: "осечка 20 %", 5: "осечка 100 %", 6: "СБОЙ"}
	for chamber: int in wanted:
		drum.drum.hammer = chamber
		check_eq(_text(), wanted[chamber], "§10.3 peeking, chamber %d under the hammer: «%s»" % [chamber + 1, wanted[chamber]])
	drum.drum.glitch_loaded = false
	drum.drum.hammer = 6
	check_eq(_text(), "осечка 100 %", "§10.3 peeking, the black chamber without a glitch: «осечка 100 %»")
	drum.drum.hammer = 0
	await tap(&"drum_spin")
	check(_text().contains("сбой"), "§10.3/§3.13 after a spin the hammer is hidden: the share again: %s" % _text())
	await finish()
	return true


func test_the_black_chamber_arc_and_the_flash_of_the_chamber_that_fired() -> bool:
	await _setup(2302, {&"drum/mode": 1.0, &"psychosis/black_recharge_low": 4.0, &"psychosis/black_recharge_high": 4.0})
	var before := widget.recharge_fill()
	await game_seconds(2.0)
	var middle := widget.recharge_fill()
	check(middle > before and middle < 1.0, "§10.3 the arc of the black chamber grows with its recharge: %.2f -> %.2f" % [before, middle])
	await game_seconds(2.2)
	check_near(widget.recharge_fill(), 1.0, "§10.3 and is full when the glitch is in")
	await _fire_chamber(2)
	check_eq(widget.glowing_chamber(), 2, "§10.3 the chamber that fired lights up")
	await game_seconds(0.4)
	check_eq(widget.glowing_chamber(), 2, "§10.3 still at 0.4 s")
	await game_seconds(0.2)
	check_eq(widget.glowing_chamber(), -1, "§10.3 for 0.5 s")
	await finish()
	return true


func test_shot_captions_word_for_word() -> bool:
	await _setup(2303, NO_GLITCH.merged({&"drum/mode": 1.0}))
	var caption := overlay.hud.shot_caption
	await _fire_chamber(0)
	check_eq(caption.shown_text(), TITLES[&"wave"], "§10.5/§8b.23 a module: its name")
	check_near(caption.time_left(), 1.0, "§10.5 for 1 s", 0.05)
	await game_seconds(1.1)
	check(not caption.is_showing(), "§10.5 gone after 1 s")
	await _fire_chamber(1)
	check_eq(caption.shown_text(), "ОСЕЧКА · пусто", "§10.5 an empty chamber: «ОСЕЧКА · пусто»")
	await _fire_chamber(6)
	check_eq(caption.shown_text(), "ОСЕЧКА · пусто", "§10.5 the black chamber without a glitch: «ОСЕЧКА · пусто»")
	drum.install(1, &"rage")
	knob(&"drum/misfire_per_strong", 1.0)
	await _fire_chamber(0)
	check_eq(caption.shown_text(), "ОСЕЧКА · " + TITLES[&"wave"], "§10.5 a misfire of the tax: «ОСЕЧКА · <имя модуля>»")
	unknob(&"drum/misfire_per_strong")
	drum.drum.hammer = 2
	drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_click")
	check_eq(caption.shown_text(), "ПРОПУСК", "§10.5 a dry click: «ПРОПУСК»")
	await finish()
	for row: Array in [[0.0, "СБОЙ · слепота"], [31.0, "СБОЙ · ток"], [61.0, "СБОЙ · ток + ярость"]]:
		await _setup(2304, {&"drum/mode": 1.0, &"psychosis/start_accumulated": row[0]})
		drum.drum.load_glitch()
		await _fire_chamber(6)
		check_eq(overlay.hud.shot_caption.shown_text(), row[1], "§10.5 a glitch at psychosis %d: «%s»" % [9 + int(row[0]), row[1]])
		await finish()
	return true


func test_the_psychosis_scale() -> bool:
	await _setup(2305)
	var bar := overlay.hud.psychosis_bar
	check_eq(bar.get_bonus_label().text, "урон и защита +4.5 %", "§10.4 «урон и защита +N %» at psychosis 9")
	check_eq(bar.get_mid_label().text, "ток", "§10.4 the mark at 40 is «ток»")
	check_eq(bar.get_high_label().text, "ярость", "§10.4 the mark at 70 is «ярость»")
	var back := bar.get_back().get_global_rect()
	for row: Array in [[bar.get_mid_mark(), 0.4, "40"], [bar.get_high_mark(), 0.7, "70"], [bar.get_base_mark(), 0.09, "the base (9)"]]:
		var mark: Control = row[0]
		var at := (mark.get_global_rect().get_center().x - back.position.x) / back.size.x
		check_near(at, row[1], "§10.4 the mark of %s stands at %s of the scale" % [row[2], row[1]], 0.02)
	await finish()
	return true


func test_the_room_line_health_and_casing_marks() -> bool:
	await start_main(2306, {&"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	var hud := overlay.hud
	check_eq(hud.get_room_text(), "Ярус 1 · комната 1/6 · волна 1/2", "§10.6 the room line at the start")
	check(hud.get_health_text().contains(str(int(player.health.max_hp))), "§10.6 the health bar has its number: %s" % hud.get_health_text())
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(2)
	check_eq(hud.get_room_text(), "Ярус 1 · комната 1/6 · волна 2/2", "§10.6 the second wave")
	await clear_room()
	await walk_through(Door.KIND_NEXT)
	check_eq(hud.get_room_text(), "Ярус 1 · комната 2/6 · волна 1/2", "§10.6 the next room")
	player.set_casing(2)
	check_eq(hud.get_casing(), 2, "§10.6 two casing charges, two marks")
	player.hurtbox.take_hit(HitInfo.make(15.0, HitInfo.KIND_AREA))
	check_eq(hud.get_casing(), 1, "§10.6 a hit takes one mark")
	await finish()
	return true


## Rules 8g.22 (3f7537e): the end screen 1.2 s after the hero's death
## (`ui/death_screen_delay`), so it does not close over his death's clip; no key acts
## till then. Before game-developer's code holds the knob, the screen at once.
const DEATH_DELAY_KEY := "const DEATH_DELAY_KEY := &\"ui/death_screen_delay\""


## Waits for the end screen after the hero's death. With the delay of 8g.22: not open
## at 1.0 s, a key pressed at 0.5 s does nothing, open by 1.3 s.
func _end_screen_after_death() -> void:
	if not code_holds(DEATH_DELAY_KEY):
		await frames(2)
		return
	var died := clock.now
	await frames(30)
	var before := restarts.size()
	await press_key(KEY_R)
	await press_key(KEY_ENTER)
	check_eq(restarts.size(), before, "§8g.22 a key 0.5 s after the death does nothing")
	await frames(28)
	check(not overlay.end_screen.is_open(), "§8g.22 no end screen 1.0 s after the death (his death plays)")
	await frames(18)
	check(overlay.end_screen.is_open(), "§8g.22 the end screen 1.2 s after the death (%.2f s of game time)" % (clock.now - died))


func test_end_screens_and_their_keys() -> bool:
	await start_main(2307, {&"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	catch_restarts()
	await clear_room()
	await walk_through(Door.KIND_NEXT)
	var kills := director.run.kills
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))
	await _end_screen_after_death()
	var screen := overlay.end_screen
	check(screen.is_open(), "§10.7 death opens the end screen")
	var text := screen.get_text()
	check(text.contains("ПОЙМАН"), "§8.7/§10.7 the title «ПОЙМАН»")
	check(text.contains("Ярус 1 · комната 2/6"), "§10.7 the level and the room: %s" % text.replace("\n", " | "))
	check(text.contains(UiStyle.clock_text(director.summary()["time_sec"])), "§10.7 the time")
	check(text.contains(str(kills)), "§10.7 the kills (%d)" % kills)
	check(text.contains("Лом"), "§10.7 the scrap")
	await press_key(KEY_R)
	check_eq(restarts, [2307] as Array[int], "§9/§10.7 R on the end screen: the same seed")
	await press_key(KEY_ENTER)
	check_eq(restarts, [2307, 0] as Array[int], "§9/§10.7 Enter: a new run")
	await finish()
	await start_main(2308, {&"wave/spawn_telegraph": 0.0, &"run/start_level": 2.0})
	no_hit_stop()
	for room in 6:
		player.health.heal(1000.0)
		await clear_room()
		if director.state == RunDirector.State.VICTORY:
			break
		await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT)
	check(overlay.end_screen.is_open() and overlay.end_screen.get_text().contains("ЯРУС ПРОЙДЕН"), "§8.6/§10.7 victory: «ЯРУС ПРОЙДЕН»")
	await finish()
	return true


## The value under a caption of the end screen («Время боя», «Убито врагов»), or "".
func _stat(caption: String) -> String:
	var lines := overlay.end_screen.get_text().split("\n")
	var index := lines.find(caption)
	return lines[index + 1] if index >= 0 and index + 1 < lines.size() else ""


## Rules 10.7: the end screen gives the time of the fight - without the rest room
## and the screens - and the kills; the gamepad's A starts a new run, but only 0.6 s
## after the screen opened, so a dash pressed at the death does not skip it.
func test_the_end_screen_counts_the_fight_and_waits_before_the_gamepad() -> bool:
	await start_main(2310, {&"wave/spawn_telegraph": 0.0, &"creep/damage": 0.0})
	no_hit_stop()
	catch_restarts()
	var rest_time := 0.0
	for room in 3:
		await clear_room()
		await walk_through(Door.KIND_NEXT if room < 2 else Door.KIND_REST)
	check_eq(director.room_info()["kind"], &"rest", "control: in the rest room")
	var rest_from := clock.now
	await game_seconds(6.0)
	await walk_through(Door.KIND_NEXT)
	rest_time = clock.now - rest_from
	check_eq(room_label(), "1·5", "control: in 1·5")
	await game_seconds(3.0)
	var killed := deaths.size()
	var total := clock.now
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))
	await _end_screen_after_death()
	check(overlay.end_screen.is_open(), "control: the end screen is up")
	var shown := _stat("Время боя")
	var parts := shown.split(":")
	var seconds := int(parts[0]) * 60 + int(parts[1]) if parts.size() == 2 else -1
	var fight := total - rest_time
	check(absf(seconds - fight) <= 1.5, "§10.7 the time of the fight leaves out the %.1f s of the rest room: shows %s, the fight was %.1f s of %.1f" % [rest_time, shown, fight, total])
	check_eq(_stat("Убито врагов"), str(killed), "§10.7 the kills: %d enemies died" % killed)
	# The gamepad: A at 0.3 s is ignored, at 0.7 s it starts a new run.
	await frames(16)
	await press_pad(JOY_BUTTON_A)
	check_eq(restarts, [] as Array[int], "§10.7 A 0.3 s after the screen opened does nothing")
	await frames(20)
	await press_pad(JOY_BUTTON_A)
	check_eq(restarts, [0] as Array[int], "§10.7 A 0.7 s after: a new run")
	await finish()
	return true


## Rules 10.1-10.2: a loaded chamber shows its letters and the colour of its
## category, an empty one is grey; the black chamber pulses only with a glitch in
## it; the cooldown ring fills up to ready, then a flash and a short sound.
func test_the_drum_widget_shows_categories_pulses_and_fills_its_ring() -> bool:
	await _setup(2311, NO_GLITCH.merged({&"drum/mode": 1.0}))
	var audio := main.get_node(^"AudioDirector") as AudioDirector
	# Chambers 1 (the wave, impact), 3 (the chain, elemental), 5 (the stimulator, body).
	var rims: Array[Color] = []
	for chamber: int in [0, 2, 4]:
		check(widget.chamber_text(chamber) != "", "§10.1 chamber %d with a module shows its letters" % (chamber + 1))
		var box := widget.chamber_node(chamber).get_theme_stylebox(&"panel") as StyleBoxFlat
		rims.append(box.border_color)
	# §8як.8 (ea2850f): in the panel's circle the drum by the mock-up - no category, every active chamber
	# one teal rim; an empty one dark with a lighter rim (replaces §10.1 there; the rewards' drum as before).
	var dial_look: Variant = widget.get(&"dial_look")
	var dial: bool = dial_look is bool and dial_look
	if dial:
		check(rims[0].is_equal_approx(rims[1]) and rims[1].is_equal_approx(rims[2]), "§8як.8 in the circle no category: one rim for every active chamber: %s" % [rims])
	else:
		check(rims[0] != rims[1] and rims[1] != rims[2] and rims[0] != rims[2], "§10.1 three categories, three colours of the rim: %s" % [rims])
	check_eq(widget.chamber_text(1), "", "§10.1 an empty chamber shows no letters")
	var empty_box := widget.chamber_node(1).get_theme_stylebox(&"panel") as StyleBoxFlat
	var empty := empty_box.bg_color
	if dial:
		check(empty.v <= 0.25 and empty_box.border_color.v > empty.v, "§8як.8 an empty chamber dark, its rim lighter: %s / %s" % [empty, empty_box.border_color])
	else:
		check(empty.s < 0.2, "§10.1 an empty chamber is grey: %s" % empty)
	# The black chamber pulses only with a glitch in it.
	var calm := widget.black_color()
	await frames(9)
	check(not widget.is_black_pulsing() and widget.black_color() == calm, "§10.1 the black chamber without a glitch does not pulse")
	drum.drum.load_glitch()
	var colours: Array[Color] = []
	for i in 4:
		await frames(5)
		colours.append(widget.black_color())
	check(widget.is_black_pulsing() and colours[0] != colours[1] and colours[1] != colours[2], "§10.1 with a glitch in it, it pulses: %s" % [colours])
	drum.drum.glitch_loaded = false
	# The ring.
	await tap(&"drum_fire")
	await physics_frames(1)
	check(widget.ring_fill() < 0.05, "§10.2 right after a shot the ring is empty: %.2f" % widget.ring_fill())
	await game_seconds(5.0)
	check_near(widget.ring_fill(), 0.5, "§10.2 halfway through the cooldown it is half full", 0.05)
	var sounds := audio.play_count(&"drum_ready")
	var ready := false
	for i in ticks_needed(5.2):
		await physics_frames(1)
		if drum.is_ready():
			ready = true
			break
	check(ready, "control: the drum is ready again")
	await frames(1)
	check_near(widget.ring_fill(), 1.0, "§10.2 ready: the ring is full")
	check(widget.is_flashing(), "§10.2 ready: a flash")
	check_eq(audio.play_count(&"drum_ready"), sounds + 1, "§10.2 and a short sound")
	await finish()
	return true


static func ticks_needed(seconds: float) -> int:
	return ceili(seconds * 60.0) + 2


func _on_shake(trauma: float) -> void:
	shakes.append(trauma)


## The trauma of the shakes requested while `job` runs.
func _shake_of(job: Callable) -> float:
	shakes = PackedFloat64Array()
	await job.call()
	await physics_frames(2)
	var most := 0.0
	for trauma in shakes:
		most = maxf(most, trauma)
	return most


func test_feel_events_go_out_for_blows_throws_shots_glitches_and_deaths() -> bool:
	await _setup(2309, {&"creep/hp": 500.0, &"drum/mode": 1.0})
	Events.camera_shake_requested.connect(_on_shake)
	knob(&"feel/hit_stop_scale", 0.05)
	place_player(Vector3(-3.0, 0.0, 2.0))
	aim(Vector3.RIGHT)
	var bag := spawn(&"creep", Vector3(-1.5, 0.0, 2.0))
	await physics_frames(2)
	var punch := await _shake_of(_punch)
	check(punch > 0.0, "§11 a punch shakes the camera")
	await game_seconds(0.3)
	await _shake_of(_punch)
	await game_seconds(0.3)
	var finisher := await _shake_of(_punch)
	check(finisher > punch, "§11 the third punch is heavier than the first: %.2f > %.2f" % [finisher, punch])
	await game_seconds(0.6)
	var shot := await _shake_of(_wave_shot)
	check(shot > 0.0, "§11 a drum shot shakes")
	drum.drum.load_glitch()
	var glitch := await _shake_of(_black_shot)
	check(glitch > 0.0, "§11 a glitch shakes")
	await game_seconds(0.7)
	var thrown := spawn(&"creep", Vector3(-1.6, 0.0, 2.0))
	bag.global_position = Vector3(1.5, 0.0, 2.0)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	var hit := await _shake_of(_throw_and_land)
	check(throw_hits.size() >= 1, "control: the thrown creep hit the other")
	check(hit > punch, "§11 a hit by a thrown enemy is heavier than a punch: %.2f > %.2f" % [hit, punch])
	var death := await _shake_of(_kill_bag.bind(bag))
	check(death > 0.0, "§11 an enemy's death shakes")
	Events.camera_shake_requested.disconnect(_on_shake)
	await finish()
	return true


func _punch() -> void:
	await tap(&"punch")
	await physics_frames(4)


func _wave_shot() -> void:
	drum.drum.hammer = 0
	await tap(&"drum_fire")


func _black_shot() -> void:
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.hammer = 6
	await tap(&"drum_fire")


func _throw_and_land() -> void:
	await tap(&"grab")
	await game_seconds(0.4)


func _kill_bag(bag: Enemy) -> void:
	kill(bag)
