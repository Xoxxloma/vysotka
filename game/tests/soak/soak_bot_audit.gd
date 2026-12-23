## Soak bot, its audit: what the run did to the hero and what the hero did - hits, dashes, punches, shots,
## kills by source, doors, modules - counted from the game's signals and told in the seed's line.
extends RefCounted

const KILL_KINDS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
var _dashes: int = 0
var _punches: int = 0
## Counters of the run in progress.
var _hits: int = 0
var _shots: Dictionary[StringName, int] = {}
var _resolved: Dictionary[StringName, int] = {}
var _doors: Dictionary[StringName, int] = {}
var _doors_total: Dictionary[StringName, int] = {}
## Kills of the run in progress by the kind of the last hit, and those down the shaft.
var _kills: Dictionary[StringName, int] = {}
var _shaft_kills: int = 0
## Rules §8в.1: the strong strikes landed, of the run and of all runs.
var _strikes: int = 0
var _strikes_total: int = 0
var _shaft_kills_total: int = 0
## Kills by the surroundings (a switchboard, a pipe, a chute hatch) in the run, and in all.
var _env_kills: int = 0
var _env_kills_total: int = 0
## Falls of the hero over an edge this run (rules §2.13, D-040).
var _falls: int = 0
var _shots_total: int = 0
var _pickups_total: int = 0
## Hits taken in the run in progress by the role of who dealt them.
var _hits_by: Dictionary[StringName, int] = {}
func _on_player_hit(hit: HitInfo) -> void:
	_hits += 1
	var role: StringName = &"other"
	if is_instance_valid(hit.source) and hit.source is Enemy:
		role = (hit.source as Enemy).role
	_hits_by[role] = _hits_by.get(role, 0) + 1


func _on_player_dashed() -> void:
	_dashes += 1


func _on_player_fell(_at: Vector3) -> void:
	_falls += 1


func _on_player_swung() -> void:
	_punches += 1


func _on_drum_fired(result: Dictionary) -> void:
	var outcome: StringName = result.get("outcome", &"")
	_shots[outcome] = _shots.get(outcome, 0) + 1
	_shots_total += 1


func _on_module_resolved(_id: StringName, action: StringName, _chamber: int) -> void:
	_resolved[action] = _resolved.get(action, 0) + 1
	_pickups_total += 1


## A strong strike landed.
func _on_struck(_hits: int, _kills: int) -> void:
	_strikes += 1
	_strikes_total += 1


func _on_enemy_died(_enemy: Node3D, hit: HitInfo) -> void:
	_kills[hit.kind] = _kills.get(hit.kind, 0) + 1
	if hit.tag == HitInfo.TAG_SHAFT:
		_shaft_kills += 1
		_shaft_kills_total += 1
	elif EnvTarget.is_env_tag(hit.tag):
		_env_kills += 1
		_env_kills_total += 1


func _on_door_taken(kind: StringName) -> void:
	_doors[kind] = _doors.get(kind, 0) + 1
	_doors_total[kind] = _doors_total.get(kind, 0) + 1


func _sum(counts: Dictionary[StringName, int]) -> int:
	var total := 0
	for key in counts:
		total += counts[key]
	return total


## "melee 12, throw 7, drum 3, shaft 4": every source, also one with no kills, then the shaft.
func _describe_kills() -> String:
	var parts := PackedStringArray()
	for kind in KILL_KINDS:
		parts.append("%s %d" % [kind, _kills.get(kind, 0)])
	for kind: StringName in _kills:
		if not KILL_KINDS.has(kind):
			parts.append("%s %d" % [kind, _kills[kind]])
	parts.append("shaft %d" % _shaft_kills)
	parts.append("surroundings %d" % _env_kills)
	return ", ".join(parts)


func _describe_enemies(waves: WaveDirector, player: Node3D) -> String:
	var parts := PackedStringArray()
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		parts.append("%s [%s, %s] at %s (%.1f m from the player, state %s, hp %s)" % [enemy.name, (enemy.get_script() as Script).resource_path.get_file() if enemy.get_script() != null else "?",
			enemy.get(&"role"), enemy.global_position.snappedf(0.1), enemy.global_position.distance_to(player.global_position), enemy.get(&"state"),
			"%.0f/%.0f" % [health.hp, health.max_hp] if health != null else "?"])
	return "; ".join(parts) if not parts.is_empty() else "none"


func _describe_pickups(director: RunDirector) -> String:
	var parts := PackedStringArray()
	for pickup in director.get_pickups():
		parts.append("%s at %s" % [pickup.module_id, pickup.global_position.snappedf(0.1)])
	return "; ".join(parts) if not parts.is_empty() else "none"


func _describe_doors(arena: Arena) -> String:
	var parts := PackedStringArray()
	for door in arena.get_doors():
		if door.is_open():
			parts.append("%s at %s" % [door.kind, door.global_position.snappedf(0.1)])
	return "; ".join(parts) if not parts.is_empty() else "none open"
