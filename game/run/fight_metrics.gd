## What the run log keeps for the playtest of task 2, stage A (D-039, the
## critic's list): does the player switch between his verbs, or can the room be
## won by punching alone? RunLog owns one, drives its clock (tick()), starts its
## rooms (begin_run(), begin_room()) and writes what it gives: room_record() into
## every room, death_record() into the death event, run_record() into the result.
## It listens to Events itself.
##
## Per room:
##   kills_by_method {punch, dash_strike, throw, throw_env, shaft, wall,
##     friendly_brute, friendly_shooter, friendly_other, drum, other}: what the
##     killing blow was; a fall down the shaft and a slam into a wall come first,
##     then a blow of an enemy (friendly fire), then the kind of the hit;
##   actions {punch, dash, dash_strike, grab, throw, drum}, switches (the action
##     changed from one kind to another), punch_only_longest_sec (the longest
##     stretch from a first to a last punch with no other action between);
##   grab_fates {throw, throw_env, timeout, broken, died}: how each grab ended
##     (a throw that an object of the room took is throw_env); shield_rivets:
##     rivets the one in the hands took;
##   env_took {panel, pipe, hatch}: enemies the objects of the room took
##     (rules 2.16-2.19), thrown or knocked in;
##   hits_together {"1", "2", "3+"}: for each hit the hero took, how many came
##     within SIMULTANEOUS_SEC up to it (itself too); hits_together_max;
##   healers {seen, lived_sec, healed, held_sec (enemy-seconds its aura held), hits_in_aura (the hero's on a healer whose aura held somebody, §8як.18)},
##   brutes {seen, hits_in_windup, hits_in_jam (the hero's blows)},
##   shooters {seen, bursts, rivets_hero, rivets_own, rivets_shield};
##   creeps {poised (how many times a creep turned hard, rules 2.4),
##     hits_while_poised (the hero's blows that found one hard)};
##   flow {alive_median, alive_max (enemies past their spawn marks, sampled every
##     FLOW_SAMPLE_SEC of a fight), waiting_median, waiting_max (of them, the
##     ones waiting for an attack token, rules 7.3), idle_sec (no enemy within
##     IDLE_RADIUS and no action for IDLE_AFTER_SEC)}.
##
## The playtest of task 3 (tasks/03_rooms.md, «Плейтест»), per room as well:
##   throws_into {panel, pipe, barrel, hatch, shaft, edge}: enemies the hero
##     threw that a hazard took (within THROW_FLIGHT_SEC of the throw);
##   shooters also {aimed_sec (seconds of every shooter's aim and burst at the
##     hero, added up), covered_sec (of them, with a `world` body between that
##     shooter and the hero), bursts_into_cover (bursts begun with one between)};
##   brutes also {friendly_hits / friendly_kills {circle, piston, charge}: its own
##     struck or killed by each blow; charges (windups), charge_crashes (runs
##     ended stunned at a wall, a column or the shaft's edge), crashes_into_obstacle
##     (at an obstacle of the room, not its walls nor the corridor's, which are
##     obstacles of the kind CorridorTemplate.WALL), crashes_lured (of them, the
##     hero stood within LURE_RADIUS of that very obstacle as the windup began)}.
## Task 55 (rules §8яф.11) with task 56 (§8яф.17), per room as well: trophy_slots
## (the drum's four slots as the room began, "" an empty one) and trophies {id:
## {damage (what its things dealt: Trophies.of_hit - the puddles, the residents,
## the sweep's blows on the far ones, «Сцепка»'s shares), procs (times it went
## off, Events.trophy_worked: a puddle, a sweep, a call, an enemy coupled, a plan's
## shot, a hit «Перекур» gave back, an enemy «Рассинхрон» put out of sync, a billet
## of «Горячий цех»'s), healed, lost (hits «Перекур» owed for that ran
## out with an enemy near)}}; and what the critic's model of task 56 assumes, kept
## whatever the slots hold: crits (the hero's crits that landed, Events.player_crit)
## and dash_through (enemies his dashes' body touched, one a dash each:
## Trophies.dash_touches, «Сцепка»'s own measure).
## Death: enemies_within_3m, hp_lost_3s. Run: first_use_sec {grab, throw,
## throw_env, shield, dash_strike}: seconds from the start of the run to the
## first time; -1: never. first_throw_into_sec / first_throw_into_room {panel,
## pipe, barrel, hatch, shaft, edge}: the first throw into each kind of hazard,
## when and in which room ("level·room template"): no hints are given.
class_name FightMetrics
extends RefCounted

const KILL_METHODS: Array[String] = [
	"punch", "dash_strike", "throw", "throw_env", "shaft", "wall", "shield",
	"friendly_brute", "friendly_shooter", "friendly_other", "drum", "other",
]
const ACTIONS: Array[String] = ["punch", "dash", "dash_strike", "grab", "throw", "drum"]
const VERBS: Array[String] = ["grab", "throw", "throw_env", "shield", "dash_strike"]
const FATES: Array[String] = ["throw", "throw_env", "timeout", "broken", "died"]
const ENV_KINDS: Array[String] = ["panel", "pipe", "hatch", "barrel", "edge"]
const HAZARDS: Array[String] = ["panel", "pipe", "barrel", "hatch", "shaft", "edge"]
const BRUTE_ATTACKS: Array[String] = ["circle", "piston", "charge"]
## A thrown enemy a hazard takes this soon after the throw was thrown into it.
const THROW_FLIGHT_SEC := 1.5
## The hero this near an obstacle as a charge winds up stands at it (lures the brute).
const LURE_RADIUS := 2.0
## A run that ended stunned with the brute's body this near a wall or an obstacle met it.
const CRASH_REACH := 0.5
const EYE_HEIGHT := 1.0
const SIMULTANEOUS_SEC := 0.3
const DEATH_RADIUS := 3.0
const LOSS_WINDOW_SEC := 3.0
const FLOW_SAMPLE_SEC := 0.5
const IDLE_RADIUS := 6.0
const IDLE_AFTER_SEC := 1.0
const FISTS_PATH := ^"WeaponMount/Fists"
const ROLE_BRUTE := &"brute"
const ROLE_SHOOTER := &"shooter"
const ROLE_SUPPORT := &"support"
const ROLE_CREEP := &"creep"
const ROLE_FUSED := &"fused"
const ENEMIES := &"enemies"

## Game seconds since the run began.
var clock: float = 0.0

var _player: Node3D
var _first_use: Dictionary = {}
var _room: Dictionary = {}
var _streak_first: float = -1.0
var _streak_last: float = -1.0
var _last_kind: String = ""
var _last_action_at: float = -INF
var _hits_at: Array[float] = []
## (seconds, health lost) of the hero's last few seconds.
var _losses: Array[Vector2] = []
var _flow_samples: Array[int] = []
var _waiting_samples: Array[int] = []
var _flow_left: float = 0.0
## Enemy instance id -> when it was first seen on its feet (this room).
var _seen_at: Dictionary[int, float] = {}
var _alive_healers: Dictionary[int, Object] = {}
var _shooter_state: Dictionary[int, int] = {}
## Creep instance id -> how many times it had turned hard when last seen.
var _poise_counts: Dictionary[int, int] = {}
## Instance id of an enemy the hero threw -> when (game seconds).
var _thrown: Dictionary[int, float] = {}
var _room_label: String = ""
var _first_throw_into: Dictionary = {}
var _first_throw_room: Dictionary = {}
## Brute instance id -> its state last tick; -> the obstacle the hero stood at
## as its charge wound up (-1: none).
var _brute_state: Dictionary[int, int] = {}
var _lure_obstacle: Dictionary[int, int] = {}
## Task 33.6 (the critic, the lead): the room's fused - their entries in
## _room["fused"] by instance id; the clock as the room began.
var _fused_entry: Dictionary[int, Dictionary] = {}
var _room_from: float = 0.0
## Task 56: whom the dash under way has passed through already (instance id -> true).
var _dash_passed: Dictionary[int, bool] = {}


func attach(player: Node3D) -> void:
	_player = player
	for connection in _connections():
		var bus_signal: Signal = connection[0]
		if not bus_signal.is_connected(connection[1]):
			bus_signal.connect(connection[1])


func detach() -> void:
	for connection in _connections():
		var bus_signal: Signal = connection[0]
		if bus_signal.is_connected(connection[1]):
			bus_signal.disconnect(connection[1])


func begin_run() -> void:
	clock = 0.0
	_first_use = {}
	for verb in VERBS:
		_first_use[verb] = -1.0
	_first_throw_into = {}
	_first_throw_room = {}
	for kind in HAZARDS:
		_first_throw_into[kind] = -1.0
		_first_throw_room[kind] = ""
	_losses.clear()
	_hits_at.clear()
	_last_action_at = -INF
	begin_room()


## `label`: which room this is, "level·room template" (for the first throws).
func begin_room(label: String = "") -> void:
	_room_label = label
	_room = {
		"kills_by_method": _zeros(KILL_METHODS),
		"actions": _zeros(ACTIONS),
		"switches": 0,
		"punch_only_longest_sec": 0.0,
		"grab_fates": _zeros(FATES),
		"env_took": _zeros(ENV_KINDS),
		"throws_into": _zeros(HAZARDS),
		"shield_rivets": 0,
		"hits_together": {"1": 0, "2": 0, "3+": 0},
		"hits_together_max": 0,
		"healers": {"seen": 0, "lived_sec": 0.0, "healed": 0.0, "held_sec": 0.0, "hits_in_aura": 0},
		"brutes": {
			"seen": 0, "hits_in_windup": 0, "hits_in_jam": 0,
			"friendly_hits": _zeros(BRUTE_ATTACKS), "friendly_kills": _zeros(BRUTE_ATTACKS),
			"charges": 0, "charge_crashes": 0, "crashes_into_obstacle": 0, "crashes_lured": 0,
		},
		"shooters": {
			"seen": 0, "bursts": 0, "rivets_hero": 0, "rivets_own": 0, "rivets_shield": 0,
			"aimed_sec": 0.0, "covered_sec": 0.0, "bursts_into_cover": 0,
		},
		"creeps": {"poised": 0, "hits_while_poised": 0},
		"idle_sec": 0.0,
		# §8ян.3, task 33.6: each fused where he first stood (x, z), the second of the room he
		# died in (-1: alive), his moves nearer the fight (33.2, FusedRegroup).
		"fused": [],
		# §8яф.11 (task 55): the trophies' slots as the room began; what each did here.
		"trophy_slots": _trophy_slots(),
		"trophies": {},
		# §8яф.17 (task 56): the hero's crits that landed; enemies his dashes passed through.
		"crits": 0,
		"dash_through": 0,
	}
	_dash_passed.clear()
	_fused_entry.clear()
	_room_from = clock
	_streak_first = -1.0
	_streak_last = -1.0
	_last_kind = ""
	_flow_samples.clear()
	_waiting_samples.clear()
	_flow_left = 0.0
	_seen_at.clear()
	_alive_healers.clear()
	_shooter_state.clear()
	_poise_counts.clear()
	_brute_state.clear()
	_lure_obstacle.clear()


## One step of game time. `fighting`: the room has enemies to fight now.
func tick(delta: float, fighting: bool) -> void:
	if delta <= 0.0:
		return
	clock += delta
	if _room.is_empty():
		return
	var enemies := _enemies_on_their_feet()
	for enemy in enemies:
		_see(enemy)
	_count_dash_through(enemies)
	if not fighting:
		return
	for enemy in enemies:
		if enemy.role == ROLE_SHOOTER and enemy.has_method(&"is_aiming") and enemy.call(&"is_aiming"):
			var shooters: Dictionary = _room["shooters"]
			shooters["aimed_sec"] += delta
			if _covered_from(enemy):
				shooters["covered_sec"] += delta
	_flow_left -= delta
	if _flow_left <= 0.0:
		_flow_left += FLOW_SAMPLE_SEC
		_flow_samples.append(enemies.size())
		var waiting := 0
		for enemy in enemies:
			if enemy.has_method(&"is_waiting_for_token") and enemy.call(&"is_waiting_for_token"):
				waiting += 1
		_waiting_samples.append(waiting)
	if clock - _last_action_at >= IDLE_AFTER_SEC and not _enemy_within(enemies, IDLE_RADIUS):
		_room["idle_sec"] += delta


## What the room has so far; the room goes on (it may be asked again).
func room_record() -> Dictionary:
	if _room.is_empty():
		return {}
	for id: int in _fused_entry:
		var fused := instance_from_id(id)
		if float(_fused_entry[id]["died_sec"]) < 0.0 and is_instance_valid(fused):
			_fused_entry[id]["moves"] = _moves_of(fused)
	var out := _room.duplicate(true)
	out["punch_only_longest_sec"] = _round(maxf(out["punch_only_longest_sec"], _open_streak()))
	out["idle_sec"] = _round(out["idle_sec"])
	var healers: Dictionary = out["healers"]
	for id: int in _alive_healers:
		var healer: Object = _alive_healers[id]
		if is_instance_valid(healer):
			healers["lived_sec"] += clock - _seen_at.get(id, clock)
			healers["healed"] += float(healer.get(&"healed_total"))
			healers["held_sec"] += float(healer.get(&"held_sec"))
	healers["lived_sec"] = _round(healers["lived_sec"])
	healers["healed"] = _round(healers["healed"])
	healers["held_sec"] = _round(healers["held_sec"])
	var shooters: Dictionary = out["shooters"]
	shooters["aimed_sec"] = _round(shooters["aimed_sec"])
	shooters["covered_sec"] = _round(shooters["covered_sec"])
	var sorted := _flow_samples.duplicate()
	sorted.sort()
	var waiting := _waiting_samples.duplicate()
	waiting.sort()
	for id: String in out["trophies"]:
		out["trophies"][id]["damage"] = _round(out["trophies"][id]["damage"])
		out["trophies"][id]["healed"] = _round(out["trophies"][id]["healed"])
	out["flow"] = {
		"alive_median": 0.0 if sorted.is_empty() else _round(_median(sorted)),
		"alive_max": 0 if sorted.is_empty() else sorted[-1],
		"waiting_median": 0.0 if waiting.is_empty() else _round(_median(waiting)),
		"waiting_max": 0 if waiting.is_empty() else waiting[-1],
		"idle_sec": out["idle_sec"],
	}
	out.erase("idle_sec")
	return out


## At the hero's death: how crowded it was and how fast the health went. The run
## director has queued every enemy for deletion by then (Q-9): they still count,
## they are in the room till the end of the frame.
func death_record() -> Dictionary:
	var near := 0
	if is_instance_valid(_player):
		for enemy in _enemies_on_their_feet(true):
			if Enemy.flat_distance(enemy.global_position, _player.global_position) <= DEATH_RADIUS:
				near += 1
	var lost := 0.0
	for loss in _losses:
		if loss.x >= clock - LOSS_WINDOW_SEC:
			lost += loss.y
	return {"enemies_within_3m": near, "hp_lost_3s": _round(lost)}


func run_record() -> Dictionary:
	var first := {}
	for verb in VERBS:
		first[verb] = _round(_first_use.get(verb, -1.0))
	var into := {}
	for kind in HAZARDS:
		into[kind] = _round(_first_throw_into.get(kind, -1.0))
	return {"first_use_sec": first, "first_throw_into_sec": into, "first_throw_into_room": _first_throw_room.duplicate()}


## Which blow of a brute `tag` is: circle (untagged), piston, charge.
static func brute_attack(tag: StringName) -> String:
	if tag == Brute.PISTON_TAG:
		return "piston"
	if tag == Brute.CHARGE_TAG:
		return "charge"
	return "circle"


## How the blow that killed was dealt (KILL_METHODS).
static func kill_method(hit: HitInfo) -> String:
	if hit == null:
		return "other"
	if hit.tag == Enemy.SHAFT_TAG:
		return "shaft"
	# §8яш.1: flown into another enemy (either of the two) - a slam too.
	if hit.tag == Enemy.WALL_TAG or hit.tag == Enemy.FLIGHT.BUMP_TAG or hit.tag == Enemy.FLIGHT.BUMPED_TAG:
		return "wall"
	if EnvTarget.is_env_tag(hit.tag):
		return "throw_env"
	# A burst into the one in the hero's hands: the shield took it (rules §7).
	if hit.tag == Rivet.SHIELD_TAG:
		return "shield"
	var source := hit.source if is_instance_valid(hit.source) else null
	if source is Enemy:
		var role: StringName = (source as Enemy).role
		if role == ROLE_BRUTE or role == ROLE_SHOOTER:
			return "friendly_%s" % role
		return "friendly_other"
	if hit.kind == HitInfo.KIND_DRUM:
		return "drum"
	if hit.kind == HitInfo.KIND_THROW:
		return "throw"
	if hit.tag == Fists.DASH_STRIKE_TAG:
		return "dash_strike"
	if hit.kind == HitInfo.KIND_MELEE:
		return "punch"
	return "other"


# --- what happens -----------------------------------------------------------------

func _connections() -> Array:
	return [
		[Events.enemy_died, _on_enemy_died], [Events.enemy_hit, _on_enemy_hit],
		[Events.player_hit, _on_player_hit], [Events.player_swung, _on_swung],
		[Events.player_dashed, _on_dashed], [Events.player_dash_struck, _on_dash_struck],
		[Events.grab_started, _on_grab_started], [Events.grab_ended, _on_grab_ended],
		[Events.enemy_thrown, _on_thrown], [Events.drum_fired, _on_drum_fired],
		[Events.env_took, _on_env_took],
		[Events.enemy_hit, _on_trophy_hit], [Events.trophy_worked, _on_trophy_worked],
		[Events.player_crit, _on_player_crit],
	]


## §8яф.11: the drum's four trophy slots now ("" an empty one; none with no drum).
func _trophy_slots() -> Array[String]:
	var out: Array[String] = []
	var drum := _player.get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController if is_instance_valid(_player) and _player.is_inside_tree() else null
	for id in (drum.trophy_slots() if drum != null else ([] as Array[StringName])):
		out.append(String(id))
	return out


## The room's entry of trophy `id` (made at its first word).
func _trophy_entry(id: StringName) -> Dictionary:
	var all: Dictionary = _room["trophies"]
	if not all.has(String(id)):
		all[String(id)] = {"damage": 0.0, "procs": 0, "healed": 0.0, "lost": 0}
	return all[String(id)]


## §8яф.11: a hit of a trophy's thing landed - its damage the trophy's.
func _on_trophy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	var id := Trophies.of_hit(hit)
	if _room.is_empty() or id == &"":
		return
	_trophy_entry(id)["damage"] += hit.amount


func _on_trophy_worked(id: StringName, what: StringName, amount: float) -> void:
	if _room.is_empty() or id == &"":
		return
	match what:
		Trophies.HEALED:
			_trophy_entry(id)["healed"] += amount
		Trophies.LOST:
			_trophy_entry(id)["lost"] += 1
		_:
			_trophy_entry(id)["procs"] += 1


## §8яф.17 (task 56): a crit of the hero's landed.
func _on_player_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	if not _room.is_empty():
		_room["crits"] = int(_room["crits"]) + 1


## §8яф.17 (task 56): while he dashes, each enemy his body touches - once a dash -
## is one passed through (the critic's model: 0.3 a dash of the author's).
func _count_dash_through(enemies: Array[Enemy]) -> void:
	if not is_instance_valid(_player) or not _player.has_method(&"is_dashing") or not _player.call(&"is_dashing"):
		_dash_passed.clear()
		return
	var reach := Tuning.f(&"trophy/coupling/reach", Trophies.TUNING[&"trophy/coupling/reach"])
	for enemy in enemies:
		var id := enemy.get_instance_id()
		if not _dash_passed.has(id) and Trophies.dash_touches(_player, enemy, reach):
			_dash_passed[id] = true
			_room["dash_through"] = int(_room["dash_through"]) + 1


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	if _room.is_empty():
		return
	var method := kill_method(hit)
	_room["kills_by_method"][method] = int(_room["kills_by_method"].get(method, 0)) + 1
	var id := enemy.get_instance_id()
	if _fused_entry.has(id):
		_fused_entry[id]["died_sec"] = _round(clock - _room_from)
		_fused_entry[id]["moves"] = _moves_of(enemy)
	if hit != null and hit.tag == Enemy.SHAFT_TAG and _thrown_lately(id):
		_throw_into("shaft")
	var brute := _brute_of(hit)
	if brute != null and brute != enemy:
		_room["brutes"]["friendly_kills"][brute_attack(hit.tag)] += 1
	if _alive_healers.has(id):
		var healers: Dictionary = _room["healers"]
		healers["lived_sec"] += clock - _seen_at.get(id, clock)
		healers["healed"] += float(enemy.get(&"healed_total"))
		healers["held_sec"] += float(enemy.get(&"held_sec"))
		_alive_healers.erase(id)


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if _room.is_empty() or hit == null or enemy is not Enemy:
		return
	var victim: Enemy = enemy
	if hit.tag == Rivet.SHIELD_TAG:
		_room["shooters"]["rivets_shield"] += 1
		_room["shield_rivets"] += 1
		_use("shield")
		return
	if hit.tag == Rivet.TAG:
		# Rivets fly through enemies now (rules §7); one that hurt an enemy is counted all the same.
		_room["shooters"]["rivets_own"] += 1
		return
	var brute := _brute_of(hit)
	if brute != null and brute != victim:
		_room["brutes"]["friendly_hits"][brute_attack(hit.tag)] += 1
	if not _by_hero(hit):
		return
	if victim.role == ROLE_CREEP and victim.get(&"last_hit_found_poised") == true:
		_room["creeps"]["hits_while_poised"] += 1
	if victim.role == ROLE_BRUTE:
		var state: int = victim.get(&"state")
		if state == Brute.State.TELEGRAPH or state == Brute.State.PISTON or state == Brute.State.CHARGE_WINDUP:
			_room["brutes"]["hits_in_windup"] += 1
		elif state == Brute.State.JAMMED:
			_room["brutes"]["hits_in_jam"] += 1
	elif victim is Support and (victim as Support).has_aura() and (victim as Support).aura_count() > 0:
		# §8як.18: the hero at a healer while its aura holds somebody (was: its beam broken).
		_room["healers"]["hits_in_aura"] += 1


func _on_player_hit(hit: HitInfo) -> void:
	if hit == null:
		return
	# hp_lost_3s is the health's: what «Броня» took is not lost (rules §8м.2).
	_losses.append(Vector2(clock, maxf(hit.amount - hit.armor_taken, 0.0)))
	while not _losses.is_empty() and _losses[0].x < clock - LOSS_WINDOW_SEC:
		_losses.pop_front()
	if _room.is_empty():
		return
	if hit.tag == Rivet.TAG:
		_room["shooters"]["rivets_hero"] += 1
	_hits_at.append(clock)
	while not _hits_at.is_empty() and _hits_at[0] <= clock - SIMULTANEOUS_SEC:
		_hits_at.pop_front()
	var together := _hits_at.size()
	var bucket := "3+" if together >= 3 else str(together)
	_room["hits_together"][bucket] += 1
	_room["hits_together_max"] = maxi(_room["hits_together_max"], together)


func _on_swung() -> void:
	var fists := _player.get_node_or_null(FISTS_PATH) if is_instance_valid(_player) else null
	# The strike out of a dash swings too: it is counted when it lands (player_dash_struck).
	if fists != null and fists.has_method(&"is_dash_striking") and fists.call(&"is_dash_striking"):
		return
	_act("punch")


func _on_dashed() -> void:
	_act("dash")
	_dash_passed.clear()


func _on_dash_struck(_hits: int) -> void:
	_act("dash_strike")
	_use("dash_strike")


func _on_grab_started(_enemy: Node3D) -> void:
	_act("grab")
	_use("grab")


func _on_grab_ended(_enemy: Node3D, reason: StringName) -> void:
	if _room.is_empty():
		return
	var fate := String(reason) if FATES.has(String(reason)) else "broken"
	_room["grab_fates"][fate] += 1


func _on_thrown(enemy: Node3D) -> void:
	_act("throw")
	_use("throw")
	if enemy != null:
		_thrown[enemy.get_instance_id()] = clock


## An object of the room took an enemy: a thrown one is a throw into the surroundings.
func _on_env_took(enemy: Node3D, what: StringName) -> void:
	if _room.is_empty():
		return
	var kind := String(what)
	_room["env_took"][kind] = int(_room["env_took"].get(kind, 0)) + 1
	if enemy == null or not _thrown_lately(enemy.get_instance_id()):
		return
	_thrown.erase(enemy.get_instance_id())
	_throw_into(kind)
	var fates: Dictionary = _room["grab_fates"]
	if fates["throw"] > 0:
		fates["throw"] -= 1
	fates["throw_env"] += 1
	_use("throw_env")


func _on_drum_fired(_result: Dictionary) -> void:
	_act("drum")


func _act(kind: String) -> void:
	_last_action_at = clock
	if _room.is_empty():
		return
	_room["actions"][kind] += 1
	if not _last_kind.is_empty() and _last_kind != kind:
		_room["switches"] += 1
	_last_kind = kind
	if kind == "punch":
		if _streak_first < 0.0:
			_streak_first = clock
		_streak_last = clock
		return
	_room["punch_only_longest_sec"] = maxf(_room["punch_only_longest_sec"], _open_streak())
	_streak_first = -1.0
	_streak_last = -1.0


## True when the hero threw `id` no longer than THROW_FLIGHT_SEC ago.
func _thrown_lately(id: int) -> bool:
	return _thrown.has(id) and clock - _thrown[id] <= THROW_FLIGHT_SEC


func _throw_into(kind: String) -> void:
	_room["throws_into"][kind] = int(_room["throws_into"].get(kind, 0)) + 1
	if float(_first_throw_into.get(kind, -1.0)) < 0.0:
		_first_throw_into[kind] = clock
		_first_throw_room[kind] = _room_label


## The brute that dealt `hit`, if one did.
func _brute_of(hit: HitInfo) -> Brute:
	if hit == null or not is_instance_valid(hit.source):
		return null
	return hit.source as Brute


## True when a `world` body stands between `shooter` and the hero (at eye height).
func _covered_from(shooter: Node3D) -> bool:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return false
	var from := shooter.global_position
	var to := _player.global_position
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(from.x, EYE_HEIGHT, from.z), Vector3(to.x, EYE_HEIGHT, to.z), Layers.WORLD
	)
	return not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A brute's charge: its windup (the obstacle the hero stands at, if any), and
## how its run ended — stunned at a wall, at an obstacle, at one it was lured to.
func _see_charge(brute: Brute) -> void:
	var id := brute.get_instance_id()
	var before: int = _brute_state.get(id, -1)
	var now: int = brute.state
	_brute_state[id] = now
	var brutes: Dictionary = _room["brutes"]
	if now == Brute.State.CHARGE_WINDUP and before != Brute.State.CHARGE_WINDUP:
		brutes["charges"] += 1
		_lure_obstacle[id] = _obstacle_near(_player.global_position, LURE_RADIUS) if is_instance_valid(_player) else -1
	if before != Brute.State.CHARGE or now == Brute.State.CHARGE or not brute.is_stunned():
		return
	var reach := brute.body_radius + CRASH_REACH
	var obstacle := _obstacle_near(brute.global_position, reach)
	if obstacle < 0 and not _at_room_edge(brute.global_position, reach) and _obstacle_near(brute.global_position, reach, true) < 0:
		# Stunned mid-floor (a module): no crash.
		return
	brutes["charge_crashes"] += 1
	if obstacle >= 0:
		brutes["crashes_into_obstacle"] += 1
		if _lure_obstacle.get(id, -1) == obstacle:
			brutes["crashes_lured"] += 1


func _arena() -> Arena:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return null
	return _player.get_tree().get_first_node_in_group(Arena.GROUP) as Arena


## The obstacle of the room within `radius` of `point` (the nearest), -1: none.
## `walls`: only the walls inside the room (the corridor's); else all but them.
func _obstacle_near(point: Vector3, radius: float, walls: bool = false) -> int:
	var arena := _arena()
	if arena == null or arena.layout == null:
		return -1
	var local := arena.to_local(point)
	var at := Vector2(local.x, local.z)
	var best := -1
	var best_distance := radius
	for index in arena.layout.obstacles.size():
		if (arena.layout.obstacle_kind(index) == CorridorTemplate.WALL) != walls:
			continue
		var rect := arena.layout.obstacles[index]
		var closest := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
		var distance := closest.distance_to(at)
		if distance <= best_distance:
			best_distance = distance
			best = index
	return best


## True when `point` is within `radius` of the room's walls or its shaft.
func _at_room_edge(point: Vector3, radius: float) -> bool:
	var arena := _arena()
	if arena == null or arena.layout == null:
		return false
	var local := arena.to_local(point)
	var at := Vector2(local.x, local.z)
	if not arena.layout.bounds().grow(-radius).has_point(at):
		return true
	return arena.layout.has_shaft() and arena.layout.shaft.grow(radius).has_point(at)


func _use(verb: String) -> void:
	if float(_first_use.get(verb, -1.0)) < 0.0:
		_first_use[verb] = clock


func _open_streak() -> float:
	return _streak_last - _streak_first if _streak_first >= 0.0 else 0.0


func _see(enemy: Enemy) -> void:
	var id := enemy.get_instance_id()
	if not _seen_at.has(id):
		_seen_at[id] = clock
		match enemy.role:
			ROLE_SUPPORT:
				_room["healers"]["seen"] += 1
				_alive_healers[id] = enemy
			ROLE_BRUTE:
				_room["brutes"]["seen"] += 1
			ROLE_SHOOTER:
				_room["shooters"]["seen"] += 1
			ROLE_FUSED:
				_fused_entry[id] = {"at": [_round(enemy.global_position.x), _round(enemy.global_position.z)], "died_sec": -1.0, "moves": 0}
				(_room["fused"] as Array).append(_fused_entry[id])
	if enemy is Brute:
		_see_charge(enemy as Brute)
	if enemy.role == ROLE_CREEP:
		var count: int = enemy.get(&"poise_count")
		_room["creeps"]["poised"] += maxi(count - _poise_counts.get(id, 0), 0)
		_poise_counts[id] = count
	if enemy.role == ROLE_SHOOTER:
		var state: int = enemy.get(&"state")
		if state == Shooter.State.BURST and _shooter_state.get(id, -1) != Shooter.State.BURST:
			_room["shooters"]["bursts"] += 1
			if _covered_from(enemy):
				_room["shooters"]["bursts_into_cover"] += 1
		_shooter_state[id] = state


func _by_hero(hit: HitInfo) -> bool:
	return is_instance_valid(_player) and hit.source == _player


func _enemies_on_their_feet(with_queued: bool = false) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return out
	for node in _player.get_tree().get_nodes_in_group(ENEMIES):
		if node is Enemy and (node as Enemy).is_active() and (with_queued or not node.is_queued_for_deletion()):
			out.append(node)
	return out


func _enemy_within(enemies: Array[Enemy], radius: float) -> bool:
	if not is_instance_valid(_player):
		return false
	for enemy in enemies:
		if Enemy.flat_distance(enemy.global_position, _player.global_position) <= radius:
			return true
	return false


static func _zeros(keys: Array[String]) -> Dictionary:
	var out := {}
	for key in keys:
		out[key] = 0
	return out


static func _median(sorted: Array) -> float:
	var middle := sorted.size() / 2
	if sorted.size() % 2 == 1:
		return float(sorted[middle])
	return (float(sorted[middle - 1]) + float(sorted[middle])) / 2.0


## Task 33.6: a fused's moves nearer the fight so far (33.2), 0 for none.
static func _moves_of(fused: Object) -> int:
	var regroup: Variant = fused.get(&"regroup") if is_instance_valid(fused) else null
	return int((regroup as Object).get(&"moves")) if regroup is Object else 0


static func _round(value: float) -> float:
	return snappedf(value, 0.01)
