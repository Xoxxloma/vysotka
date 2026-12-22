## The concierge's tenants (§7а.4): her keys thrown, her whistle and her check of documents calling creeps
## through the doors, her shield while its wave lives, her creeps sent away at her change. Boss's chain.
extends "res://enemies/boss_base.gd"

## When her keys, whistle and check may come again; her keys out; her creeps going out through the doors
## ({creep, door, left}); her shield's dome.
var _keys_wait: float = 0.0
var _whistle_wait: float = 0.0
var _check_wait: float = 0.0
var _keys_out: bool = false
var _leaving: Array[Dictionary] = []
var _shield: MeshInstance3D


func keys_out() -> bool:
	return _keys_out


func set_keys_out(out: bool) -> void:
	_keys_out = out


## Her keys, whistle and check may come again in `seconds`.
func keys_in(seconds: float) -> void:
	_keys_wait = seconds


func whistle_in(seconds: float) -> void:
	_whistle_wait = seconds


func check_in(seconds: float) -> void:
	_check_wait = seconds


## Her creeps going out through the doors now.
func leaving_count() -> int:
	return _leaving.size()


## Her keys may fly (§7а.12: never with `keys_crowd` of her creeps out); the first
## of a combo after her pause between keys; within their reach and two steps.
func keys_may(second: bool) -> bool:
	return not _keys_out and (second or _keys_wait <= 0.0) and my_creeps().size() < roundi(tune(&"boss/concierge/keys_crowd")) and distance_to_target() <= tune(&"boss/concierge/keys_reach") + 2.0


func whistle_may() -> bool:
	return _whistle_wait <= 0.0 and roundi(tune(&"boss/creeps_max")) > my_creeps().size() and not _doors().is_empty()


## Her check of documents may come: its time, not in her turn's last seconds, room for its wave.
func check_may() -> bool:
	var late := _switch_left <= glitch_seconds() + tune(&"boss/concierge/check_not_before_change")
	return _check_wait <= Boss.CHECK_SLACK and not late and roundi(tune(&"boss/creeps_max")) - my_creeps().size() >= roundi(tune(&"boss/concierge/check_min")) and not _doors().is_empty()


## The room's doors of flats (EntryPoint doors): where her creeps come in and go.
func _doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null:
		return out
	for entry in arena.entry_points():
		if entry.get("kind", &"") == EntryPoint.KIND_DOOR:
			out.append(entry)
	return out


## Her creeps on the floor, not going away.
func my_creeps() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var creep := node as Enemy
		if creep == null or creep == self or not creep.has_meta(Boss.TENANT_META) or creep.has_meta(Boss.LEAVING_META):
			continue
		if creep.health == null or creep.health.is_dead():
			continue
		out.append(creep)
	return out


## The keys out along her aim and back (BossKeysThrow); her hand empty till
## they are back. Then a pause: long while her creeps crowd the floor.
func _throw_keys() -> void:
	_keys_out = true
	var keys := BossKeysThrow.new().setup(self, weapon_point(), _aim, tune(&"boss/concierge/keys_reach"), tune(&"boss/concierge/keys_speed"), tune(&"boss/concierge/keys_damage"))
	get_parent().add_child(keys)
	var tool: Node3D = figure.tools.get(Boss.CONCIERGE)
	if tool != null:
		tool.visible = false
	if my_creeps().size() >= roundi(tune(&"boss/concierge/keys_crowd")):
		_keys_wait = tune(&"boss/concierge/keys_pause_crowd")
	else:
		_keys_wait = _rng.randf_range(tune(&"boss/concierge/keys_pause_min"), tune(&"boss/concierge/keys_pause_max"))


## The keys back in her hand (BossKeysThrow calls it).
func keys_back() -> void:
	_keys_out = false
	var tool: Node3D = figure.tools.get(Boss.CONCIERGE)
	if tool != null:
		tool.visible = true


## The whistle: 4-5 creeps through 2-3 doors, no more than the floor has room for.
func _whistle() -> void:
	var room := roundi(tune(&"boss/creeps_max")) - my_creeps().size()
	var count := mini(_rng.randi_range(roundi(tune(&"boss/concierge/whistle_min")), roundi(tune(&"boss/concierge/whistle_max"))), room)
	# §8в.12: no waves at the boss - the phantoms of the loop's psychosis come with her whistle, within her
	# `boss/creeps_max`.
	var phantoms := PsychosisLive.phantoms_now(get_tree())
	phantoms.resize(clampi(room - maxi(count, 0), 0, phantoms.size()))
	_call_creeps(count, false, phantoms)
	_whistle_wait = _rng.randf_range(tune(&"boss/concierge/whistle_every_min"), tune(&"boss/concierge/whistle_every_max"))


## The check of documents: her own wave of 4-6 with amber armbands; while they
## live her shield stands and she is out of reach.
func _check_documents() -> void:
	var room := roundi(tune(&"boss/creeps_max")) - my_creeps().size()
	var count := mini(_rng.randi_range(roundi(tune(&"boss/concierge/check_min")), roundi(tune(&"boss/concierge/check_max"))), room)
	if count <= 0:
		return
	_call_creeps(count, true)
	_check_wait = tune(&"boss/concierge/check_every")
	raise_shield()


## `count` creeps of hers through 2-3 of the room's doors; `shield`: the wave of
## her shield (an amber armband); `phantoms`: the scenes of the psychosis'
## phantoms coming after them (never with the shield's wave).
func _call_creeps(count: int, shield: bool, phantoms: Array[PackedScene] = []) -> void:
	var doors := _doors()
	if shield:
		phantoms = []
	if doors.is_empty() or count + phantoms.size() <= 0:
		return
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var creep_scene := load("res://enemies/creep.tscn") as PackedScene
	var through := mini(_rng.randi_range(roundi(tune(&"boss/concierge/whistle_doors_min")), roundi(tune(&"boss/concierge/whistle_doors_max"))), doors.size())
	var first := _rng.randi_range(0, doors.size() - 1)
	for i in count + phantoms.size():
		var door: Dictionary = doors[(first + i % through) % doors.size()]
		var creep := (creep_scene if i < count else phantoms[i - count]).instantiate() as Enemy
		creep.setup(target, arena.nav if arena != null else null)
		creep.set_meta(Boss.TENANT_META, true)
		if shield:
			creep.set_meta(Boss.SHIELD_META, true)
			creep.add_child(Boss.SIGNS.armband())
		get_parent().add_child(creep)
		creep.enter_from(door, Boss.TENANT_ENTRY_SEC + 0.3 * floori(float(i) / through))


func shield_wave() -> Array[Enemy]:
	return my_creeps().filter(func(creep: Enemy) -> bool: return creep.has_meta(Boss.SHIELD_META))


func raise_shield() -> void:
	shielded = true
	if _shield == null:
		_shield = Boss.SIGNS.shield_dome(body_radius + 0.5)
		add_child(_shield)
	_shield.visible = true
	_glow_keys(true)
	shield_raised.emit()


## Her shield stands while its wave lives; a creep flying into her at
## `break_speed` breaks it too.
func _tick_shield() -> void:
	if shield_wave().is_empty():
		_break_shield(&"wave")
		return
	var here := Flat.of(global_position)
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other == self:
			continue
		var push := other.knockback_velocity()
		if push.length() < tune(&"boss/concierge/break_speed"):
			continue
		var to_her := here - Flat.of(other.global_position)
		if to_her.length() <= body_radius + other.body_radius + 0.3 and push.dot(to_her) > 0.0:
			_break_shield(&"thrown")
			return


## Her shield down: by the wave or a flung creep she is stunned (the window);
## at her change it only falls. Its wave are ordinary creeps from now on.
func _break_shield(cause: StringName) -> void:
	if not shielded:
		return
	shielded = false
	if _shield != null:
		_shield.visible = false
	_glow_keys(false)
	for creep in shield_wave():
		creep.remove_meta(Boss.SHIELD_META)
		var band := creep.get_node_or_null(^"Armband")
		if band != null:
			band.queue_free()
	shield_broken.emit(cause)
	if cause == &"change":
		return
	figure.say(Strings.of(Boss.LINE_SHIELD))
	attack = &""
	stop()
	figure.play_clip(Boss.CLIP_SHOCK, tune(&"boss/concierge/check_stun"))
	enter_state(Boss.State.RECOVERY, tune(&"boss/concierge/check_stun"))
	_dazed_left = tune(&"boss/concierge/check_stun")
	window_opened.emit(Boss.CHECK, tune(&"boss/concierge/check_stun"))


## The keys in her hand glow amber while her shield stands.
func _glow_keys(on: bool) -> void:
	var tool: Node3D = figure.tools.get(Boss.CONCIERGE)
	if tool == null:
		return
	for node in tool.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if on:
			mesh.material_overlay = Boss.SIGNS.keys_glow()
		else:
			mesh.material_overlay = null


## At her change her creeps go out through the nearest doors (§7а.5); on the
## way they can be hit and grabbed.
func _send_away() -> void:
	var doors := _doors()
	for creep in my_creeps():
		creep.set_meta(Boss.LEAVING_META, true)
		creep.target = null
		var door := Flat.of(creep.global_position)
		var best := INF
		for entry in doors:
			var at: Vector3 = entry.get("at", Vector3.ZERO)
			var distance := Flat.of(at).distance_to(Flat.of(creep.global_position))
			if distance < best:
				best = distance
				door = Flat.of(at)
		_leaving.append({"creep": creep, "door": door, "left": tune(&"boss/concierge/leave_sec")})


func _tick_leaving(delta: float) -> void:
	for going: Dictionary in _leaving.duplicate():
		# Checked before the cast: casting a freed one is itself an error.
		var held: Variant = going["creep"]
		if not is_instance_valid(held) or not held is Enemy:
			_leaving.erase(going)
			continue
		var creep := held as Enemy
		if creep.health == null or creep.health.is_dead():
			_leaving.erase(going)
			continue
		going["left"] = (going["left"] as float) - delta
		var door: Vector3 = going["door"]
		var distance := Flat.of(creep.global_position).distance_to(door)
		if (going["left"] as float) <= 0.0 or distance <= Boss.LEAVE_AT:
			_leaving.erase(going)
			creep.queue_free()
			continue
		var speed := maxf(distance / maxf((going["left"] as float), 0.1), 3.0)
		creep.walk_to(door, speed, delta)


## Her pauses between keys, whistles and checks run down.
func _tick_waits(delta: float) -> void:
	_keys_wait -= delta
	_whistle_wait -= delta
	_check_wait -= delta
