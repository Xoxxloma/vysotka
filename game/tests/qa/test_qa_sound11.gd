## Acceptance, rules 13 (task 11, D-046; 1927e1f, the files 9ad0591, the code
## 22edce6): the recorded sounds of priority 1. Headless the voices keep their
## books (the Dummy driver): the tests check what plays, not how it sounds.
## 1, 8 (13.1 of 3304c221, task 47.7: the generated sounds): every sound file of the game in
##    game/audio/sfx, as many variants as files (_01-_06), each WAV 48 kHz mono 16 bit, its
##    peak at -1 dBFS, its attack in the first frame (not a loop's nor a rising one's); a
##    generated one in SOURCES_47*.csv with no copy in assets/audio, a Freesound recording
##    kept in SOURCES.csv, CC0. The 18 of the table of 13.8 each a file at least.
## 8, 9: each event of the table plays its sound; an event with no file is silent.
## 3: a variant never twice in a row, pitch +-5 %, level +-1.5 dB. 4: at most 4 creep
## deaths, 3 fist hits, 2 bursts at once. 5: a hit's sound in the hit's frame; a
## drum's shot ducks the rest 0.15 s. 7: the enemies' sounds by position, the hero's
## not. 2, 6: the buses; psychosis - reverb from 40, the chorus from 70, the low
## pass in a breakdown.
##
## The code (game-developer2's 22edce6): AudioDirector (main's child, files,
## synth_on), SfxPlayer (play_count, playing, last_played, is_ducking, is_loop_on,
## level, voice), AudioBuses (psychosis_effects). Until the code holds
## `audio/variant_pitch`, PENDING.
extends "res://tests/qa/qa_base.gd"

## The table of 13.8: the file's name -> [its group, its variants as task 11 made them; since
## 3304c221 a sound has as many as its files].
const TABLE: Dictionary[String, Array] = {
	"fist_swing": ["hero", 3], "fist_hit": ["hero", 4], "strike_uncharged": ["hero", 3],
	"dash": ["hero", 3], "hurt": ["hero", 3],
	"charge_tick": ["drum", 3], "drum_ready": ["drum", 1], "shot_wave": ["drum", 2],
	"misfire": ["drum", 2], "q_spin": ["drum", 1], "cursed_next": ["drum", 1], "cursed_shot": ["drum", 2],
	"spawn_mark": ["enemies", 1], "creep_death": ["enemies", 4], "shooter_burst": ["enemies", 2],
	"brute_armor_hit": ["enemies", 3], "brute_armor_break": ["enemies", 1],
}
## Rules 8g.14 (task 12, 78ea5df) add a row to 13.8: hero/dash_appear_01-03, the click
## of his reappearing (the dash's own sound the electric tear of the vanish). Switched on
## game-developer's line in sfx_player.gd: with it 18 sounds and 42 files.
const APPEAR := "dash_appear"
## §13.4 (49.P1): the fight's sounds 2 dB under their level.
const FIGHT_DB := -2.0
## 13.1 (3304c221): the sounds rising to their end, no attack in the first frame asked - the
## lead's list of 29be3478 (synth_shot drawn backwards into its blast, the windups, the aim,
## the keys' flight, the charge's run, the breakdown); the code's RISING when it has one.
const RISING: Array[StringName] = [&"synth_shot", &"cleaner_charge_windup", &"loader_aim", &"keys_flight", &"brute_charge_run", &"psy_breakdown"]
## 13.7: the enemies', the hazards' and the breaking's sounds by position.
const POSITIONAL: Array[String] = ["spawn_mark", "creep_death", "shooter_burst", "brute_armor_hit", "brute_armor_break"]
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 2.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"brute/hp": 100000.0,
	&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
}

var _centre := Vector3.ZERO


## The table of 13.8 the game must hold now: with the reappearing click of 8g.14 once
## the code has it.
func _table() -> Dictionary:
	var table: Dictionary = TABLE.duplicate()
	table[APPEAR] = ["hero", 3]
	return table


static func _root() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


func _files() -> Node:
	var audio := main.get_node_or_null(^"AudioDirector")
	return audio.get(&"files") if audio != null else null


func _count(id: String) -> int:
	return int(_files().call(&"play_count", StringName(id)))


func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)


## WAV: {rate, channels, bits, peak (0..1), lead (the first sample within 40 dB of
## the peak, in seconds)}.
static func _wav(path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(path)
	var out := {"rate": 0, "channels": 0, "bits": 0, "peak": 0.0, "lead": -1.0}
	if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return out
	var at := 12
	var data_at := -1
	var data_size := 0
	while at + 8 <= bytes.size():
		var chunk := bytes.slice(at, at + 4).get_string_from_ascii()
		var size := bytes.decode_u32(at + 4)
		if chunk == "fmt ":
			out["channels"] = bytes.decode_u16(at + 10)
			out["rate"] = bytes.decode_u32(at + 12)
			out["bits"] = bytes.decode_u16(at + 22)
		elif chunk == "data":
			data_at = at + 8
			data_size = mini(size, bytes.size() - data_at)
			break
		at += 8 + size + (size % 2)
	if data_at < 0 or int(out["bits"]) not in [16, 24]:
		return out
	var width := int(out["bits"]) / 8
	var count := data_size / width
	var full := 1 << (int(out["bits"]) - 1)
	var values := PackedInt32Array()
	values.resize(count)
	var peak := 0
	for i in count:
		var p := data_at + i * width
		var value := bytes.decode_s16(p) if width == 2 else (bytes.decode_u8(p) | (bytes.decode_u8(p + 1) << 8) | (bytes.decode_s8(p + 2) << 16))
		values[i] = absi(value)
		peak = maxi(peak, absi(value))
	for i in count:
		if values[i] * 100 > peak:
			out["lead"] = float(i) / float(out["rate"])
			break
	out["peak"] = float(peak) / float(full)
	return out


## 1, 8 with 3304c221 (task 47.7, the generated sounds; the lead): every sound file of the
## game - game/audio/sfx/<group>/<id>_<nn>.wav, the groups hero, drum, enemies, world, ui,
## psychosis, ambience; an id's files _01 to _NN, none missing, six at most; the player plays
## as many variants as there are files (§13.3), the 18 of §13.8 each one at least. Each WAV
## 48 kHz, mono, 16 bit, its peak at -1 dBFS; its attack in the first frame but a loop's and a
## rising one's (a windup's hum, a mark, a whistle: EnemySfx's LOOPS and MARKS, the cursed
## chamber's loop, «whistle» ids, RISING). Each recorded: a generated one in assets/audio/SOURCES_47*.csv
## (its prompt) and no copy of it in assets/audio; a Freesound recording kept (brute_armor_break)
## in SOURCES.csv, CC0.
func test_the_sound_files_by_13_1() -> bool:
	var root := _root()
	var generated := {}
	var recorded := {}
	var sources := DirAccess.get_files_at(root.path_join("assets/audio"))
	check(Array(sources).any(func(f: String) -> bool: return f.begins_with("SOURCES_47") and f.ends_with(".csv")), "§13.1 (3304c221) assets/audio/SOURCES_47*.csv is there")
	for name: String in sources:
		if not name.ends_with(".csv"):
			continue
		var csv := FileAccess.open(root.path_join("assets/audio").path_join(name), FileAccess.READ)
		if csv == null:
			continue
		var head := csv.get_csv_line()
		var license := head.find("license")
		var prompt := head.find("prompt")
		while not csv.eof_reached():
			var row := csv.get_csv_line()
			if row.is_empty() or row[0].is_empty():
				continue
			if name.begins_with("SOURCES_47"):
				generated[row[0]] = row[prompt] if prompt >= 0 and row.size() > prompt else ""
			elif license >= 0 and row.size() > license:
				recorded[row[0].trim_prefix("assets/audio/")] = row[license]
	var groups := ["hero", "drum", "enemies", "world", "ui", "psychosis", "ambience"]
	var counts := {}
	var files := 0
	var sfx := root.path_join("game/audio/sfx")
	for group: String in DirAccess.get_directories_at(sfx):
		check(groups.has(group), "§13.1 (3304c221) a group of the rule: %s" % group)
		for file: String in DirAccess.get_files_at(sfx.path_join(group)):
			if not file.ends_with(".wav"):
				continue
			var cut := file.get_basename().rfind("_")
			var id := file.get_basename().left(cut)
			var nn := file.get_basename().substr(cut + 1)
			check(cut > 0 and nn.is_valid_int() and nn.length() == 2, "§13.1 %s/%s is <id>_<nn>.wav" % [group, file])
			if not nn.is_valid_int():
				continue
			var key := "%s/%s" % [group, id]
			if not counts.has(key):
				counts[key] = []
			(counts[key] as Array).append(int(nn))
			files += 1
			var rel := "%s/%s" % [group, file]
			var wav := _wav(sfx.path_join(rel))
			check(int(wav["rate"]) == 48000 and int(wav["channels"]) == 1 and int(wav["bits"]) == 16, "§13.1 %s: 48 kHz mono 16 bit (%d Hz, %d ch, %d bit)" % [rel, wav["rate"], wav["channels"], wav["bits"]])
			check_near(linear_to_db(maxf(float(wav["peak"]), 0.000001)), -1.0, "§13.1 %s: the peak at -1 dBFS" % rel, 0.2)
			if not _rising_or_loop(StringName(id)):
				check(float(wav["lead"]) >= 0.0 and float(wav["lead"]) < 1.0 / 60.0, "§13.1 %s: it starts in the first frame (%.1f ms of silence)" % [rel, float(wav["lead"]) * 1000.0])
			if generated.has(rel):
				check(not String(generated[rel]).is_empty(), "§13.1 %s: its prompt in SOURCES_47" % rel)
				# A copy is the same bytes: an old recording left under its name is no copy of it.
				var copy := root.path_join("assets/audio").path_join(rel)
				check(not (FileAccess.file_exists(copy) and FileAccess.get_file_as_bytes(copy) == FileAccess.get_file_as_bytes(sfx.path_join(rel))), "§13.1 (3304c221) %s generated: no copy in assets/audio" % rel)
			else:
				check(recorded.has(rel), "§13.1 %s recorded: in SOURCES_47*.csv or, a Freesound recording, SOURCES.csv" % rel)
				if recorded.has(rel):
					check(String(recorded[rel]).begins_with("CC0"), "§13.10 %s: a recording CC0 (%s)" % [rel, recorded[rel]])
	check(files > 0, "control: the sound files read: %d" % files)
	# The game's own player (a live SfxPlayer): the variants it loads for a sound.
	var player := SfxPlayer.new()
	tree.root.add_child(player)
	await frames(1)
	for key: String in counts:
		var numbers: Array = counts[key]
		numbers.sort()
		var whole := numbers.size() <= 6 and numbers == range(1, numbers.size() + 1)
		check(whole, "§13.1 (3304c221) %s: its files _01.._NN, none missing, six at most: %s" % [key, numbers])
		var id := StringName(key.get_slice("/", 1))
		# Every table the player knows (its own, the second list's, the enemies'), a sound of its own files.
		var row := SfxPlayer.entry(id)
		check(not row.is_empty(), "not in the rules: %s - a file of a sound the game has no id for" % key)
		if not row.is_empty() and StringName(row[6]) == id:
			check_eq(player.streams_of(id).size(), numbers.size(), "§13.1, §13.3 %s: the player takes as many variants as files" % key)
	player.queue_free()
	await frames(1)
	for name: String in _table():
		var key := "%s/%s" % [_table()[name][0], name]
		check(counts.has(key), "§13.8 %s: a file at least" % key)
	return true


## A loop's or a rising sound's id - no attack in the first frame asked (§13.1 of 3304c221).
static func _rising_or_loop(id: StringName) -> bool:
	if id == &"cursed_next" or String(id).ends_with("_loop") or String(id).contains("whistle"):
		return true
	# The rising ones the lead named (29be3478), or the code's own list once it holds one.
	for path: String in ["res://audio/sfx_player.gd", "res://audio/enemy_sfx.gd"]:
		var listed: Variant = (load(path) as Script).get_script_constant_map().get("RISING", null)
		if listed is Array and (listed as Array).has(id):
			return true
	if RISING.has(id):
		return true
	var table: Dictionary = (load("res://audio/enemy_sfx.gd") as Script).get_script_constant_map().get("SOUNDS", {})
	if not table.has(id):
		return false
	var group: StringName = (table[id] as Array)[3]
	return group == &"loops" or group == &"marks"


## 8: the hero's and the drum's events in the loop play their sounds.
func test_the_events_of_the_hero_and_the_drum() -> bool:
	await _setup(11101)
	var bag := await _enemy(&"creep", _centre + Vector3.RIGHT * 1.5)
	await _ready_drum()
	# A swing at nothing, then one that hits.
	aim(Vector3.LEFT)
	var swing := _count("fist_swing")
	var hit := _count("fist_hit")
	await tap(&"punch")
	await game_seconds(0.5)
	check_eq(_count("fist_swing") - swing, 1, "§13.8 a swing: fist_swing")
	check_eq(_count("fist_hit") - hit, 0, "§13.8 a miss: no fist_hit")
	aim(Vector3.RIGHT)
	swing = _count("fist_swing")
	hit = _count("fist_hit")
	await tap(&"punch")
	await game_seconds(0.5)
	check_eq(_count("fist_swing") - swing, 1, "§13.8 a swing that hits: fist_swing")
	check_eq(_count("fist_hit") - hit, 1, "§13.8 the fist hit a creep: fist_hit")
	# The charged strike: fist_hit and the shot's sound; the drum recharges then.
	bag.global_position = _centre + Vector3.RIGHT * 1.5
	bag.clear_knockback()
	await game_seconds(0.6)
	await _ready_drum()
	hit = _count("fist_hit")
	var shot := _count("shot_wave")
	var uncharged := _count("strike_uncharged")
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(_count("shot_wave") - shot, 1, "§13.8 the wave's shot: shot_wave")
	check_eq(_count("fist_hit") - hit, 1, "§13.8 the charged strike: fist_hit with the shot")
	check_eq(_count("strike_uncharged") - uncharged, 0, "§13.8 the charged strike: no strike_uncharged")
	# Charging: a swing that hits ticks; the drum ready rings.
	bag.global_position = _centre + Vector3.RIGHT * 1.5
	bag.clear_knockback()
	await physics_frames(2)
	var tick := _count("charge_tick")
	await tap(&"punch")
	await game_seconds(0.4)
	check_eq(_count("charge_tick") - tick, 1, "§13.8 a swing that charged the drum: charge_tick")
	check(float(_files().call(&"level", &"charge_tick")) < float(_files().call(&"level", &"fist_hit")), "§13.8 charge_tick quieter than the rest")
	var ready := _count("drum_ready")
	drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)
	check_eq(_count("drum_ready") - ready, 1, "§13.8 the drum charged: drum_ready")
	# Uncharged: strike_uncharged.
	await tap(&"grab")
	await game_seconds(0.5)
	bag.global_position = _centre + Vector3.RIGHT * 1.5
	bag.clear_knockback()
	await game_seconds(1.3)
	uncharged = _count("strike_uncharged")
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(_count("strike_uncharged") - uncharged, 1, "§13.8 the uncharged strike: strike_uncharged")
	# The dash: its tear as he vanishes; 8g.14, the click as he reappears at its end.
	var dash := _count("dash")
	var appear := _count(APPEAR) if _table().has(APPEAR) else 0
	Input.action_press(&"dash")
	var began := false
	var ended := false
	for i in 40:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing() and not began:
			began = true
			check_eq(_count("dash") - dash, 1, "§13.8/§8g.14 the dash: dash as he vanishes")
			if _table().has(APPEAR):
				check_eq(_count(APPEAR) - appear, 0, "§8g.14 no click while he is gone")
		elif began and not player.is_dashing():
			ended = true
			break
	Input.action_release(&"dash")
	check(began and ended, "control: a dash made")
	await physics_frames(2)
	if _table().has(APPEAR):
		check_eq(_count(APPEAR) - appear, 1, "§8g.14 the dash's end: dash_appear, once")
	await game_seconds(0.4)
	check_eq(_count("dash") - dash, 1, "§13.8 the dash: dash once")
	var hurt := _count("hurt")
	player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, bag))
	await physics_frames(2)
	check_eq(_count("hurt") - hurt, 1, "§13.8 the hero hurt: hurt")
	await finish()
	return true


## 8: a passive's misfire (misfire and the strike after it), Q, the cursed chamber's
## loop under the hammer and its shot.
func test_the_misfire_q_and_the_cursed_chamber() -> bool:
	await _setup(11102)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	drum.install(1, &"kinetic")
	await physics_frames(2)
	await _ready_drum()
	# The wave fired: the passive is next.
	await tap(&"grab")
	await game_seconds(0.5)
	await _ready_drum()
	var misfire := _count("misfire")
	var uncharged := _count("strike_uncharged")
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(_count("misfire") - misfire, 1, "§13.8 the passive's misfire: misfire")
	check_eq(_count("strike_uncharged") - uncharged, 1, "§13.8 the strike after the misfire: strike_uncharged")
	# The wave and «Кинетик» unseal the cursed chamber: it is next; the misfire's 1.2 s waited.
	await game_seconds(1.3)
	await _ready_drum()
	check_eq(drum.drum.shot_chamber(true), 6, "control: the cursed chamber under the hammer")
	await physics_frames(3)
	check(bool(_files().call(&"is_loop_on")), "§13.8 the cursed chamber under the hammer: cursed_next on, looped")
	var cursed := _count("cursed_shot")
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(_count("cursed_shot") - cursed, 1, "§13.8 the cursed shot: cursed_shot")
	check(not bool(_files().call(&"is_loop_on")), "§13.8 cursed_next off at the shot")
	# On to the cursed chamber again by Q (q_spin each), then turned past by Q: off at the turn.
	var spins := _count("q_spin")
	for k in 4:
		await _ready_drum()
		if drum.drum.shot_chamber(true) == 6:
			break
		await tap(&"drum_click")
		await game_seconds(0.5)
	check(_count("q_spin") - spins >= 1, "§13.8 Q: q_spin")
	await _ready_drum()
	await physics_frames(3)
	check(bool(_files().call(&"is_loop_on")), "control: cursed_next on again")
	spins = _count("q_spin")
	await tap(&"drum_click")
	await physics_frames(3)
	check_eq(_count("q_spin") - spins, 1, "§13.8 Q: q_spin")
	check(not bool(_files().call(&"is_loop_on")), "§13.8 cursed_next off at the turn")
	await finish()
	return true


## 8: the enemies' - the spawning mark 0.7 s before the enemy, a creep's death, a
## shooter's burst once a burst, the armoured brute (armour_hit, not fist_hit), the
## armour broken. 7: by position.
func test_the_events_of_the_enemies_by_position() -> bool:
	await _setup(11103)
	var marks := _count("spawn_mark")
	knob(&"wave/spawn_telegraph", 0.7)
	await physics_frames(1)
	# The wave director's own spawn with the telegraph of 0.7 s: the mark, the creep 0.7 s on.
	var spawned: Node = waves.call(&"_spawn_enemy", ROLE_SCENES[&"creep"], _centre + Vector3.BACK * 5.0, false)
	var mark_at := clock.now
	check_eq(_count("spawn_mark") - marks, 1, "§13.8 the mark of a spawn: spawn_mark")
	var until := clock.now + 2.0
	while clock.now < until and spawned != null and is_instance_valid(spawned) and not (spawned as Enemy).is_active():
		await physics_frames(1)
	check_near(clock.now - mark_at, 0.7, "§13.8 the mark 0.7 s before the enemy", 3.0 * TICK)
	var deaths_now := _count("creep_death")
	kill(spawned)
	await physics_frames(2)
	check_eq(_count("creep_death") - deaths_now, 1, "§13.8 a creep's death: creep_death")
	var last: Dictionary = _files().call(&"last_played")
	check(bool(last.get("positional", false)), "§13.7 a creep's death by position")
	# §13.8 (the lead, 47.7, 9dc7af0a): the shock-worker's death a creep's, creep_death.
	var shock: Enemy = (load("res://enemies/shock.tscn") as PackedScene).instantiate()
	shock.setup(null, arena.nav)
	shock.position = _centre + Vector3.BACK * 4.0
	waves.add_child(shock)
	waves.call(&"_track", shock)
	await physics_frames(3)
	deaths_now = _count("creep_death")
	kill(shock)
	await physics_frames(2)
	check_eq(_count("creep_death") - deaths_now, 1, "§13.8 (47.7) a shock-worker's death: creep_death")
	# §13.8 (47.7, 9dc7af0a: priority 2's files came): a phantom's death its own, phantom_death -
	# the phantom shooter too; not a creep's any more.
	var phantom: Enemy = (load("res://enemies/phantom_shooter.tscn") as PackedScene).instantiate()
	phantom.setup(null, arena.nav)
	phantom.position = _centre + Vector3.BACK * 4.0
	waves.add_child(phantom)
	waves.call(&"_track", phantom)
	await physics_frames(3)
	deaths_now = _count("creep_death")
	var phantoms_now := _count("phantom_death")
	kill(phantom)
	await physics_frames(2)
	check_eq(_count("phantom_death") - phantoms_now, 1, "§13.8 (47.7) a phantom's death: its own phantom_death")
	check_eq(_count("creep_death") - deaths_now, 0, "§13.8 (47.7) a phantom's death no creep_death now")
	# The shooter: one burst, one sound.
	knob(&"shooter/rivet_damage", 0.0)
	var shooter := await _enemy(&"shooter", _centre + Vector3.FORWARD * 8.0)
	shooter.setup(player, arena.nav)
	var bursts := _count("shooter_burst")
	var waited := clock.now + 12.0
	while clock.now < waited and _count("shooter_burst") == bursts:
		await physics_frames(1)
	await game_seconds(1.2)
	check_eq(_count("shooter_burst") - bursts, 1, "§13.8 one burst (6 rivets): shooter_burst once")
	shooter.queue_free()
	# The armoured brute: armour_hit, not fist_hit; then broken - armour_break.
	var brute := await _enemy(&"brute", _centre + Vector3.RIGHT * 1.7)
	await physics_frames(2)
	var armour_hit := _count("brute_armor_hit")
	var fist_hit := _count("fist_hit")
	await tap(&"punch")
	await game_seconds(0.4)
	check_eq(_count("brute_armor_hit") - armour_hit, 1, "§13.8 the fist on the armoured brute: brute_armor_hit")
	check_eq(_count("fist_hit") - fist_hit, 0, "§13.8 not fist_hit on the armour")
	check(bool((_files().call(&"last_played") as Dictionary).get("positional", false)), "§13.7 the brute's armour by position")
	var armour_break := _count("brute_armor_break")
	await _ready_drum()
	brute.global_position = _centre + Vector3.RIGHT * 3.0
	brute.clear_knockback()
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(_count("brute_armor_break") - armour_break, 1, "§13.8 the armour broken (by the wave): brute_armor_break")
	await finish()
	return true


## 3: 100 plays of fist_hit - never the same variant twice in a row, all four, pitch
## 0.95-1.05, level +-1.5 dB, a spread. 7: the hero's sounds not by position.
## §13.4 (49.P1, 26a63dfe; code 0c1f51fb): a fist's blow is a fight's sound - it plays 2 dB under
## its level (`audio/fight_db` -2); the spread +-1.5 dB round that.
func test_the_variants() -> bool:
	await _setup(11104)
	var files := _files()
	var level := float(files.call(&"level", &"fist_hit"))
	var level_db := linear_to_db(level) if level > 0.0 else 0.0
	var previous := -1
	var seen := {}
	var pitches := {}
	var plays := 0
	var guard := 0
	while plays < 100 and guard < 5000:
		guard += 1
		if not bool(files.call(&"play", &"fist_hit")):
			await physics_frames(2)
			continue
		plays += 1
		var last: Dictionary = files.call(&"last_played")
		var variant := int(last.get("variant", -1))
		check(variant != previous, "§13.3 never the same variant twice in a row (%d)" % variant)
		previous = variant
		seen[variant] = true
		var pitch := float(last.get("pitch", 0.0))
		check(pitch >= 0.95 - 0.0001 and pitch <= 1.05 + 0.0001, "§13.3 pitch within 5 %%: %.3f" % pitch)
		pitches[snappedf(pitch, 0.001)] = true
		var db := float(last.get("db", 0.0))
		check(absf(db - level_db - FIGHT_DB) <= 1.5 + 0.0001 or absf(db - FIGHT_DB) <= 1.5 + 0.0001, "§13.3 level within 1.5 dB of its level %.2f, 2 dB under it in a fight (§13.4, 49.P1): %.2f" % [level_db, db])
		check(not bool(last.get("positional", true)), "§13.7 the hero's sound not by position")
		await physics_frames(1)
	# §13.1 of 3304c221: as many variants as there are files (3-4 after the author's remake).
	var count := (files.call(&"streams_of", &"fist_hit") as Array).size()
	check(count >= 2, "control: fist_hit has variants: %d" % count)
	check_eq(seen.size(), count, "§13.3 all %d variants of fist_hit come" % count)
	check(pitches.size() > 10, "§13.3 the pitch spreads")
	await finish()
	return true


## 4: 8 creep deaths, 6 fist hits, 5 bursts a tick or two apart, all overlapping:
## no more than 4, 3 and 2 at once, and that many do play.
func test_the_limits() -> bool:
	await _setup(11105)
	var files := _files()
	for row: Array in [[&"creep_death", 8, 4], [&"fist_hit", 6, 3], [&"shooter_burst", 5, 2]]:
		var most := 0
		for i in int(row[1]):
			if POSITIONAL.has(String(row[0])):
				files.call(&"play", row[0], _centre + Vector3.RIGHT * float(i))
			else:
				files.call(&"play", row[0])
			most = maxi(most, int(files.call(&"playing", row[0])))
			await physics_frames(2)
		check(most <= int(row[2]), "§13.4 at most %d of %s at once: %d" % [row[2], row[0], most])
		check_eq(most, int(row[2]), "§13.4 and %d do play together" % row[2])
		await game_seconds(3.0)
	await finish()
	return true


## 5: the hit's sound in the frame of the hit; a drum's shot ducks the rest 0.15 s.
func test_the_weight_the_hit_s_frame_and_the_duck() -> bool:
	await _setup(11106)
	var bag := await _enemy(&"creep", _centre + Vector3.RIGHT * 1.5)
	var from := enemy_hits.size()
	var hit := _count("fist_hit")
	await tap(&"punch")
	var hit_tick := -1.0
	var sound_tick := -1.0
	for i in 30:
		await physics_frames(1)
		if hit_tick < 0.0 and enemy_hits.size() > from:
			hit_tick = clock.now
		if sound_tick < 0.0 and _count("fist_hit") > hit:
			sound_tick = clock.now
	check(hit_tick > 0.0 and sound_tick > 0.0, "control: the hit and its sound")
	check_near(sound_tick, hit_tick, "§13.5 the hit's sound in the hit's frame", 0.0001)
	await game_seconds(0.5)
	bag.global_position = _centre + Vector3.RIGHT * 1.5
	await _ready_drum()
	var shot := _count("shot_wave")
	await tap(&"grab")
	var duck_from := -1.0
	var duck_to := -1.0
	for i in 60:
		await physics_frames(1)
		var ducking := bool(_files().call(&"is_ducking"))
		if ducking and duck_from < 0.0:
			duck_from = clock.now
		if duck_from > 0.0 and not ducking and duck_to < 0.0:
			duck_to = clock.now
	check(_count("shot_wave") > shot, "control: the shot")
	check(duck_from > 0.0 and duck_to > 0.0, "§13.5 the shot ducks the rest")
	if duck_from > 0.0 and duck_to > 0.0:
		check_near(duck_to - duck_from, 0.15, "§13.5 for 0.15 s", 2.0 * TICK)
	await finish()
	return true


## 2: the buses; 6: psychosis - none below 40, reverb from 40, the chorus too from 70,
## the low pass in a breakdown; 9: the synth off, an event with no file silent.
func test_the_buses_psychosis_and_the_synth_off() -> bool:
	await _setup(11107)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	var parent_of := {}
	for i in AudioServer.bus_count:
		parent_of[AudioServer.get_bus_name(i)] = AudioServer.get_bus_send(i)
	# Rules 8н.4 (task 19, e0adc9d; game-developer2): the UI bus Master's child, not SFX's -
	# the slider of the effects would mute the interface. With his settings' volume in the
	# code (§13.2 changed).
	var ui_parent := &"Master"
	for row: Array in [[&"Music", &"Master"], [&"SFX", &"Master"], [&"Ambience", &"Master"], [&"Hero", &"SFX"], [&"Enemies", &"SFX"], [&"World", &"SFX"], [&"UI", ui_parent]]:
		check_eq(parent_of.get(row[0], &""), row[1], "§13.2 (§8н.4) the bus %s goes to %s" % row)
	var buses := global_script(&"AudioBuses")
	for row: Array in [[30.0, [false, false, false]], [45.0, [true, false, false]], [75.0, [true, true, false]]]:
		drum.call(&"set_psychosis_total", float(row[0]))
		await physics_frames(3)
		check_eq(buses.call(&"psychosis_effects"), row[1], "§13.6 psychosis %.0f: [reverb, chorus, low pass]" % row[0])
	drum.call(&"set_psychosis_total", 100.0)
	await physics_frames(3)
	var fx: Array = buses.call(&"psychosis_effects")
	check(fx.size() == 3 and bool(fx[2]), "§13.6 the breakdown: the low pass (%s)" % [fx])
	await game_seconds(5.5)
	check_eq(buses.call(&"psychosis_effects"), [true, true, false], "§13.6 after the breakdown (70): by psychosis again")
	var audio := main.get_node(^"AudioDirector")
	check(not bool(audio.call(&"synth_on")), "§13.9 the synth off (audio/synth 0)")
	await finish()
	return true


## 8, the row of brute_armor_hit (the lead's decision in task 47.7, d1db6a5d): any
## blow of the fists on intact armour, the strong strike too, plays brute_armor_hit
## alone - no fist_hit, no strike_uncharged; the strong strike never sounds twice.
## The strike here uncharged (the drum spent first, far from the brute), so the
## armour holds: a charged one breaks it with its shot.
func test_the_strong_strike_on_intact_armour() -> bool:
	await _setup(11108, {&"brute/armored_share": 1.0})
	# The drum spent before any brute is near: it fires only with a live enemy in
	# the fight (DrumController.can_act), so a creep stands far off, out of the
	# shot's reach; a throw's chamber takes a second press (its aim, then the throw).
	var decoy := await _enemy(&"creep", _centre + Vector3.LEFT * 9.0)
	for i in 3:
		if not drum.is_ready():
			break
		aim(Vector3.LEFT)
		await tap(&"grab")
		await game_seconds(1.3)
	check(not drum.is_ready(), "control: the drum spent - the next strike uncharged")
	if is_instance_valid(decoy):
		decoy.queue_free()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var brute := await _enemy(&"brute", _centre + Vector3.RIGHT * 1.7)
	var armour := brute.guard_of(BruteArmor) as BruteArmor
	check(armour != null and armour.is_intact(), "control: the loop's brute wears intact armour")
	var struck := [0]
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == brute and hit.tag == Strike.TAG:
			struck[0] += 1
	Events.enemy_hit.connect(on_hit)
	var ids: Array[String] = ["brute_armor_hit", "fist_hit", "strike_uncharged"]
	var before := {}
	for id in ids:
		before[id] = _count(id)
	await tap(&"grab")
	await game_seconds(0.5)
	Events.enemy_hit.disconnect(on_hit)
	check_eq(struck[0], 1, "control: the strong strike landed on the brute")
	check(armour != null and armour.is_intact(), "control: the uncharged strike leaves the armour whole")
	check_eq(_count("brute_armor_hit") - int(before["brute_armor_hit"]), 1, "§13.8 (47.7) the strong strike on intact armour: brute_armor_hit")
	check_eq(_count("fist_hit") - int(before["fist_hit"]), 0, "§13.8 (47.7) the strong strike on intact armour: no fist_hit")
	check_eq(_count("strike_uncharged") - int(before["strike_uncharged"]), 0, "§13.8 (47.7) the strong strike on intact armour: no strike_uncharged")
	await finish()
	return true


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null
