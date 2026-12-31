## Soak bot: plays whole runs of the real main scene, both levels (rules §8с.10:
## both tiers, the stairs between them by E), through real
## input (move, punch, dash, the drum, interact). It walks to the nearest enemy
## along the room's route, punches it, dashes out of a brute's circle that is
## about to land and fires the drum whenever it is ready.
##
## A brute's circle is seen REACTION_SEC after its telegraph began. While it is
## pending the bot does not walk into it (it waits at its edge, SLAM_MARGIN
## out); caught inside, it leaves when the time left is what it takes to walk
## out plus FLEE_SPARE_SEC (SLAM_FLEE_SEC at the latest), with a dash, and a
## creep's lunge does not turn it aside then. It heads for the nearest point
## outside every pending circle it can walk to in a straight line past the
## bodies of the enemies (the creeps without a token circle 3-4 m from it, just
## at the edge of the circle, and stop a walk and a dash alike); with none, the
## nearest it can walk to past the walls only; cornered, along the room's route
## to the nearest. While a circle is pending, a creep is dodged without a dash:
## the dash is kept for the circle, and the dash key is pressed only with a
## charge in hand (_can_dash). Running straight away from the centre took
## it into walls and bodies, and once out of the margin it walked straight back
## in to its target (raw seeds 30, 40, 48, 58: every slam that hit, hit it
## fleeing, 0-1.5 m from where it began).
##
## A creep's windup (D-036: from 3.5 m, 0.5 s) is seen REACTION_SEC after it
## began, like a person would. One creep winding up within its attack range
## plus CREEP_DANGER_MARGIN, with no brute's circle over the bot and enough of
## the windup left to walk up to punching distance, and neither the creep nor
## the spot it would be punched from inside a pending circle, is met: the bot
## steps up and punches it, which breaks the lunge. Otherwise every such creep
## is dodged: sideways to its line, with a dash. The run line counts the
## windups met and dodged, and the hits taken by the role of who dealt them. It stands still to punch only with a clear line to its target: within
## reach but behind a corner, it walks on round it. In a cleared room it picks up a module that
## lies there, then lines up in front of a door and pushes straight into it: the
## rest on even seeds, the fight on odd ones. On the install screen it answers
## through the director: the first empty chamber.
##
## D-038. The strip of a brute's piston, seen REACTION_SEC after its windup
## began and STRIP_MARGIN wider, is left and kept out of like a circle; with no
## way out along the room it runs across the strip's line.
##
## D-040. A brute's charge: its path is seen REACTION_SEC after the windup began,
## and at once while it runs, STRIP_MARGIN wider, and left like the piston's strip.
##
## D-039. A shooter's aim line is seen REACTION_SEC after its aim began. While it
## points at the bot (within SHOT_DODGE_DEG) through the aim and the burst, the
## bot runs across it without stopping, to one side it keeps for that burst (it
## turns to the other when the floor there ends): the line follows no faster
## than 35° a second and falls behind. It holds no shield. A shooter is the first
## target of all, and its reload is when the bot reaches it.
##
## §8яэ.4. The Kadrovik behind his glass takes no blow: the bot keeps the strike and
## the drum for his windows (the pad, the signature, «Раздел закрыт»), punches him
## only then, and hits his clerks first while the glass stands; in a window he is the
## first target of all.
##
## Each run prints its kills by the source of the last hit (Events.enemy_died:
## melee, throw, drum) and how many of them went down the shaft.
##
## Healed seeds: the bot is healed every tick and cannot die, so the run reaches
## its end unless something is broken (a room that never ends, a script error, a
## state that never changes); anything else is a failure. Raw seeds: no healing;
## how far the bot gets is a number about balance, not a failure.
##
## On the end screen of the last healed run it presses R and checks that the
## scene starts the same run again.
##
## Started by tools/soak.gd. Prints one line per run. The numbers are a smoke
## signal for balance, not a measure of it: the bot is no player.
extends "res://tests/soak/soak_bot_fight.gd"

var _room_limit_sec: float = 180.0
## Task 32 (T1, the lead): a boss's room 300 s - the Brigade's fight is 2-3 min (§8ял.8); at the author's pace a run goes past 180.
const BOSS_LIMIT_SEC := 300.0
## §8яэ.4: the Kadrovik's hall - his blows land only in his windows (a pad of 5 s a wave of
## 10-15 s), and his health is set by a player's damage in them (225-265 a second); the bot
## lands about a third of that, its fight 170-290 s.
const KADR_LIMIT_SEC := 450.0
var _failures: PackedStringArray = []
var _runs_won: int = 0
var _rooms_total: int = 0
## How the last run ended: "victory", "died in 1.4", "stuck in 2.3" or what _ended_early said.
var last_outcome: String = ""
## §8яс.15 (task 44.5): the styles it leads with, a run each by turns (soak.gd
## style=heavy,agile,shooter: SOAK_STYLES' order of the cards); none - the first card.
var lead_styles: Array[StringName] = []
## Plays one run per seed: `raw_seeds` without healing first, then `seeds` healed.
## `tuned`: knobs set before the first run, as the host would set them in F1.
## True when every healed run was won and the input was exercised.
func run(
	tree: SceneTree, seeds: Array[int], raw_seeds: Array[int], room_limit_sec: float,
	tuned: Dictionary[StringName, float] = {}
) -> bool:
	_tree = tree
	_room_limit_sec = room_limit_sec
	# Each soak a new game, so its first run comes to in the empty shelter and goes
	# through the hall (story/intro 1, §8н.7), the rest with the three.
	MetaStore.new_game()
	for key in tuned:
		Tuning.set_value(key, tuned[key])
	# Rules §8с.10 (task 21): the bot goes through both tiers - tier 2 open from
	# the first run (the first win over the Trio would open it and end that run);
	# §8ф.8: and up to the roof (run/roof), opened as tier 2.
	if Tiers.levels() >= 2:
		MetaPerks.open_tier(Tiers.levels())
	if not tuned.is_empty():
		print("soak knobs: %s" % tuned)
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_on_player_dashed)
	Events.player_fell.connect(_on_player_fell)
	Events.player_swung.connect(_on_player_swung)
	Events.drum_fired.connect(_on_drum_fired)
	Events.door_taken.connect(_on_door_taken)
	Events.enemy_died.connect(_on_enemy_died)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	var order: Array[int] = []
	order.append_array(raw_seeds)
	order.append_array(seeds)
	for index in order.size():
		var run_seed := order[index]
		var healed := index >= raw_seeds.size()
		_style = lead_styles[index % lead_styles.size()] if not lead_styles.is_empty() else &""
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed, healed)
		if _style != &"":
			print(SOAK_STYLES.report(scene, run_seed, _style))
		_release_all()
		Engine.time_scale = 1.0
		tree.paused = false
		if is_instance_valid(scene):
			scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	Events.player_hit.disconnect(_on_player_hit)
	Events.player_dashed.disconnect(_on_player_dashed)
	Events.player_fell.disconnect(_on_player_fell)
	Events.player_swung.disconnect(_on_player_swung)
	Events.drum_fired.disconnect(_on_drum_fired)
	Events.door_taken.disconnect(_on_door_taken)
	Events.enemy_died.disconnect(_on_enemy_died)
	if _failures.is_empty() and _runs_won != seeds.size():
		_failures.append("%d healed runs won, expected %d" % [_runs_won, seeds.size()])
	if _failures.is_empty() and (_punches == 0 or _dashes == 0 or _shots_total == 0):
		_failures.append("the input was not exercised: %d punches, %d dashes, %d drum shots" % [_punches, _dashes, _shots_total])
	if _failures.is_empty() and _strikes_total == 0:
		_failures.append("the strong strike was not exercised (rules §8в.1)")
	# Rules §8яе.7: the Host's arena (run/start_at_host) has no door - the run ends at his fall.
	if _failures.is_empty() and not seeds.is_empty() and _doors_total.get(Door.KIND_NEXT, 0) == 0 and Tuning.f(&"run/start_at_host", 0.0) < 0.5:
		_failures.append("no door was walked through")
	if _failures.is_empty():
		print("SOAK DONE healed=%d raw=%d runs_won=%d rooms=%d punches=%d dashes=%d shots=%d shaft_kills=%d env_kills=%d rests=%d upgrades=%d augments=%d strikes=%d" % [
			seeds.size(), raw_seeds.size(), _runs_won, _rooms_total, _punches, _dashes, _shots_total,
			_shaft_kills_total, _env_kills_total, _doors_total.get(Door.KIND_REST, 0),
			_upgrades_taken, _augments_taken, _strikes_total,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


## The run's first room as the knobs start it: tier `run/start_tier`'s first
## (its stairs or its fight), its boss's with `run/start_at_boss`; or the basement.
static func _first_room(director: RunDirector) -> bool:
	if director.in_basement():
		return true
	if director.run.level != Tiers.start_tier():
		return false
	if Tuning.f(&"run/start_at_boss", 0.0) >= 0.5:
		return director.state == RunDirector.State.FIGHT and director.room_type() == Tiers.BOSS
	return director.run.room <= 1 and (director.state == RunDirector.State.FIGHT or director.state == RunDirector.State.CLEARED)


func _play(scene: Node, run_seed: int, healed: bool) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var drum: DrumController = scene.get(&"drum")
	var health := player.get_node(^"Health") as Health
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	if strike != null and not strike.struck.is_connected(_on_struck):
		strike.struck.connect(_on_struck)
	var mode := "healed" if healed else "raw"
	var run_time := 0.0
	var room_time := 0.0
	var longest := 0.0
	var longest_room := ""
	var rooms_done := 0
	var place := "%d.%d" % [director.run.level, director.run.room]
	var frame := 0
	var outcome := ""
	_count_anew()
	_listen_to_offers(director)
	_run_laid(director, drum)

	while outcome == "":
		await _tree.physics_frame
		frame += 1
		if healed:
			health.heal(1000.0)
		var now := "%d.%d" % [director.run.level, director.run.room]
		if now != place:
			rooms_done += 1
			if room_time > longest:
				longest = room_time
				longest_room = place
			place = now
			room_time = 0.0
			_telegraphs.clear()
			_windups.clear()
			_answers.clear()
			_forget_stuck()
		var step := TICK * Engine.time_scale
		# Rules §8х.4 (task 21; the story's end on): the roof's choice - «вниз», so
		# the runs go on (the lead: the 200 seeds' bot).
		var choice := _tree.get_first_node_in_group(RoofChoice.GROUP) as RoofChoice
		if choice != null and choice.is_open():
			_release_all()
			choice.choose(RoofChoice.STAY)
			continue
		match director.state:
			RunDirector.State.FIGHT:
				run_time += step
				room_time += step
				if director.entrance_running():
					# Rules §8о.4 (task 20): the Trio's entrance - a short E now and then reads it
					# on (the short one goes by itself).
					_release_all()
					_set_action(&"interact", frame % 12 < 3)
				else:
					_director = director
					_fight(frame, step, player, waves, arena, drum)
			RunDirector.State.CLEARED, RunDirector.State.BASEMENT, RunDirector.State.HALL:
				room_time += step if SOAK_STYLES.shut_note(_tree, frame) else _walk_out(frame, player, arena, director, run_seed, step)
			RunDirector.State.LESSON:
				# Rules §8яяв: the class skipped as a player does - E held, let go first (the shelter's door took one).
				_set_action(&"interact", frame % 120 >= 6)
			RunDirector.State.INSTALL:
				_release_all()
				_answer_install(director, drum)
			RunDirector.State.CHOOSE:
				_release_all()
				_take_cards(director)
			RunDirector.State.VICTORY:
				rooms_done += 1
				outcome = "victory"
			RunDirector.State.DEAD:
				outcome = "died in %s" % place
			_:
				_release_all()
		if outcome == "":
			outcome = _ended_early(director)
		if outcome == "" and room_time > _limit(director):
			_failures.append("seed %d (%s): room %s (%s) not finished in %d s, state %s; player at %s; alive: %s; doors: %s" % [
				run_seed, mode, place, director.room_info().layout, int(_limit(director)),
				RunDirector.State.find_key(director.state), player.global_position.snappedf(0.1),
				_describe_enemies(waves, player), _describe_doors(arena),
			])
			outcome = "stuck in %s" % place
	last_outcome = outcome
	if room_time > longest:
		longest = room_time
		longest_room = place
	_rooms_total += rooms_done
	for note in _stuck_notes:
		# The game's to look at too: a pickup out of reach is a thing the author cannot take.
		print("seed %d: out of being stuck: %s" % [run_seed, note])
	if outcome == "victory" and healed:
		_runs_won += 1
	elif healed and not outcome.begins_with("stuck"):
		_failures.append("seed %d: the healed bot %s" % [run_seed, outcome])
	print("seed %d (%s, %s): %s, rooms %d, fight time %.0f s, longest room %s %.0f s, hits taken %d %s, falls %d, hp left %d, kills %d (%s), creep windups met %d dodged %d, strikes %d, shots %d %s, doors %s, scrap %d" % [
		run_seed, mode, ("%s " % _style if _style != &"" else "") + "strike", outcome, rooms_done, run_time, longest_room, longest,
		_hits, _hits_by, _falls, roundi(health.hp), _sum(_kills), _describe_kills(), _met, _dodged, _strikes, _sum(_shots), _shots,
		_doors, director.run.scrap,
	])


## A run's own counts, and what the bot saw of the last one's enemies, begun anew.
func _count_anew() -> void:
	_hits = 0
	_hits_by = {}
	_shots = {}
	_doors = {}
	_strikes = 0
	_stuck_notes = []
	_forget_stuck()
	_kills = {}
	_shaft_kills = 0
	_env_kills = 0
	_falls = 0
	_telegraphs.clear()
	_windups.clear()
	_answers.clear()
	_met = 0
	_dodged = 0


## A run is laid, its first tick not played yet: what a bot with a build of its own puts on it (soak_bot_chambers.gd).
func _run_laid(_laid: RunDirector, _its_drum: DrumController) -> void:
	pass


## The outcome of a run a bot stops before its end; "" - it goes on.
func _ended_early(_played: RunDirector) -> String:
	return ""


## The seconds of a fight the room may take: a boss's BOSS_LIMIT_SEC (the Kadrovik's KADR_LIMIT_SEC).
func _limit(director: RunDirector) -> float:
	if director.room_type() != Tiers.BOSS:
		return _room_limit_sec
	return KADR_LIMIT_SEC if director.room_info().layout == OfficeRooms.BOSS_HALL_ID else BOSS_LIMIT_SEC
