## The concierge's tenants (§7а.4): her keys thrown, her whistle and her check of documents calling creeps through
## the doors, her shield while its wave lives, her creeps sent away at her change. The Boss holds it (tenants); it
## sees her as an Enemy (her body, her knobs, her target) and tells her its shield's rise and fall and her keys'
## flight by its signals (engineering §14, П1). No class_name.
extends RefCounted

## Her shield stands now (raise_shield).
signal shield_raised
## Her shield is down: by `cause` &"wave" (its creeps killed), &"thrown" (a creep flung into her), &"change" (her
## change came: no stun).
signal shield_broken(cause: StringName)

## Her signs: the amber of her shield's wave and of her keys. Her shield: a dome of the enemies' armoured glass, so far
## out of her body, m.
const SIGNS := preload("res://enemies/boss_signs_look.gd")
const GLASS := preload("res://art/shield_glass.gd")
const DOME_OUT := 0.5
const CREEP_SCENE := "res://enemies/creep.tscn"
## The concierge (§7а.3-4) - the most dangerous, fights with creeps: the keys thrown like a boomerang (not
## oftener than every 10 s while 4 of her creeps or more are out, every 3-4 s with none); the whistle - 4-5
## creeps through 2-3 doors every 8-10 s while fewer than `boss/creeps_max` are out (the shield's wave counted);
## the check of documents - her own wave of 4-6, her shield while they live (not in the last 5 s before her
## change), broken by the wave dead or by a creep flung into her at `boss/concierge/break_speed`: stunned then.
## At her change her creeps go out through the doors in `leave_sec`. Her walk and her distance are
## boss_concierge.gd's.
const TUNING: Dictionary[StringName, float] = {
	&"boss/creeps_max": 8.0,
	&"boss/concierge/keys_windup": 0.7,
	&"boss/concierge/keys_windup_late": 0.5,
	&"boss/concierge/keys_reach": 9.0,
	&"boss/concierge/keys_speed": 14.0,
	&"boss/concierge/keys_damage": 8.0,
	&"boss/concierge/keys_crowd": 4.0,
	&"boss/concierge/keys_pause_crowd": 10.0,
	&"boss/concierge/keys_pause_min": 3.0,
	&"boss/concierge/keys_pause_max": 4.0,
	&"boss/concierge/whistle_windup": 0.7,
	&"boss/concierge/whistle_windup_late": 0.6,
	&"boss/concierge/whistle_min": 4.0,
	&"boss/concierge/whistle_max": 5.0,
	&"boss/concierge/whistle_doors_min": 2.0,
	&"boss/concierge/whistle_doors_max": 3.0,
	&"boss/concierge/whistle_every_min": 8.0,
	&"boss/concierge/whistle_every_max": 10.0,
	&"boss/concierge/check_windup": 0.7,
	&"boss/concierge/check_windup_late": 0.6,
	&"boss/concierge/check_min": 4.0,
	&"boss/concierge/check_max": 6.0,
	&"boss/concierge/check_first": 1.0,  # §7а.12: her first combo the round or the check
	&"boss/concierge/check_every": 14.0,
	&"boss/concierge/check_not_before_change": 5.0,
	&"boss/concierge/check_stun": 2.0,
	&"boss/concierge/break_speed": 6.0,
	&"boss/concierge/leave_sec": 2.0,
}
## Her creeps' marks: one of hers, of her shield's wave, going out through a door.
const TENANT_META := &"tenant"
const SHIELD_META := &"boss_shield"
const LEAVING_META := &"boss_leaving"
## The tenants come in this long (EntryPoint's walk in); a leaving creep goes out this close to its door.
const ENTRY_SEC := 1.2
const LEAVE_AT := 0.8
## Her check's wait counted down to its first pick (check_first = her pause) within a frame's float.
const CHECK_SLACK := 0.01

## Her shield stands (raise_shield) - nothing hurts her.
var shielded: bool = false
var _body: Enemy
var _rng: RandomNumberGenerator
## The keys in her hand (null: none to show) - hidden while they fly, glowing amber while her shield stands.
var _keys_tool: Callable
## Her turn's last `slack` seconds before her change's glitch have come (her turns' clock is the Boss's).
var _turn_late: Callable
## When her keys, whistle and check may come again; her keys out; her creeps going out through the doors
## ({creep, door, left}); her shield's dome and how much of it stands (0-1).
var _keys_wait: float = 0.0
var _whistle_wait: float = 0.0
var _check_wait: float = 0.0
var _keys_out: bool = false
var _leaving: Array[Dictionary] = []
var _shield: GLASS
var _risen: float = 0.0


## `keys_tool` - func() -> Node3D: the keys in her hand now (null: none); `turn_late` - func(slack: float) -> bool:
## her turn's last `slack` seconds before her change's glitch.
func _init(body: Enemy, rng: RandomNumberGenerator, keys_tool: Callable, turn_late: Callable) -> void:
	_body = body
	_rng = rng
	_keys_tool = keys_tool
	_turn_late = turn_late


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


## Her turn as the concierge begins: her keys and whistle at once, her check after `boss/concierge/check_first`.
func begin_turn() -> void:
	_whistle_wait = 0.0
	_keys_wait = 0.0
	_check_wait = _body.tune(&"boss/concierge/check_first")


## Her turn as the concierge is over (her change): her shield falls, her creeps go out through the doors.
func end_turn() -> void:
	_break_shield(&"change")
	_send_away()


## Her creeps going out through the doors now.
func leaving_count() -> int:
	return _leaving.size()


## Her keys may fly (§7а.12: never with `keys_crowd` of her creeps out); the first
## of a combo after her pause between keys; within their reach and two steps.
func keys_may(second: bool) -> bool:
	return not _keys_out and (second or _keys_wait <= 0.0) and my_creeps().size() < roundi(_body.tune(&"boss/concierge/keys_crowd")) and _body.distance_to_target() <= _body.tune(&"boss/concierge/keys_reach") + 2.0


func whistle_may() -> bool:
	return _whistle_wait <= 0.0 and roundi(_body.tune(&"boss/creeps_max")) > my_creeps().size() and not _doors().is_empty()


## Her check of documents may come: its time, not in her turn's last seconds, room for its wave.
func check_may() -> bool:
	var late: bool = _turn_late.call(_body.tune(&"boss/concierge/check_not_before_change"))
	return _check_wait <= CHECK_SLACK and not late and roundi(_body.tune(&"boss/creeps_max")) - my_creeps().size() >= roundi(_body.tune(&"boss/concierge/check_min")) and not _doors().is_empty()


## The room's doors of flats (EntryPoint doors): where her creeps come in and go.
func _doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null:
		return out
	for entry in arena.entry_points():
		if entry.get("kind", &"") == RoomLayout.ENTRY_DOOR:
			out.append(entry)
	return out


## Her creeps on the floor, not going away.
func my_creeps() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in _body.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var creep := node as Enemy
		if creep == null or creep == _body or not creep.has_meta(TENANT_META) or creep.has_meta(LEAVING_META):
			continue
		if creep.health == null or creep.health.is_dead():
			continue
		out.append(creep)
	return out


## Her keys out from `from` along `aim` and back (BossKeysThrow), their line cut to `clip` (her telegraph's); her
## hand empty till they are back. Then a pause: long while her creeps crowd the floor.
func throw_keys(from: Vector3, aim: Vector3, clip: Rect2) -> void:
	_keys_out = true
	var keys := BossKeysThrow.new().setup(_body, from, aim, _body.tune(&"boss/concierge/keys_reach"), _body.tune(&"boss/concierge/keys_speed"), _body.tune(&"boss/concierge/keys_damage")).clip_to(clip)
	keys.returned.connect(keys_back)
	_body.get_parent().add_child(keys)
	_show_keys(false)
	if my_creeps().size() >= roundi(_body.tune(&"boss/concierge/keys_crowd")):
		_keys_wait = _body.tune(&"boss/concierge/keys_pause_crowd")
	else:
		_keys_wait = _rng.randf_range(_body.tune(&"boss/concierge/keys_pause_min"), _body.tune(&"boss/concierge/keys_pause_max"))


## Her keys' windup on `telegraph`: out and back along `aim` - red, they are about to strike.
func draw_keys(telegraph: Telegraph, aim: Vector3) -> void:
	var here := Flat.of(_body.global_position)
	telegraph.show_line(here, here + aim * _body.tune(&"boss/concierge/keys_reach"), 0.9, Telegraph.ALPHA_ZONE)


## The keys back in her hand (BossKeysThrow.returned).
func keys_back() -> void:
	_keys_out = false
	_show_keys(true)


func _show_keys(shown: bool) -> void:
	var tool: Node3D = _keys_tool.call()
	if tool != null:
		tool.visible = shown


## The whistle: 4-5 creeps through 2-3 doors, no more than the floor has room for.
func whistle() -> void:
	var room := roundi(_body.tune(&"boss/creeps_max")) - my_creeps().size()
	var count := mini(_rng.randi_range(roundi(_body.tune(&"boss/concierge/whistle_min")), roundi(_body.tune(&"boss/concierge/whistle_max"))), room)
	# §8в.12: no waves at the boss - the phantoms of the loop's psychosis come with her whistle, within her
	# `boss/creeps_max`.
	var phantoms := PsychosisLive.phantoms_now(_body.get_tree())
	phantoms.resize(clampi(room - maxi(count, 0), 0, phantoms.size()))
	_call_creeps(count, false, phantoms)
	_whistle_wait = _rng.randf_range(_body.tune(&"boss/concierge/whistle_every_min"), _body.tune(&"boss/concierge/whistle_every_max"))


## The check of documents: her own wave of 4-6 with amber armbands; while they
## live her shield stands and she is out of reach.
func check_documents() -> void:
	var room := roundi(_body.tune(&"boss/creeps_max")) - my_creeps().size()
	var count := mini(_rng.randi_range(roundi(_body.tune(&"boss/concierge/check_min")), roundi(_body.tune(&"boss/concierge/check_max"))), room)
	if count <= 0:
		return
	_call_creeps(count, true)
	_check_wait = _body.tune(&"boss/concierge/check_every")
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
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var creep_scene := load(CREEP_SCENE) as PackedScene
	var through := mini(_rng.randi_range(roundi(_body.tune(&"boss/concierge/whistle_doors_min")), roundi(_body.tune(&"boss/concierge/whistle_doors_max"))), doors.size())
	var first := _rng.randi_range(0, doors.size() - 1)
	for i in count + phantoms.size():
		var door: Dictionary = doors[(first + i % through) % doors.size()]
		var creep := (creep_scene if i < count else phantoms[i - count]).instantiate() as Enemy
		creep.setup(_body.target, arena.nav if arena != null else null)
		creep.set_meta(TENANT_META, true)
		if shield:
			creep.set_meta(SHIELD_META, true)
			creep.add_child(SIGNS.armband())
		_body.get_parent().add_child(creep)
		creep.enter_from(door, ENTRY_SEC + 0.3 * floori(float(i) / through))


func shield_wave() -> Array[Enemy]:
	return my_creeps().filter(func(creep: Enemy) -> bool: return creep.has_meta(SHIELD_META))


## It holds at once; the glass rises out of its rail meanwhile (tick_glass).
func raise_shield() -> void:
	shielded = true
	if _shield == null:
		_shield = GLASS.new(_body.body_radius + DOME_OUT, PI)
		_shield.visible = false
		_body.add_child(_shield)
	_glow_keys(true)
	shield_raised.emit()


## Each tick: her shield's glass on its way out of the rail, or down in it unbroken at her change.
func tick_glass(delta: float) -> void:
	var goal := 1.0 if shielded else 0.0
	if _risen == goal:
		return
	_risen = move_toward(_risen, goal, delta / GLASS.RISE_SEC)
	_shield.rise(_risen)


## A blow her shield held: a ring over the glass, no oftener than her body may light up (Actor.flash_pace).
func hold_blow(hit: HitInfo) -> void:
	if hit.lights_up() and _body.flash_pace.begins():
		_shield.ring(Guards.side_of(hit, _body))


## Her shield stands while its wave lives; a creep flying into her at
## `break_speed` breaks it too.
func tick_shield() -> void:
	if shield_wave().is_empty():
		_break_shield(&"wave")
		return
	var here := Flat.of(_body.global_position)
	for node in _body.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other == _body:
			continue
		var push := other.knockback_velocity()
		if push.length() < _body.tune(&"boss/concierge/break_speed"):
			continue
		var to_her := here - Flat.of(other.global_position)
		if to_her.length() <= _body.body_radius + other.body_radius + 0.3 and push.dot(to_her) > 0.0:
			_break_shield(&"thrown")
			return


## Her shield down (the Boss stuns her by the wave or a flung creep, shield_broken). Its wave are ordinary creeps
## from now on.
func _break_shield(cause: StringName) -> void:
	if not shielded:
		return
	shielded = false
	if cause != &"change":
		_risen = 0.0
		_shield.shatter(_body.get_parent())
		SIGNS.break_sparks(_body, _body.body_radius + DOME_OUT)
	_glow_keys(false)
	for creep in shield_wave():
		creep.remove_meta(SHIELD_META)
		var band := creep.get_node_or_null(^"Armband")
		if band != null:
			band.queue_free()
	shield_broken.emit(cause)


## The keys in her hand glow amber while her shield stands.
func _glow_keys(on: bool) -> void:
	var tool: Node3D = _keys_tool.call()
	if tool == null:
		return
	for node in tool.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if on:
			mesh.material_overlay = SIGNS.keys_glow()
		else:
			mesh.material_overlay = null


## At her change her creeps go out through the nearest doors (§7а.5); on the
## way they can be hit and grabbed.
func _send_away() -> void:
	var doors := _doors()
	for creep in my_creeps():
		creep.set_meta(LEAVING_META, true)
		creep.target = null
		var door := Flat.of(creep.global_position)
		var best := INF
		for entry in doors:
			var at: Vector3 = entry.get("at", Vector3.ZERO)
			var distance := Flat.of(at).distance_to(Flat.of(creep.global_position))
			if distance < best:
				best = distance
				door = Flat.of(at)
		_leaving.append({"creep": creep, "door": door, "left": _body.tune(&"boss/concierge/leave_sec")})


## Each tick: her creeps going out walk to their doors.
func tick_leaving(delta: float) -> void:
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
		if (going["left"] as float) <= 0.0 or distance <= LEAVE_AT:
			_leaving.erase(going)
			creep.queue_free()
			continue
		var speed := maxf(distance / maxf((going["left"] as float), 0.1), 3.0)
		creep.walk_to(door, speed, delta)


## Each tick: her pauses between keys, whistles and checks run down.
func tick_waits(delta: float) -> void:
	_keys_wait -= delta
	_whistle_wait -= delta
	_check_wait -= delta
