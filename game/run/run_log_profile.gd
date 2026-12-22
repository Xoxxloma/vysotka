## Task 63.3 (rules §12.7; the critic's audit .logs/critic/t63/report.md, section 4): what the
## player's profile needs of a run - the room's counters R1-R7 into its record (held, by_tag,
## dash, blocked, attacks, sec, swings_hit_recharging, drum_denied) and the events E1-E9 of
## the room, one line a room in its own file `run_<stamp>_seed<seed>_ev.jsonl` beside the
## run's (written as the room closes, never again; no tabs). The first line of that file is
## its head: the format and each stream's columns; a room's line {level, room, codes, rows}:
## `codes` the words new since the line before (a code in a row is its place in all the
## codes so far, from 0), `rows` {stream: [[...], ...]}. Times are the run's game seconds.
## RunLog holds it (RunLog._profile): its tick, its record merged, the room closed. It only
## listens. No class_name: preload("res://run/run_log_profile.gd").
extends RefCounted

const FORMAT := 3
const EV_SUFFIX := "_ev.jsonl"
## Each stream's columns (the head's "cols"). A code column holds a number of `codes`.
const COLS: Dictionary = {
	"fist": ["t", "tag", "damage", "base", "mult", "overkill", "crit", "role", "stunned", "guard", "swing"],
	"swing": ["t", "third", "hits", "near_miss"],
	"dash": ["t0", "t1", "length", "through", "ahead", "near_end", "near_start", "charges_left"],
	"strike": ["t", "hits", "damage", "near_out", "torsion", "crowd"],
	"hit_in": ["t", "attack", "raw", "to_hp", "to_armor", "by", "hp_after", "nearest", "within_4m", "to_striker", "in_windup"],
	"shot": ["t", "module", "cooldown", "psychosis", "floor", "nearest", "within_2m", "within_3m", "crowd"],
	"psy": ["t", "psychosis", "floor"],
	"heal": ["t", "source", "amount"],
	"breakdown": ["t"],
	"try": ["t", "attack", "dist"],
	# Task 63.4 (the critic): the hero's blows that are not his fists' (the drum, its fire,
	# the augments, the trophies, a throw) - with their time, for the cards of a window.
	"blow": ["t", "tag", "damage", "overkill", "role"],
	# §8яш.1 (task 64.10): a wall's blow and one flown into another (both bodies).
	"slam": ["t", "tag", "damage", "role", "by_hero"],
	# Task 66.10а (the wheel's probe, `drum/wheel`): a click of the wheel - by Q (1) or by
	# itself (0), the chamber that stood, how long, F's shots on it.
	"click": ["t", "q", "module", "stood", "shots"],
}
## §8яш.1: the room's slams by the blow's tag - [count, damage]: a wall, the flier
## into another enemy, the one it flew into.
const SLAM_TAGS: Array[String] = ["wall", "bump", "bumped"]
## hit_in's "by": what took the blow (R4's words too).
const BY_HEALTH := 0
const BY_CASING := 1
const BY_SCREEN := 2
const BY_IFRAMES := 3
const BLOCKED := {BY_CASING: "casing", BY_SCREEN: "screen"}
## R6's edges: psychosis over the floor, psychosis (the number, no meta's shift), the
## nearest enemy (m), the hero's health (a share of the most).
const OVER_FLOOR_EDGES: Array[float] = [10.0, 20.0, 40.0, 60.0]
const PSY_EDGES: Array[float] = [20.0, 40.0, 60.0, 80.0]
const NEAREST_EDGES: Array[float] = [2.0, 4.0, 8.0]
const HP_EDGES: Array[float] = [0.3, 0.5]
## The hero stands still under this speed, m/s.
const STILL_SPEED := 0.3
## A swing's near miss: an enemy in its arc this far beyond its reach.
const NEAR_MISS := 0.9
const PSY_EVERY := 1.0
const CROWD := 12
## A strike's hits counted this long after it came out, s.
const STRIKE_WINDOW := 0.15
## R1's scales: the knobs the cards change.
const SCALES: Dictionary = {
	"fists_damage": &"fists/damage_scale", "crit_chance": &"crit/chance", "crit_mult": &"crit/mult",
	"taken_scale": &"player/damage_taken_scale", "dash_charges": &"player/dash_charges", "fists_range": &"fists/range",
}
## Task 65.3 (the critic): E1 holds the fists' own blows only - the series' punch (no
## tag), the finisher, the strike out of a dash, the strong strike. The hero's other
## melee blows (a wall's, a body's into a body, «Туполин»'s, a thing's) go to the blow
## stream: their base is no fist's.
const FIST_TAGS: Array[StringName] = [&"", &"punch", &"finisher", &"dash_strike", &"strike"]
## Each blow's base damage by its tag (E1's "base"); the series' punch otherwise.
const BASE_BY_TAG: Dictionary = {&"finisher": &"fists/finisher_damage", &"strike": &"strike/solo_damage", &"dash_strike": &"player/dash_strike_damage"}
## An attempt (R5, E9): the enemy's State as it enters it -> its attack's word (the
## second half of RunLog.attack_of's "<role>_<attack>": the jumper's landing is its
## hit's kind, "area"); "" none.
const TRIES: Dictionary = {
	"TELEGRAPH": "circle", "PISTON": "piston", "CHARGE_WINDUP": "charge", "GRAB_WINDUP": "grab",
	"LEAP_WINDUP": "leap", "AIM": "rivet", "LEAP": "area", "LIT": "kamikaze_blast", "LUNGE": "lunge",
}

## Task 63.4: the Trio's blows whose hits carry another tag (the rest - its own name).
const BOSS_HIT_OF: Dictionary = {&"knives": "knife", &"collapse": "chunk"}

## Script -> its State enum (its base's), for _state_name.
static var _enums: Dictionary = {}

var l: RunLog
var _room: Dictionary = {}
var _rows: Dictionary = {}
var _codes: Dictionary[String, int] = {}
var _new_codes: Array[String] = []
## The last line written (tests read it) and how many bytes the file has.
var last_line: String = ""
var ev_bytes: int = 0
var _ev_path: String = ""
var _held_taken: bool = false
## Enemy instance id -> its State's name at the last look; its health then.
var _states: Dictionary[int, String] = {}
var _hp_seen: Dictionary[int, float] = {}
var _brigade_throws: int = -1
var _swings: int = 0
var _dash: Dictionary = {}
var _strike_row: Array = []
var _strike_at: float = -INF
## Task 63.4: the strong strike's blows land before Strike.struck says it came out -
## their damage gathered here goes into the row struck opens.
var _strike_pending: float = 0.0
var _next_psy: float = 0.0
var _hp_was: float = -1.0
var _healed_by_room: float = 0.0
var _fists: Fists
var _strike: Strike
var _loop: PsychosisLoop


func _init(host: RunLog) -> void:
	l = host
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_hit.connect(_on_player_hit)
	Events.hit_blocked.connect(_on_hit_blocked)
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_denied.connect(_on_drum_denied)
	Events.wall_slammed.connect(_on_wall_slammed)
	# Methods, no lambdas: a lambda on Events would keep this part (and its dead log) alive.
	Events.player_healed.connect(_on_healed)
	begin_room()


## A room's counts anew (RunLog._close_room, after its record took them).
func begin_room() -> void:
	_room = {
		"by_tag": {}, "dash": {"done": 0, "no_charge": 0, "busy": 0},
		"blocked": {"casing": [0, 0.0], "screen": [0, 0.0], "iframes": 0}, "attacks": {},
		"sec": {
			"fight": 0.0, "over_floor": [0.0, 0.0, 0.0, 0.0, 0.0], "psy": [0.0, 0.0, 0.0, 0.0, 0.0],
			"nearest": [0.0, 0.0, 0.0, 0.0], "still": 0.0, "hp": [0.0, 0.0, 0.0], "drum_ready": 0.0,
		},
		"swings_hit_recharging": 0, "drum_denied": 0, "slams": {},
	}
	for tag in SLAM_TAGS:
		_room["slams"][tag] = [0, 0.0]
	_rows = {}
	for stream: String in COLS:
		_rows[stream] = []
	_held_taken = false
	_next_psy = 0.0
	_dash = {}
	_strike_row = []
	_strike_pending = 0.0


## The room's counters for its record (RunLog._room_record): R1-R7, rounded.
func room_record() -> Dictionary:
	var out := _room.duplicate(true)
	var sec: Dictionary = out["sec"]
	for key: String in sec:
		sec[key] = _rounded(sec[key])
	for tag: String in out["by_tag"]:
		out["by_tag"][tag] = _rounded(out["by_tag"][tag])
	for what: String in BLOCKED.values():
		out["blocked"][what] = _rounded(out["blocked"][what])
	for tag: String in out["slams"]:
		out["slams"][tag] = _rounded(out["slams"][tag])
	return out


## The room closed: its line into the events' file; the next room's counts anew.
func close_room() -> void:
	_close_strike()
	var line := JSON.stringify({"level": l.level_now, "room": l.room_number, "codes": _new_codes.duplicate(), "rows": _rows}, "", false)
	_new_codes.clear()
	last_line = line
	_append(line)
	begin_room()


## A new run: its codes and its file anew.
func begin_run() -> void:
	_codes.clear()
	_new_codes.clear()
	_ev_path = ""
	ev_bytes = 0
	last_line = ""
	_states.clear()
	_hp_seen.clear()
	_brigade_throws = -1
	_swings = 0
	_hp_was = -1.0
	begin_room()


## The events' file of the run's: run_..._ev.jsonl ("" none written).
func ev_path() -> String:
	return l.file_path().trim_suffix(".json") + EV_SUFFIX if not l.file_path().is_empty() else ""


func _append(line: String) -> void:
	var path := ev_path()
	if path.is_empty():
		return
	var head := ""
	if path != _ev_path:
		_ev_path = path
		head = JSON.stringify({"ev_format": FORMAT, "seed": l.run_seed, "started_at": str(l.header.get("started_at", "")), "cols": COLS}, "", false) + "\n"
		ev_bytes = 0
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) and head.is_empty() else FileAccess.WRITE)
	if file == null:
		push_warning("RunLog: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	file.seek_end()
	file.store_string(head + line + "\n")
	ev_bytes = file.get_position()
	file.close()


# --- every tick --------------------------------------------------------------------

## One step of the room (RunLog.advance): R1 at its first, R5's attempts, R6, E7, E8.
func tick(delta: float, fighting: bool) -> void:
	_bind()
	if not _held_taken:
		_held_taken = true
		_room["held"] = _held()
	var enemies := l.metrics.enemies_on_their_feet()
	_look_at_enemies(enemies)
	_count_brigade()
	_count_dash_press()
	if is_instance_valid(l.hero_health):
		_heal_rows()
	if fighting:
		_count_seconds(delta, enemies)
	if l.clock_sec + 0.0001 >= _next_psy and is_instance_valid(l.drum_controller):
		_next_psy = l.clock_sec + PSY_EVERY
		_row("psy", [l.clock_sec, l.drum_controller.psychosis_total(), l.drum_controller.psychosis_floor()])
	if not _strike_row.is_empty() and l.clock_sec - _strike_at > STRIKE_WINDOW:
		_close_strike()


func _bind() -> void:
	if not is_instance_valid(l.player_node):
		return
	if not is_instance_valid(_fists):
		_fists = l.player_node.get_node_or_null(RunLog.FISTS_PATH) as Fists
		if _fists != null:
			_fists.swing_started.connect(func() -> void: _swings += 1)
			_fists.swing_resolved.connect(_on_swing_resolved)
	if not is_instance_valid(_strike):
		_strike = l.player_node.get_node_or_null(ModuleEffects.STRIKE_PATH) as Strike
		if _strike != null:
			_strike.struck.connect(_on_struck)
	if not is_instance_valid(_loop) and l.is_inside_tree():
		_loop = PsychosisLoop.of(l.get_tree())
		if _loop != null:
			_loop.breakdown_started.connect(func() -> void: _row("breakdown", [l.clock_sec]))
	if is_instance_valid(l.drum_controller) and not l.drum_controller.wheel_clicked.is_connected(_on_wheel_clicked):
		l.drum_controller.wheel_clicked.connect(_on_wheel_clicked)
	var health := l.hero_health
	if health != null and not health.dodged.is_connected(_on_dodged):
		health.dodged.connect(_on_dodged)


## R1: what the hero holds as the room begins.
func _held() -> Dictionary:
	var run := l.director_node.get(&"run") as RunState if is_instance_valid(l.director_node) else null
	var upgrades := {}
	if run != null:
		# Task 67: each card's level (a rung, a crossing, a perk 1).
		for id: StringName in run.upgrades:
			upgrades[String(id)] = int(run.upgrades[id])
	var chambers: Array = []
	if is_instance_valid(l.drum_controller) and l.drum_controller.drum != null:
		for id in l.drum_controller.drum.module_ids():
			chambers.append([String(id), l.drum_controller.drum.is_overclocked(id)])
	var scales := {}
	for name: String in SCALES:
		scales[name] = RunLog.to_hundredths(_tuned(SCALES[name], 0.0))
	scales["drum_cooldown"] = RunLog.to_hundredths(l.drum_controller.cooldown_total()) if is_instance_valid(l.drum_controller) else 0.0
	return {"upgrades": upgrades, "chambers": chambers, "scales": scales}


## R5 / E9: an enemy entering a State of an attack tried it; their health seen (overkill).
func _look_at_enemies(enemies: Array[Enemy]) -> void:
	for enemy in enemies:
		var id := enemy.get_instance_id()
		if enemy.health != null:
			_hp_seen[id] = enemy.health.hp
		var state := _state_name(enemy)
		if state == _states.get(id, ""):
			continue
		_states[id] = state
		var attack := try_of(enemy, state)
		if not attack.is_empty():
			_tried(attack, Flat.distance(enemy.global_position, l.player_node.global_position) if is_instance_valid(l.player_node) else -1.0)


## `dist`: the enemy's way to the hero as it began (m; -1 unknown): an attempt from afar is
## no dodge (task 63.4, the critic).
func _tried(attack: String, dist: float = -1.0) -> void:
	var pair: Array = _room["attacks"].get_or_add(attack, [0, 0])
	pair[0] = int(pair[0]) + 1
	_row("try", [l.clock_sec, _code(attack), dist])


## The name of `enemy`'s State now ("" none): its script's enum, or its base's (each
## script's looked up once: the frame's cost).
static func _state_name(enemy: Enemy) -> String:
	var value: Variant = enemy.get(&"state")
	if value is not int:
		return ""
	var script := enemy.get_script() as Script
	if not _enums.has(script):
		_enums[script] = _enum_of(script)
	var key: Variant = (_enums[script] as Dictionary).find_key(value)
	return String(key) if key != null else ""


static func _enum_of(script: Script) -> Dictionary:
	while script != null:
		var names: Variant = script.get_script_constant_map().get("State")
		if names is Dictionary:
			return names
		script = script.get_base_script()
	return {}


## The attack `enemy` tries entering State `state` ("<role>_<attack>" as
## RunLog.attack_of names its blow); "" when that State is no attack.
static func try_of(enemy: Enemy, state: String) -> String:
	var attack: String = TRIES.get(state, "")
	if enemy is Creep:
		attack = RunLog.ATTACK_BY_ROLE.get(enemy.role, "lunge") if state == "WINDUP" else ""
	elif enemy is Shooter:
		attack = ("beam" if enemy is Welder else "rivet") if state == "AIM" else ("bottle" if state == "WINDUP" else "")
	elif enemy is Brute:
		attack = "ram" if enemy is Loader and state == "CHARGE_WINDUP" else (attack if state not in ["AIM", "LEAP", "LIT", "LUNGE"] else "")
	elif enemy is Boss:
		attack = {"LUNGE": "lunge", "WINDUP": "windup", "CHARGE": "charge"}.get(state, "")
		# Task 63.4 (the critic): the Trio's attempt by the blow she winds up, named as its
		# hit is (RunLog.attack_of: «boss_<tag>») - boss_mop tried and boss_mop landed.
		var blow := (enemy as Boss).attack
		if not attack.is_empty() and blow != &"":
			attack = BOSS_HIT_OF.get(blow, String(blow))
	elif not (enemy is Jumper and state == "LEAP") and not (enemy is Kamikaze and state == "LIT"):
		attack = ""
	if attack.is_empty() or enemy.role == &"":
		return ""
	return "%s_%s" % [enemy.role, attack]


## R5: the Brigade's billets thrown (Brigade.throws' growth); the tier's boss2.throws.
func _count_brigade() -> void:
	var brigade := l.brigade_now()
	if not is_instance_valid(brigade):
		_brigade_throws = -1
		return
	if _brigade_throws >= 0:
		for throw in maxi(brigade.throws - _brigade_throws, 0):
			_tried("brigade_billet")
	_brigade_throws = brigade.throws
	if l.tier_record.has("boss2"):
		l.tier_record["boss2"]["throws"] = brigade.throws


## R3: a press of the dash with no charge, or while he may not dash (busy).
func _count_dash_press() -> void:
	if not Input.is_action_just_pressed(&"dash") or not is_instance_valid(l.player_node) or not l.player_node.has_method(&"get_dash_charges"):
		return
	if int(l.player_node.call(&"get_dash_charges")) <= 0:
		_room["dash"]["no_charge"] += 1
	elif bool(l.player_node.call(&"is_dashing")) or not bool(l.player_node.get(&"control_enabled")):
		_room["dash"]["busy"] += 1


func _on_healed(amount: float) -> void:
	_healed_by_room += amount


## E8: each rise of his health, the director's heals ("room": a rest, a deal, a card) apart.
func _heal_rows() -> void:
	var hp := l.hero_health.hp
	if _hp_was >= 0.0 and hp > _hp_was + 0.001:
		var gain := hp - _hp_was
		var by_room := minf(_healed_by_room, gain)
		if by_room > 0.0:
			_row("heal", [l.clock_sec, _code("room"), by_room])
		if gain - by_room > 0.001:
			_row("heal", [l.clock_sec, _code("other"), gain - by_room])
	_healed_by_room = 0.0
	_hp_was = hp


## R6: the seconds of the fight by psychosis, the nearest enemy, standing, health, the drum.
func _count_seconds(delta: float, enemies: Array[Enemy]) -> void:
	var sec: Dictionary = _room["sec"]
	sec["fight"] += delta
	if is_instance_valid(l.drum_controller):
		_add_at(sec["over_floor"], OVER_FLOOR_EDGES, l.drum_controller.psychosis_over_floor(), delta)
		_add_at(sec["psy"], PSY_EDGES, l.drum_controller.psychosis_total(), delta)
		if l.drum_controller.can_act():
			sec["drum_ready"] += delta
	var nearest := _nearest(enemies)
	if nearest >= 0.0:
		_add_at(sec["nearest"], NEAREST_EDGES, nearest, delta)
	var body := l.player_node as CharacterBody3D
	if body != null and Vector2(body.velocity.x, body.velocity.z).length() < STILL_SPEED:
		sec["still"] += delta
	if is_instance_valid(l.hero_health) and l.hero_health.max_hp > 0.0:
		_add_at(sec["hp"], HP_EDGES, l.hero_health.hp / l.hero_health.max_hp, delta)


static func _add_at(buckets: Array, edges: Array[float], value: float, delta: float) -> void:
	var at := 0
	while at < edges.size() and value >= edges[at]:
		at += 1
	buckets[at] = float(buckets[at]) + delta


# --- the hero's blows ----------------------------------------------------------------

## R2 / E1: a blow of the hero's or of his things on an enemy (a brute's on its own not).
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.tag == RunLog.SHAFT_TAG or not _by_hero(hit):
		return
	var id := enemy.get_instance_id() if is_instance_valid(enemy) else 0
	var victim := enemy as Enemy
	var left := victim.health.hp if victim != null and victim.health != null else 0.0
	var overkill := maxf(hit.amount - float(_hp_seen.get(id, hit.amount)), 0.0) if left <= 0.0 else 0.0
	_hp_seen[id] = left
	var tag: String = String(hit.tag) if hit.tag != &"" else RunLog.SOURCES.get(hit.kind, RunLog.SOURCE_OTHER)
	var sums: Array = _room["by_tag"].get_or_add(tag, [0, 0.0, 0.0])
	sums[0] = int(sums[0]) + 1
	sums[1] = float(sums[1]) + hit.amount
	sums[2] = float(sums[2]) + overkill
	if hit.kind != HitInfo.KIND_MELEE or not is_instance_valid(l.player_node) or hit.source != l.player_node or not FIST_TAGS.has(hit.tag):
		_row("blow", [l.clock_sec, _code(tag), hit.amount, overkill, _code(RunLog.role_of(enemy))])
		return
	var base := _tuned(BASE_BY_TAG.get(hit.tag, &"fists/damage"), 0.0)
	var guard := 0
	if victim != null:
		guard = 1 if victim.guard_of(BruteArmor) != null else (2 if victim.guard_of(EliteShield) != null else 0)
	_row("fist", [l.clock_sec, _code(tag), hit.amount, base, _tuned(&"fists/damage_scale", 1.0), overkill, int(hit.crit),
		_code(RunLog.role_of(enemy)), int(victim != null and victim.is_stunned()), guard, _swings])
	if hit.tag == Strike.TAG:
		_strike_pending += hit.amount


## §8яш.1: a wall's blow or a body's into a body - whoever pushed.
func _on_wall_slammed(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null:
		return
	var tag := String(hit.tag)
	var sums: Array = _room["slams"].get_or_add(tag, [0, 0.0])
	sums[0] = int(sums[0]) + 1
	sums[1] = float(sums[1]) + hit.amount
	_row("slam", [l.clock_sec, _code(tag), hit.amount, _code(RunLog.role_of(enemy)), int(_by_hero(hit))])


func _by_hero(hit: HitInfo) -> bool:
	if is_instance_valid(l.player_node) and hit.source == l.player_node:
		return true
	return hit.kind == HitInfo.KIND_DRUM or hit.kind == HitInfo.KIND_THROW or not (is_instance_valid(hit.source) and hit.source is Enemy)


## E2: a swing - the third punch, its hits, the enemies just beyond its reach in its arc;
## R7: one that hit while the drum recharged.
func _on_swing_resolved(hits: int, _kills: int) -> void:
	var third := _fists.combo_step() == 2 if is_instance_valid(_fists) else false
	var reach := _tuned(&"fists/range", 2.2)
	var arc := _tuned(&"fists/finisher_arc_deg" if third else &"fists/arc_deg", 110.0)
	var near := 0
	if is_instance_valid(l.player_node) and l.player_node.has_method(&"get_aim_direction"):
		var aim: Vector3 = l.player_node.call(&"get_aim_direction")
		for enemy in l.metrics.enemies_on_their_feet():
			var to := enemy.global_position - l.player_node.global_position
			var flat := Vector2(to.x, to.z)
			if flat.length() > reach and flat.length() <= reach + NEAR_MISS and absf(rad_to_deg(Vector2(aim.x, aim.z).angle_to(flat))) <= arc * 0.5:
				near += 1
	_row("swing", [l.clock_sec, int(third), hits, near])
	if hits > 0 and is_instance_valid(l.drum_controller) and not l.drum_controller.is_ready():
		_room["swings_hit_recharging"] += 1


## E3: a dash from its start to its end.
func _on_dashed() -> void:
	_room["dash"]["done"] += 1
	if not is_instance_valid(l.player_node):
		return
	_dash = {"t0": l.clock_sec, "from": l.player_node.global_position, "through": l.metrics.dash_through(),
		"near_start": _within(l.player_node.global_position, 2.5)}


func _on_dash_ended() -> void:
	if _dash.is_empty() or not is_instance_valid(l.player_node):
		return
	var at := l.player_node.global_position
	var way := Vector3(at.x - _dash["from"].x, 0.0, at.z - _dash["from"].z)
	var ahead := 0
	if way.length() > 0.01:
		var far := at + way * 0.75
		for enemy in l.metrics.enemies_on_their_feet():
			if Geometry3D.get_closest_point_to_segment(Vector3(enemy.global_position.x, at.y, enemy.global_position.z), at, far).distance_to(Vector3(enemy.global_position.x, at.y, enemy.global_position.z)) <= 1.0:
				ahead += 1
	var charges := int(l.player_node.call(&"get_dash_charges")) if l.player_node.has_method(&"get_dash_charges") else 0
	_row("dash", [_dash["t0"], l.clock_sec, way.length(), l.metrics.dash_through() - int(_dash["through"]),
		ahead, _within(at, 2.5), _dash["near_start"], charges])
	_dash = {}


## E4: the strong strike came out - its blows landed just before (_strike_pending); the
## crowd round him as it struck (task 63.4: «Таран-привод»'s sweep, «Молот»'s ring).
func _on_struck(hits: int, _kills: int) -> void:
	_close_strike()
	var near := _within(l.player_node.global_position, 3.0) if is_instance_valid(l.player_node) else 0
	var crowd: Array = _crowd(l.player_node.global_position, _aim()) if is_instance_valid(l.player_node) else []
	_strike_row = [l.clock_sec, hits, _strike_pending, maxi(near - hits, 0), _strike.torsion_blow if is_instance_valid(_strike) else -1.0, crowd]
	_strike_pending = 0.0
	_strike_at = l.clock_sec


func _close_strike() -> void:
	if not _strike_row.is_empty():
		_row("strike", _strike_row)
	_strike_row = []


# --- blows on the hero -----------------------------------------------------------------

## E5 / R5: a blow that took his health or armour.
func _on_player_hit(hit: HitInfo) -> void:
	if hit == null:
		return
	var attack := RunLog.attack_of(hit)
	var pair: Array = _room["attacks"].get_or_add(attack, [0, 0])
	pair[1] = int(pair[1]) + 1
	var armor := clampf(hit.armor_taken, 0.0, hit.amount)
	var scale := _tuned(&"player/damage_taken_scale", 1.0)
	_hit_in(hit, attack, hit.amount / scale if scale > 0.0 else hit.amount, hit.amount - armor, armor, BY_HEALTH)


## R4 / E5: a blow «Панцирь» or «Заслон» took whole (Player._before_hit).
func _on_hit_blocked(hit: HitInfo, by: StringName) -> void:
	var what := "screen" if by == &"screen" else "casing"
	var pair: Array = _room["blocked"][what]
	pair[0] = int(pair[0]) + 1
	pair[1] = float(pair[1]) + hit.amount
	_hit_in(hit, RunLog.attack_of(hit), hit.amount, 0.0, 0.0, BY_SCREEN if what == "screen" else BY_CASING)


## R4 / E5: a blow in his i-frames.
func _on_dodged(hit: HitInfo) -> void:
	_room["blocked"]["iframes"] += 1
	_hit_in(hit, RunLog.attack_of(hit), hit.amount, 0.0, 0.0, BY_IFRAMES)


func _hit_in(hit: HitInfo, attack: String, raw: float, to_hp: float, to_armor: float, by: int) -> void:
	if not is_instance_valid(l.player_node):
		return
	var at := l.player_node.global_position
	var striker := Flat.distance(hit.source.global_position, at) if is_instance_valid(hit.source) and hit.source is Node3D and hit.source.is_inside_tree() else -1.0
	var windup := int(is_instance_valid(_strike) and _strike.is_winding_up())
	_row("hit_in", [l.clock_sec, _code(attack), raw, to_hp, to_armor, by, l.hero_health.hp if is_instance_valid(l.hero_health) else 0.0,
		_nearest(l.metrics.enemies_on_their_feet()), _within(at, 4.0), striker, windup])


# --- the drum ------------------------------------------------------------------------

## E6: a shot - the recharge it began, psychosis and its floor, the crowd round him.
func _on_drum_fired(result: Dictionary) -> void:
	if not is_instance_valid(l.drum_controller) or not is_instance_valid(l.player_node):
		return
	var outcome: StringName = result.get("outcome", &"")
	if outcome != Drum.OUT_MODULE and outcome != Drum.OUT_MISFIRE:
		return
	var at := l.player_node.global_position
	_row("shot", [l.clock_sec, _code(String(result.get("module", ""))), l.drum_controller.cooldown_total(), l.drum_controller.psychosis_total(),
		l.drum_controller.psychosis_floor(), _nearest(l.metrics.enemies_on_their_feet()), _within(at, 2.0), _within(at, 3.0), _crowd(at, _aim())])


## The hero's aim (FORWARD when he has none).
func _aim() -> Vector3:
	return l.player_node.call(&"get_aim_direction") if is_instance_valid(l.player_node) and l.player_node.has_method(&"get_aim_direction") else Vector3.FORWARD


## The CROWD nearest enemies round `at`: [distance, angle to `aim` (degrees), role's code,
## share of health], nearest first (E6's, E4's).
func _crowd(at: Vector3, aim: Vector3) -> Array:
	var near: Array = []
	for enemy in l.metrics.enemies_on_their_feet():
		var to := enemy.global_position - at
		var hp := enemy.health.hp / enemy.health.max_hp if enemy.health != null and enemy.health.max_hp > 0.0 else 0.0
		near.append([Vector2(to.x, to.z).length(), rad_to_deg(Vector2(aim.x, aim.z).angle_to(Vector2(to.x, to.z))), _code(RunLog.role_of(enemy)), hp])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	near = near.slice(0, CROWD)
	for each: Array in near:
		for index in [0, 1, 3]:
			each[index] = RunLog.to_hundredths(each[index])
	return near


## Task 66.10а: a click of the wheel - its row; the room's "wheel" [clicks, of them by Q]
## (no key in a room with none). A settling off a passive chamber is no click.
func _on_wheel_clicked(click: Dictionary) -> void:
	if click.get("settled", false):
		return
	var by_q := bool(click.get("q", false))
	var counts: Array = _room.get_or_add("wheel", [0, 0])
	counts[0] = int(counts[0]) + 1
	counts[1] = int(counts[1]) + int(by_q)
	_row("click", [l.clock_sec, int(by_q), _code(String(click.get("module", ""))), float(click.get("stood", 0.0)), int(click.get("shots", 0))])


## R7: a shot pressed in the recharge with enemies about.
func _on_drum_denied() -> void:
	if not l.metrics.enemies_on_their_feet().is_empty():
		_room["drum_denied"] += 1


# --- helpers ---------------------------------------------------------------------------

func _row(stream: String, values: Array) -> void:
	var row: Array = []
	for value: Variant in values:
		row.append(RunLog.to_hundredths(value) if value is float else value)
	(_rows[stream] as Array).append(row)


## The code of `word` in this run's codes (a new one goes into the next line's `codes`).
func _code(word: String) -> int:
	if not _codes.has(word):
		_codes[word] = _codes.size()
		_new_codes.append(word)
	return _codes[word]


func _nearest(enemies: Array[Enemy]) -> float:
	var best := INF
	if not is_instance_valid(l.player_node):
		return best
	for enemy in enemies:
		best = minf(best, Flat.distance(enemy.global_position, l.player_node.global_position))
	return best if best < INF else -1.0


func _within(at: Vector3, radius: float) -> int:
	var count := 0
	for enemy in l.metrics.enemies_on_their_feet():
		if Flat.distance(enemy.global_position, at) <= radius:
			count += 1
	return count


## The value of a knob some other system registered; `fallback` when nobody has.
static func _tuned(key: StringName, fallback: float) -> float:
	return Tuning.f(key, Tuning.default_of(key)) if Tuning.has_key(key) else fallback


static func _rounded(value: Variant) -> Variant:
	if value is float:
		return RunLog.to_hundredths(value)
	if value is Array:
		return (value as Array).map(func(each: Variant) -> Variant: return RunLog.to_hundredths(each) if each is float else each)
	return value
