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
##   healers {seen, lived_sec, healed, beams_broken (by the hero)},
##   brutes {seen, hits_in_windup, hits_in_jam (the hero's blows)},
##   shooters {seen, bursts, rivets_hero, rivets_own, rivets_shield};
##   creeps {poised (how many times a creep turned hard, rules 2.4),
##     hits_while_poised (the hero's blows that found one hard)};
##   flow {alive_median, alive_max (enemies past their spawn marks, sampled every
##     FLOW_SAMPLE_SEC of a fight), waiting_median, waiting_max (of them, the
##     ones waiting for an attack token, rules 7.3), idle_sec (no enemy within
##     IDLE_RADIUS and no action for IDLE_AFTER_SEC)}.
## Death: enemies_within_3m, hp_lost_3s. Run: first_use_sec {grab, throw,
## throw_env, shield, dash_strike}: seconds from the start of the run to the
## first time; -1: never.
class_name FightMetrics
extends RefCounted

const KILL_METHODS: Array[String] = [
	"punch", "dash_strike", "throw", "throw_env", "shaft", "wall", "shield",
	"friendly_brute", "friendly_shooter", "friendly_other", "drum", "other",
]
const ACTIONS: Array[String] = ["punch", "dash", "dash_strike", "grab", "throw", "drum"]
const VERBS: Array[String] = ["grab", "throw", "throw_env", "shield", "dash_strike"]
const FATES: Array[String] = ["throw", "throw_env", "timeout", "broken", "died"]
const ENV_KINDS: Array[String] = ["panel", "pipe", "hatch", "barrel"]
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
## Instance ids of the enemies the hero threw, until they land or die.
var _thrown: Dictionary[int, bool] = {}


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
	_losses.clear()
	_hits_at.clear()
	_last_action_at = -INF
	begin_room()


func begin_room() -> void:
	_room = {
		"kills_by_method": _zeros(KILL_METHODS),
		"actions": _zeros(ACTIONS),
		"switches": 0,
		"punch_only_longest_sec": 0.0,
		"grab_fates": _zeros(FATES),
		"env_took": _zeros(ENV_KINDS),
		"shield_rivets": 0,
		"hits_together": {"1": 0, "2": 0, "3+": 0},
		"hits_together_max": 0,
		"healers": {"seen": 0, "lived_sec": 0.0, "healed": 0.0, "beams_broken": 0},
		"brutes": {"seen": 0, "hits_in_windup": 0, "hits_in_jam": 0},
		"shooters": {"seen": 0, "bursts": 0, "rivets_hero": 0, "rivets_own": 0, "rivets_shield": 0},
		"creeps": {"poised": 0, "hits_while_poised": 0},
		"idle_sec": 0.0,
	}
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
	if not fighting:
		return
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
	var out := _room.duplicate(true)
	out["punch_only_longest_sec"] = _round(maxf(out["punch_only_longest_sec"], _open_streak()))
	out["idle_sec"] = _round(out["idle_sec"])
	var healers: Dictionary = out["healers"]
	for id: int in _alive_healers:
		var healer: Object = _alive_healers[id]
		if is_instance_valid(healer):
			healers["lived_sec"] += clock - _seen_at.get(id, clock)
			healers["healed"] += float(healer.get(&"healed_total"))
	healers["lived_sec"] = _round(healers["lived_sec"])
	healers["healed"] = _round(healers["healed"])
	var sorted := _flow_samples.duplicate()
	sorted.sort()
	var waiting := _waiting_samples.duplicate()
	waiting.sort()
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
	return {"first_use_sec": first}


## How the blow that killed was dealt (KILL_METHODS).
static func kill_method(hit: HitInfo) -> String:
	if hit == null:
		return "other"
	if hit.tag == Enemy.SHAFT_TAG:
		return "shaft"
	if hit.tag == Enemy.WALL_TAG:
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
	]


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	if _room.is_empty():
		return
	var method := kill_method(hit)
	_room["kills_by_method"][method] = int(_room["kills_by_method"].get(method, 0)) + 1
	var id := enemy.get_instance_id()
	if _alive_healers.has(id):
		var healers: Dictionary = _room["healers"]
		healers["lived_sec"] += clock - _seen_at.get(id, clock)
		healers["healed"] += float(enemy.get(&"healed_total"))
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
	if not _by_hero(hit):
		return
	if victim.role == ROLE_CREEP and victim.get(&"last_hit_found_poised") == true:
		_room["creeps"]["hits_while_poised"] += 1
	if victim.role == ROLE_BRUTE:
		var state: int = victim.get(&"state")
		if state == Brute.State.TELEGRAPH or state == Brute.State.PISTON:
			_room["brutes"]["hits_in_windup"] += 1
		elif state == Brute.State.JAMMED:
			_room["brutes"]["hits_in_jam"] += 1
	elif victim.role == ROLE_SUPPORT and victim.has_method(&"is_beaming") and victim.call(&"is_beaming"):
		# The healer drops its beam on the same hit, after this signal.
		_room["healers"]["beams_broken"] += 1


func _on_player_hit(hit: HitInfo) -> void:
	if hit == null:
		return
	_losses.append(Vector2(clock, hit.amount))
	while not _losses.is_empty() and _losses[0].x < clock - LOSS_WINDOW_SEC:
		_losses.pop_front()
	if _room.is_empty() or hit.kind == HitInfo.KIND_GLITCH:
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
		_thrown[enemy.get_instance_id()] = true


## An object of the room took an enemy: a thrown one is a throw into the surroundings.
func _on_env_took(enemy: Node3D, what: StringName) -> void:
	if _room.is_empty():
		return
	var kind := String(what)
	_room["env_took"][kind] = int(_room["env_took"].get(kind, 0)) + 1
	if enemy == null or not _thrown.has(enemy.get_instance_id()):
		return
	_thrown.erase(enemy.get_instance_id())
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
	if enemy.role == ROLE_CREEP:
		var count: int = enemy.get(&"poise_count")
		_room["creeps"]["poised"] += maxi(count - _poise_counts.get(id, 0), 0)
		_poise_counts[id] = count
	if enemy.role == ROLE_SHOOTER:
		var state: int = enemy.get(&"state")
		if state == Shooter.State.BURST and _shooter_state.get(id, -1) != Shooter.State.BURST:
			_room["shooters"]["bursts"] += 1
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


static func _round(value: float) -> float:
	return snappedf(value, 0.01)
