## Task 72 (docs/tasks/72_boss_kadrovik.md, the author 17.12; design.md §8яэ.4):
## «Кадровик», tier 3's boss. He sits at his desk and never moves; his glass
## («ПРИЁМ ЗАКРЫТ») holds every blow and shot; he is hit only in his windows -
## the pad after a wave of attacks (task 73.5), «Подпишите здесь» (pulled to his desk; a dash out -
## none), «Раздел закрыт» at a section's threshold; his attacks only hurt
## («ОТКАЗАНО» burns, helps nothing); «Опечатать» silences F; his attacks go in
## chains with no pause but a window; four sections, then his finale and his fall.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const SOURCE := &"test_kadrovik72"
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	if Events.drum_denied.is_connected(_on_denied):
		Events.drum_denied.disconnect(_on_denied)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Short times: the chains run in a test's seconds; a hero who never dies.
func _quick() -> void:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"kadr/intro_sec", 0.1)
	_knob(&"kadr/stamp_warn", 0.25)
	_knob(&"kadr/sheet_warn", 0.1)
	_knob(&"kadr/visa_gap", 0.05)
	_knob(&"kadr/run_gap", 0.05)
	_knob(&"kadr/ring_warn", 0.1)
	_knob(&"kadr/ring_hold", 0.1)
	# Task 78.5: a wave of 5 slots (3 doubles, 2 singles) - the test's seconds.
	_knob(&"kadr/wave_doubles_min", 3.0)
	_knob(&"kadr/wave_doubles_max", 3.0)
	_knob(&"kadr/wave_singles_min", 2.0)
	_knob(&"kadr/wave_singles_max", 2.0)
	_knob(&"kadr/sign_windup", 0.1)
	_knob(&"kadr/sign_sec", 0.8)
	_knob(&"kadr/sign_window", 0.3)
	_knob(&"kadr/seal_windup", 0.1)
	_knob(&"kadr/res_warn", 0.1)
	_knob(&"kadr/res_lead", 0.1)
	_knob(&"kadr/archive_warn", 0.2)
	_knob(&"kadr/pad_sec", 0.5)
	_knob(&"kadr/page_sec", 0.5)
	_knob(&"kadr/final_sec", 0.5)


func _begin(hero_at: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Kadrovik:
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3.ZERO
	_arena.add_child(kadr)
	return kadr


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _hit(kadr: Kadrovik, amount: float, kind: StringName = HitInfo.KIND_MELEE) -> bool:
	return kadr.health.apply_hit(HitInfo.make(amount, kind, _player, Vector3.FORWARD, 3.0))


# --- the rules ----------------------------------------------------------------------------

## His numbers (task 72's: phases 100-70-40-15, sign 1.2 s, page 4 s; task 73.5's:
## the pad 5 s, the stamp's outline shorter than task 72's 0.8 s (task 78.5: the wave
## its slots out of ranges - test_kadrovik78);
## «Опечатать» 5 s - the lead's R-109, the author's tuning), his seat, his stillness.
func test_his_numbers_and_he_never_moves() -> bool:
	check_near(Kadrovik.TUNING[&"kadr/section_2"], 0.7, "«Характеристика» from 70 %")
	check_near(Kadrovik.TUNING[&"kadr/section_3"], 0.4, "«Взыскания» from 40 %")
	check_near(Kadrovik.TUNING[&"kadr/section_4"], 0.15, "«Приказ» from 15 %")
	check_near(Kadrovik.TUNING[&"kadr/pad_sec"], 5.0, "window 1: the pad 5 s")
	check(Kadrovik.TUNING[&"kadr/wave_doubles_min"] < Kadrovik.TUNING[&"kadr/wave_doubles_max"], "78.4 the wave's doubles a range")
	check_near(Kadrovik.TUNING[&"kadr/sign_window"], 1.2, "window 2: about 1.2 s")
	check_near(Kadrovik.TUNING[&"kadr/page_sec"], 4.0, "window 3: 4 s")
	check(Kadrovik.TUNING[&"kadr/stamp_warn"] < 0.8, "the stamp's red faster than 0.8 s")
	check_near(Kadrovik.TUNING[&"kadr/seal_sec"], 5.0, "«Опечатать» 5 s")
	_quick()
	var kadr := _begin()
	await physics_frames(2)
	check(kadr.glass_up, "the glass stands from the start")
	var at := kadr.global_position
	kadr.apply_knockback(Vector3(30.0, 0.0, 0.0))
	kadr.stun(2.0)
	await physics_frames(60)
	check_near(kadr.global_position.distance_to(at), 0.0, "he never moves", 0.01)
	return true


## «ПРИЁМ ЗАКРЫТ»: no blow, no shot passes the glass.
func test_the_glass_holds() -> bool:
	_quick()
	var kadr := _begin()
	await physics_frames(20)
	var hp := kadr.health.hp
	check(not _hit(kadr, 200.0), "a blow refused")
	check(not _hit(kadr, 200.0, HitInfo.KIND_DRUM), "a shot refused")
	check_near(kadr.health.hp, hp, "his health whole")
	check_eq(kadr.refused, 2, "two refused")
	kadr.open_window(Kadrovik.PAD, 1.0)
	check(_hit(kadr, 200.0), "control: in a window the blow lands")
	check_near(kadr.health.hp, hp - 200.0, "taken")
	return true


## Windows by their conditions: pulled to the desk - «Подпишите здесь»; the wave
## over - the pad; the glass out only in a window; in «Анкета» only its slots (task
## 78.5: its singles and doubles, out of their bags).
func test_windows_open_by_their_conditions() -> bool:
	_quick()
	var kadr := _begin()
	check(await _until(func() -> bool: return kadr.windows.any(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.PAD), 20.0), "the pad's window came")
	var kinds: Array = kadr.windows.map(func(w: Dictionary) -> StringName: return w["kind"])
	check_eq(kinds.count(Kadrovik.PAD), 1, "one pad: %s" % [kinds])
	check(kinds.all(func(kind: StringName) -> bool: return kind in [Kadrovik.SIGN, Kadrovik.PAD]), "the sign's and the pad's: %s" % [kinds])
	var chains: Array = []
	for step: Dictionary in kadr.steps:
		if chains.is_empty() or chains[-1] != step["chain"]:
			chains.append(step["chain"])
	check(chains.size() >= 2, "«Анкета»: slots came: %s" % [chains])
	check(chains.all(func(c: StringName) -> bool: return c in Kadrovik.section_slots(0)), "«Анкета»'s slots only: %s" % [chains])
	var signs: Array = kadr.windows.filter(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.SIGN)
	check(not kadr.glass_up, "the glass out in the pad")
	for w: Dictionary in signs:
		check_near(float(w["sec"]), Tuning.f(&"kadr/sign_window", 0.0), "the sign's window its length")
	check(await _until(func() -> bool: return kadr.window == &"", 2.0), "the pad over")
	check(kadr.glass_up, "the glass again")
	return true


## «Подпишите здесь»: a dash out of the pull - no window.
func test_a_dash_out_of_the_pull_gives_no_window() -> bool:
	_quick()
	_knob(&"kadr/sign_sec", 2.0)
	_knob(&"kadr/sign_speed", 1.0)
	var kadr := _begin(Vector3(0.0, 0.0, 6.0))
	var moves: RefCounted = kadr.moves
	check(await _until(func() -> bool: return int(moves.get(&"sign_stage")) == 2, 20.0), "the pull began")
	_player.control_enabled = true
	check(_player.dash_toward(Vector3.BACK), "control: the hero dashed")
	check(await _until(func() -> bool: return int(moves.get(&"sign_stage")) == 0, 2.0), "the pull over")
	check(bool(moves.get(&"escaped")), "broke free")
	check(not kadr.windows.any(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.SIGN), "no window of the sign")
	check(kadr.glass_up, "the glass stands")
	return true


## «ОТКАЗАНО» only hurts: the blow and the print take the hero's health, nothing
## of his grows (no heal, no knob of his touched).
func test_the_refusal_only_hurts() -> bool:
	_knob(&"player/max_hp", 1000.0)
	_begin(Vector3(6.0, 0.0, 5.0))
	await physics_frames(2)
	var knobs := [&"player/damage_scale", &"player/speed", &"player/max_hp", &"drum/cooldown"]
	var before := knobs.map(func(key: StringName) -> float: return Tuning.f(key, -1.0))
	var health := _player.health
	var hp := health.hp
	var stamp: Node3D = STAMP.new().setup(null, _player.global_position, Vector2(2.2, 2.2), 0.1, 10.0, 1.0, 5.0, 0.2)
	_arena.add_child(stamp)
	var lowest := hp
	var rose := false
	for i in 90:
		await physics_frames(1)
		rose = rose or health.hp > lowest + 0.001
		lowest = minf(lowest, health.hp)
	check(bool(stamp.get(&"struck_hero")) if is_instance_valid(stamp) else true, "the blow struck")
	check(lowest <= hp - 10.0 - 5.0 + 0.01, "the blow and the print burnt: %s of %s" % [lowest, hp])
	check(not rose, "never healed")
	check_eq(knobs.map(func(key: StringName) -> float: return Tuning.f(key, -1.0)), before, "nothing of his touched")
	return true


## «Опечатать»: F silent kadr/seal_sec, then back.
func test_f_is_silent_under_the_seal() -> bool:
	_knob(&"drum/enabled", 1.0)
	_knob(&"drum/cooldown", 1.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	controller.setup(rng)
	controller.combat_active = true
	_denied = 0
	Events.drum_denied.connect(_on_denied)
	var holder := Node.new()
	add_node(holder)
	KadrSeal.seal(holder, 9.0)
	check(KadrSeal.sealed(), "sealed")
	check(not controller.fire(), "F silent")
	check_eq(_denied, 1, "denied, as a drum that cannot act")
	KadrSeal.tick(holder, 8.9)
	check(not controller.fire(), "still silent at 8.9 s")
	KadrSeal.tick(holder, 0.2)
	check(not KadrSeal.sealed(), "the seal ran out")
	check(controller.fire(), "F fires again")
	# His own step: the line, then the seal of kadr/seal_sec.
	_quick()
	var kadr := _begin()
	await physics_frames(2)
	kadr.moves.call(&"run", &"seal")
	check(await _until(func() -> bool: return KadrSeal.sealed(), 1.0), "his «Опечатать» sealed F")
	check_near(KadrSeal.left, Tuning.f(&"kadr/seal_sec", 0.0), "for kadr/seal_sec", 0.1)
	check(kadr.line_text() != "", "with his line")
	return true


var _denied: int = 0


func _on_denied() -> void:
	_denied += 1


## The chains go on with no pause: a step begins as the one before it is over (its
## telegraph and blow), kadr/link at most after it - but where a window came between.
func test_the_chains_go_without_pauses() -> bool:
	_quick()
	var kadr := _begin()
	check(await _until(func() -> bool: return kadr.steps.size() >= 5 and kadr.window == Kadrovik.PAD, 20.0), "a wave and the pad")
	var link := Tuning.f(&"kadr/link", 0.0)
	var checked := 0
	for i in range(1, kadr.steps.size()):
		var before: Dictionary = kadr.steps[i - 1]
		var now: Dictionary = kadr.steps[i]
		var window_between := kadr.windows.any(func(w: Dictionary) -> bool: return float(w["t"]) >= float(before["t"]) and float(w["t"]) <= float(now["t"]) and w["kind"] != Kadrovik.SIGN)
		if window_between:
			continue
		checked += 1
		var pause := float(now["t"]) - float(before["until"])
		check(pause <= link + 3.0 * FRAME, "%s -> %s: a pause of %.3f s" % [before["step"], now["step"], pause])
	check(checked >= 4, "steps looked at: %d" % checked)
	return true


## Sections by health: a blow takes him no lower than his threshold; there «Раздел
## закрыт» (the window, the next section's chains after it); «Приказ» to 0 - his
## finale, then his fall (out of the enemies, the bar gone).
func test_sections_and_the_finale() -> bool:
	_quick()
	var kadr := _begin()
	await _until(func() -> bool: return kadr.steps.size() >= 1, 5.0)
	var full := kadr.health.max_hp
	for section in 3:
		kadr.open_window(Kadrovik.PAD, 5.0)
		_hit(kadr, full)
		var threshold := full * Tuning.f(StringName("kadr/section_%d" % (section + 2)), 0.0)
		check_near(kadr.health.hp, threshold, "section %d: no lower than its threshold" % section, 0.5)
		check(await _until(func() -> bool: return kadr.section == section + 1, 1.0), "the next section %d" % (section + 1))
		check_eq(kadr.window, Kadrovik.PAGE, "«Раздел закрыт»")
		_hit(kadr, full)
		check(kadr.section == section + 1, "no second section in its window")
		check(await _until(func() -> bool: return kadr.window == &"", 2.0), "the window over")
		# (In «Приказ» the blow in its window was his last: his finale - no wave.)
		if not kadr.is_final():
			check(not kadr.queue.is_empty() and kadr.queue.all(func(s: StringName) -> bool: return s in Kadrovik.section_slots(section + 1)), "the section's wave of its slots: %s" % [kadr.queue])
	kadr.open_window(Kadrovik.PAD, 5.0)
	_hit(kadr, full)
	check(kadr.is_final(), "his finale")
	check(not kadr.health.is_dead(), "not yet fallen")
	check(await _until(func() -> bool: return kadr.health.is_dead(), 2.0), "his fall after it")
	check(not kadr.is_in_group(Groups.ENEMIES), "out of the enemies")
	check(not KadrSeal.sealed(), "no seal left behind")
	return true


## §8яэ.4 «Дом помнит» (his reading of the hero's file, given by the run - KadrLines.House): the runs played;
## the path chosen most in the house's window and this run, from house/path_min choices; «Опечатать» names
## the module fired most this run, else in the window; nothing remembered - none of those lines.
func test_he_reads_what_the_house_remembers() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	var none := LINES.House.new()
	check_eq(LINES.read(0, [], rng, none), "", "nothing remembered: no line of the runs or the path")
	check(not LINES.seal_line(rng, none).contains("Помеха"), "nothing remembered: no module named")
	var house := LINES.House.new()
	house.played = 4
	house.path_min = 2
	house.runs = [{"paths": {"1": {"vent": 1}}, "shots": {"stun": 3}}, {"paths": {"2": {"stairs": 1}}, "shots": {}}]
	house.now = {"paths": {"1": {"vent": 1}}, "shots": {}}
	var path: Dictionary = LINES.favourite_path(house)
	check_eq(path, {"path": "vent", "count": 2}, "the path: the window's and this run's choices together")
	var told: Array = [&"runs"]
	check_eq(LINES.read(0, told, rng, house), Strings.of(&"KADR_READ_PATH_VENT") % 2, "section 1: the path read")
	check_eq(LINES.read(0, [&"path"], rng, house), Strings.of(&"KADR_READ_RUNS") % 4, "section 1: the runs played")
	house.path_min = 3
	check(LINES.favourite_path(house).is_empty(), "under its path_min: no path")
	check_eq(LINES.favourite_module(house), &"stun", "the window's module, none this run")
	house.now = {"paths": {}, "shots": {"rail": 1}}
	check_eq(LINES.favourite_module(house), &"rail", "this run's first")
	check_eq(LINES.seal_line(rng, house), Strings.of(&"KADR_SEAL_MODULE") % ModuleDb.get_def(&"rail").title, "«Опечатать» names it")
	return true
